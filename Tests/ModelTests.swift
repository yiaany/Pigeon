import Testing
import AVFoundation
@testable import Wispr

@Test func localSpeech() async throws {
    let fixture = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: ".build")
    let files = ModelFiles(root: fixture.appending(path: "TestModels"))
    guard files.installed else { return }
    let file = try AVAudioFile(forReading: fixture.appending(path: "voice.wav"))
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
    try file.read(into: buffer)
    let pcm = Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    let recognizer = SpeechEngine()
    try await recognizer.prepare(files)
    for prompt in [DictationStyle().tokens, DictationStyle(digits: false, fillers: true, repeats: true).tokens] {
        let start = ContinuousClock.now
        let result = try await recognizer.decode(pcm, prompt: prompt)
        print("Synthetic speech: \(start.duration(to: .now)) \(result)")
        #expect(result.lowercased().contains("friday"))
    }
}
