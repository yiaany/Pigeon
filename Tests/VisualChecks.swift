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
    try await renderExamples(output: output, temp: temp)
    // Let AppKit release the offscreen views before unlinking their database.
    try await Task.sleep(for: .milliseconds(100))
}

@MainActor private func renderExamples(output: URL, temp: URL) async throws {
    #expect(NSImage(named: "PigeonMark") != nil)
    #expect(NSImage(named: "Wordmark") != nil)
    let history = History(directory: temp)
    let engine = Dictation(history: history)
    func snapshot(_ view: some View, _ name: String, _ w: CGFloat, _ h: CGFloat, light: Bool = false, settle: Bool = false) async throws {
        let host = NSHostingView(rootView: view.frame(width: w, height: h))
        host.appearance = NSAppearance(named: light ? .aqua : .darkAqua)
        host.frame = NSRect(x: 0, y: 0, width: w, height: h)
        let titled = name.hasPrefix("settings") || name == "showcase"
        let mask: NSWindow.StyleMask = titled ? [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView] : .borderless
        let window = NSWindow(contentRect: host.frame, styleMask: mask, backing: .buffered, defer: false)
        window.appearance = host.appearance
        if titled {
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
        }
        window.contentView = host
        defer { window.contentView = nil }
        host.layoutSubtreeIfNeeded()
        if settle {
            try await Task.sleep(for: .milliseconds(360))
            host.layoutSubtreeIfNeeded()
        }
        let canvas = titled ? (host.superview ?? host) : host
        canvas.layoutSubtreeIfNeeded()
        canvas.displayIfNeeded()
        let bitmap = try #require(canvas.bitmapImageRepForCachingDisplay(in: canvas.bounds))
        canvas.cacheDisplay(in: canvas.bounds, to: bitmap)
        try bitmap.representation(using: .png, properties: [:])?.write(to: output.appending(path: name + ".png"))
    }
    history.add(Term(spelling: "SwiftUI", heard: "swift you eye"))
    for (index, text) in ["Please review the changes before we release the new version on Friday.", "Посмотри, пожалуйста, как работает запись голоса и вставка текста в приложение.", "Test the onboarding screen in SwiftUI with both appearance settings."].enumerated() {
        history.save(Transcript(id: UUID(), date: Date().addingTimeInterval(-Double(index * 1800)), text: text, app: "TextEdit", seconds: 5))
    }
    history.save(Transcript(id: UUID(), date: Date().addingTimeInterval(-86400), text: "The new keyboard shortcut works in Notes and Mail. I’ll check the last changes before the next build.", app: "Notes", seconds: 9))
    history.save(Transcript(id: UUID(), date: Date().addingTimeInterval(-86500), text: "Look at the new dictionary layout. The spelling hints work for names and technical terms in the same sentence.", app: "Notes", seconds: 10))
    await history.settle()
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.home), displayName: "Alex"), "showcase", 1120, 718, settle: true)
    try await snapshot(Desktop(engine: engine, ready: false, page: .constant(.home)), "setup", 1032, 666, light: true, settle: true)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.home)), "home", 1350, 850)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.home)), "home-small", 910, 610, light: true)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.style)), "style", 910, 610)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.insights)), "insights", 910, 610, settle: true)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.history)), "history", 1032, 666)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.dictionary)), "dictionary", 910, 610, light: true)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.preferences)), "settings", 910, 610)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.preferences)), "settings-light", 1032, 666, light: true)
    try await snapshot(Desktop(engine: engine, ready: true, page: .constant(.dictionary)), "words", 1350, 850)
    let domain = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let bar = Overlay(defaults: defaults)
    bar.levels = [0.11, 0.3, 0.8, 0.4, 0.2, 0.6, 0.92, 0.7, 0.3, 0.21, 0.26, 0.18, 0.04]
    func renderBar(_ name: String) async throws {
        try await snapshot(RecordingBar(state: bar), name, bar.size.width, bar.size.height)
    }
    bar.mode = .listening
    try await renderBar("recording")
    bar.handsFree = true
    try await renderBar("hands-free")
    bar.edge = .left
    try await renderBar("side")
    bar.edge = .bottom
    bar.mode = .processing
    try await renderBar("processing")
    bar.mode = .cancelled
    try await renderBar("cancelled")
    bar.mode = .notice("Transcript available in History")
    try await renderBar("notice")
}
