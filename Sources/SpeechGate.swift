import CoreML

/// Silero takes 32 ms of speech plus 64 preceding samples, carrying LSTM state between frames.
final class SpeechGate {
    private let network: MLModel
    private let input: MLMultiArray
    private var hidden: MLMultiArray
    private var cell: MLMultiArray
    private var tail = [Float](repeating: 0, count: 64)
    private var speech = 0, quiet = 0, frames = 0

    init(_ url: URL) throws {
        let config = MLModelConfiguration()
        config.computeUnits = .cpuOnly
        network = try MLModel(contentsOf: url, configuration: config)
        input = try MLMultiArray(shape: [1,576], dataType: .float32)
        hidden = try MLMultiArray(shape: [1,128], dataType: .float32)
        cell = try MLMultiArray(shape: [1,128], dataType: .float32)
        for i in 0..<128 { hidden[i] = 0; cell[i] = 0 }
    }
    var hasSpeech: Bool { speech >= 2 }

    /// Keep word boundaries intact. Allow a hard cut only if a speaker never pauses.
    func push(_ frame: [Float]) throws -> Bool {
        precondition(frame.count == 512)
        input.withUnsafeMutableBufferPointer(ofType: Float.self) { bytes, _ in
            bytes.baseAddress!.update(from: tail, count: 64)
            bytes.baseAddress!.advanced(by: 64).update(from: frame, count: 512)
        }
        tail = Array(frame.suffix(64))
        let features = try MLDictionaryFeatureProvider(dictionary: ["audio_input": input, "hidden_state": hidden, "cell_state": cell])
        let output = try network.prediction(from: features)
        guard let h = output.featureValue(for: "new_hidden_state")?.multiArrayValue,
              let c = output.featureValue(for: "new_cell_state")?.multiArrayValue,
              let score = output.featureValue(for: "vad_output")?.multiArrayValue else {
            throw PigeonError.message("Speech detection failed.")
        }
        hidden = h; cell = c; frames += 1
        if score[0].floatValue > 0.35 { speech += 1; quiet = 0 } else { quiet += 1 }
        return (frames >= 240 && quiet >= 11) || frames >= 900
    }
    func boundary() { frames = 0; speech = 0; quiet = 0 }
}
