import Testing
import AVFoundation
@testable import Pigeon

@Test(arguments: ["voice", "ru", "mixed"]) func localSpeech(_ language: String) async throws {
    let fixture = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: ".build")
    let files = ModelFiles(root: fixture.appending(path: "TestModels"))
    guard files.installed else { return }
    let voiced = try await speechSamples(from: fixture.appending(path: "\(language).wav"), files: files)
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

private func speechSamples(from url: URL, files: ModelFiles) async throws -> [Float] {
    let file = try AVAudioFile(forReading: url)
    try #require(file.length > 0)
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
    return voiced
}

@Test func multilingualDictation() async throws {
    let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: ".build")
    let directory = root.appending(path: "languages")
    let files = ModelFiles(root: root.appending(path: "TestModels"))
    guard files.installed, FileManager.default.fileExists(atPath: directory.path) else { return }
    let recognizer = SpeechEngine()
    try await recognizer.prepare(files)
    let examples: [(String, [String])] = [
        ("en-2", ["train", "morning"]),
        ("fr-2", ["train", "demain"]),
        ("es-2", ["tren", "mañana"]),
        ("de-2", ["zug", "morgen"]),
        ("ru-2", ["поезд", "утром"]),
        ("en-fr", ["morning", "rapport", "vendredi"]),
        ("en-es", ["morning", "informe", "viernes"])
    ]
    for (name, words) in examples {
        let samples = try await speechSamples(from: directory.appending(path: name + ".wav"), files: files)
        let result = try await recognizer.decode(samples, prompt: DictationStyle().tokens)
        print("Language fixture \(name): \(result)")
        for word in words {
            #expect(result.lowercased().contains(word), "Missing \(word) in \(name)")
        }
    }
}
