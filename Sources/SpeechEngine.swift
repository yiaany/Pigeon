import Foundation
import MLX
@preconcurrency import MLXAudioSTT
import OSLog

actor SpeechEngine {
    private var model: Qwen3ASRModel?
    private let log = Logger(subsystem: "dev.yiaany.Pigeon", category: "inference")

    func prepare(_ files: ModelFiles) async throws {
        guard model == nil else { return }
        // The bundled 8-bit weights occupy ~682 MiB. Let Metal finish queued
        // work before allocating more temporaries. This is a soft MLX budget,
        // not a cap on the process footprint.
        Memory.memoryLimit = 860 * 1024 * 1024
        Memory.cacheLimit = 32 * 1024 * 1024
        let loaded = try await Qwen3ASRModel.fromModelDirectory(files.root)
        guard loaded.eosTokenIds.contains(99564), loaded.eosTokenIds.contains(99562) else {
            throw PigeonError.message("The installed tokenizer doesn’t match Rumble 2 Flash.")
        }
        _ = loaded.generate(audio: MLXArray.zeros([16000]), maxTokens: 2, context: DictationStyle().tokens)
        model = loaded
    }

    func decode(_ audio: [Float], prompt: String) throws -> String {
        try Task.checkCancellation()
        guard let model else { throw PigeonError.message("The speech model is not ready.") }
        let started = ContinuousClock.now
        let result = model.generate(audio: MLXArray(audio), maxTokens: max(64, audio.count / 1000),
                                    temperature: 0, context: prompt, language: nil)
        log.info("Decoded \(audio.count) samples in \(String(describing: started.duration(to: .now)))")
        try Task.checkCancellation()
        let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.rangeOfCharacter(from: .alphanumerics) == nil ? "" : text
    }
}
