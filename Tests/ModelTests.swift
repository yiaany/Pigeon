import Testing
import AVFoundation
@testable import Wispr

@Test(arguments: ["voice", "ru", "mixed"]) func localSpeech(_ language: String) async throws {
    let fixture = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: ".build")
    let files = ModelFiles(root: fixture.appending(path: "TestModels"))
    guard files.installed else { return }
    let file = try AVAudioFile(forReading: fixture.appending(path: "\(language).wav"))
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
    try file.read(into: buffer)
    let pcm = Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    let (stream, sink) = AsyncStream<[Float]>.makeStream()
    for i in stride(from: 0, to: pcm.count, by: 1024) { sink.yield(Array(pcm[i..<min(i + 1024, pcm.count)])) }
    sink.finish()
    let (segments, output) = AsyncStream<[Float]>.makeStream()
    let duration = try await AudioFeed(samples: stream, rate: file.processingFormat.sampleRate).consume(detector: files.detectorURL,
        meter: { _ in }, segment: { output.yield($0) })
    output.finish()
    var voiced = [Float]()
    for await chunk in segments { voiced += chunk }
    #expect(duration > 1)
    try #require(voiced.count > 16000)
    let recognizer = SpeechEngine()
    try await recognizer.prepare(files)
    let vocabulary = Vocabulary(terms: language == "mixed" ? [.init(spelling: "SwiftUI", heard: "Swift UI")] : [])
    for prompt in [vocabulary.prompt(.init()), vocabulary.prompt(.init(digits: false, fillers: true, repeats: true))] {
        let start = ContinuousClock.now
        let result = try await recognizer.decode(voiced, prompt: prompt)
        print("Synthetic speech: \(start.duration(to: .now)) \(result)")
        if language == "mixed" {
            #expect(result.lowercased().contains("настройки"))
            #expect(vocabulary.apply(result).contains("SwiftUI"))
        } else { #expect(result.lowercased().contains(language == "voice" ? "friday" : "запись")) }
    }
}
