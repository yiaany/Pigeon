import SwiftUI
import Testing
@testable import Wispr

/// Local rendering fixtures. All data lives in a disposable database.
@MainActor @Test func renderDesktop() async throws {
    let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let output = root.appending(path: ".impeccable/review")
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    let temp = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: temp) }
    let history = History(directory: temp)
    let engine = Dictation(history: history)
    func snapshot(_ view: some View, _ name: String, _ w: CGFloat, _ h: CGFloat, light: Bool = false) throws {
        let host = NSHostingView(rootView: view.frame(width: w, height: h))
        host.appearance = NSAppearance(named: light ? .aqua : .darkAqua)
        host.frame = NSRect(x: 0, y: 0, width: w, height: h)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        host.displayIfNeeded()
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        try bitmap.representation(using: .png, properties: [:])?.write(to: output.appending(path: name + ".png"))
    }
    history.add(Term(spelling: "SwiftUI", heard: "swift you eye"))
    for (index, text) in ["Please review the changes before we release the new version on Friday.", "Посмотри, пожалуйста, как работает запись голоса и вставка текста в приложение.", "Test the onboarding screen in SwiftUI with both appearance settings."].enumerated() {
        history.save(Transcript(id: UUID(), date: Date().addingTimeInterval(-Double(index * 1800)), text: text, app: "TextEdit", seconds: 5))
    }
    await history.settle()
    try snapshot(Desktop(engine: engine, page: .history), "history", 1032, 666)
    try snapshot(Desktop(engine: engine, page: .dictionary), "dictionary", 910, 610, light: true)
    try snapshot(Desktop(engine: engine, page: .preferences), "settings", 910, 610)
    engine.overlay.mode = .listening
    engine.overlay.levels = [0.11, 0.3, 0.8, 0.4, 0.2, 0.6, 0.92, 0.7, 0.3, 0.21, 0.26, 0.18, 0.04]
    try snapshot(RecordingBar(state: engine.overlay), "recording", 206, 54)
    engine.overlay.vertical = true
    try snapshot(RecordingBar(state: engine.overlay), "side", 54, 206)
    engine.overlay.mode = .cancelled
    try snapshot(RecordingBar(state: engine.overlay), "cancelled", 280, 54)
}
