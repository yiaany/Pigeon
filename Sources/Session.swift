import Foundation

/// A session owns its audio stream and result. Cancelling never reuses a previous buffer.
@MainActor final class Session {
    let id = UUID()
    let date = Date()
    let destination: Destination?
    let recorder: Recorder
    let result: Task<Transcript?, Error>
    var cancelled = false
    var committed = false

    init(engine: SpeechEngine, terms: [Term], style: DictationStyle,
         meter: @escaping @MainActor @Sendable (UUID, [Double]) -> Void,
         disconnect: @escaping @MainActor @Sendable (UUID) -> Void) throws {
        let recorder = Recorder()
        self.recorder = recorder
        let id = id, date = date
        let feed = try recorder.start { disconnect(id) }
        let target = Destination.capture()
        destination = target
        let vocabulary = Vocabulary(terms: terms, hints: target?.hints ?? [])
        let prompt = vocabulary.prompt(style)
        let app = target?.app ?? "Pigeon"
        result = Task {
            let (segments, sink) = AsyncThrowingStream<[Float], Error>.makeStream()
            let measure: @Sendable ([Double]) -> Void = { values in
                Task { @MainActor in meter(id, values) }
            }
            async let duration = Self.process(feed, measure, sink)
            var texts = [String]()
            for try await segment in segments {
                let part = try await engine.decode(segment, prompt: prompt)
                if !part.isEmpty { texts.append(part) }
            }
            let seconds = try await duration
            try Task.checkCancellation()
            guard !texts.isEmpty else { return nil }
            let final = vocabulary.apply(texts.joined(separator: " "))
            return Transcript(id: id, date: date, text: final, app: app, seconds: seconds)
        }
    }
    private nonisolated static func process(_ feed: AudioFeed, _ meter: @escaping @Sendable ([Double]) -> Void,
                                            _ sink: AsyncThrowingStream<[Float], Error>.Continuation) async throws -> Double {
        do {
            let seconds = try await feed.consume(detector: ModelFiles.current.detectorURL, meter: meter) { sink.yield($0) }
            sink.finish()
            return seconds
        } catch { sink.finish(throwing: error); throw error }
    }
}
