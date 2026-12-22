import AVFoundation

@MainActor final class Recorder {
    private let engine = AVAudioEngine()
    private var end: AsyncStream<[Float]>.Continuation?
    private var deviceChange: NSObjectProtocol?
    private var timeout: Task<Void, Never>?

    func start(onDisconnect: @escaping @MainActor @Sendable () -> Void) throws -> AudioFeed {
        let mic = engine.inputNode
        let format = mic.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0, format.commonFormat == .pcmFormatFloat32,
              !format.isInterleaved else { throw PigeonError.message("Choose an available microphone in System Settings.") }
        let (stream, sink) = AsyncStream<[Float]>.makeStream()
        end = sink
        mic.installTap(onBus: 0, bufferSize: AVAudioFrameCount(format.sampleRate * 0.032), format: nil,
                       block: Self.tap(sink))
        do { engine.prepare(); try engine.start() } catch { stop(); throw error }
        deviceChange = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { _ in
            Task { @MainActor in onDisconnect() }
        }
        timeout = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { onDisconnect() }
        }
        return AudioFeed(samples: stream, rate: format.sampleRate)
    }
    func receivedAudio() { timeout?.cancel(); timeout = nil }
    func stop() {
        guard let end else { return }
        receivedAudio()
        if let deviceChange { NotificationCenter.default.removeObserver(deviceChange) }
        deviceChange = nil
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        end.finish()
        self.end = nil
    }
    nonisolated private static func tap(_ sink: AsyncStream<[Float]>.Continuation) -> AVAudioNodeTapBlock {
        { buffer, _ in
            guard let data = buffer.floatChannelData, buffer.frameLength > 0 else { return }
            sink.yield(Array(UnsafeBufferPointer(start: data[0], count: Int(buffer.frameLength))))
        }
    }
}

struct AudioFeed: Sendable {
    let samples: AsyncStream<[Float]>
    let rate: Double

    @concurrent func consume(detector: URL, meter: @escaping @Sendable ([Double]) -> Void,
                             segment: @escaping @Sendable ([Float]) -> Void) async throws -> Double {
        let gate = try SpeechGate(detector)
        let spectrum = Spectrum()
        let converter = try Resampler(rate)
        var partial = [Float](), chunk = [Float](), duration = 0.0
        func cut() {
            if gate.hasSpeech { segment(chunk) }
            gate.boundary(); chunk.removeAll(keepingCapacity: true)
        }
        for await block in samples {
            try Task.checkCancellation()
            partial += try converter.convert(block)
            var start = 0
            while start + 512 <= partial.count {
                let frame = Array(partial[start..<(start + 512)])
                chunk += frame
                if try gate.push(frame) { cut() }
                start += 512
                if start + 512 > partial.count { meter(spectrum.measure(frame)) }
            }
            partial.removeFirst(start)
            duration += Double(block.count) / rate
        }
        try Task.checkCancellation()
        chunk += partial
        cut()
        return duration
    }
}

private final class Resampler {
    private let converter: AVAudioConverter
    init(_ rate: Double) throws {
        guard let input = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let output = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1),
              let converter = AVAudioConverter(from: input, to: output) else {
            throw PigeonError.message("Unsupported microphone format.")
        }
        self.converter = converter
        converter.primeMethod = .none
    }
    func convert(_ samples: [Float]) throws -> [Float] {
        let length = AVAudioFrameCount(samples.count)
        let capacity = AVAudioFrameCount(ceil(Double(length) * 16000 / converter.inputFormat.sampleRate)) + 64
        guard let input = AVAudioPCMBuffer(pcmFormat: converter.inputFormat, frameCapacity: length),
              let output = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: capacity) else {
            throw PigeonError.message("Couldn’t allocate microphone buffers.")
        }
        input.frameLength = length
        input.floatChannelData![0].update(from: samples, count: samples.count)
        let provider = SingleBlock(input)
        var error: NSError?
        let result = converter.convert(to: output, error: &error) { _, status in provider.next(status) }
        if let error { throw error }
        guard result != .error else { throw PigeonError.message("Microphone conversion failed.") }
        return Array(UnsafeBufferPointer(start: output.floatChannelData![0], count: Int(output.frameLength)))
    }

    // AVAudioConverter invokes this provider synchronously, potentially more than once per conversion.
    private final class SingleBlock: @unchecked Sendable {
        private var value: AVAudioPCMBuffer?
        init(_ value: AVAudioPCMBuffer) { self.value = value }
        func next(_ status: UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer? {
            defer { value = nil }
            status.pointee = value == nil ? .noDataNow : .haveData
            return value
        }
    }
}
