import SwiftUI
import Sparkle

@MainActor enum AppUpdates {
    static let controller: SPUStandardUpdaterController? = {
        guard NSClassFromString("XCTestCase") == nil,
              ProcessInfo.processInfo.environment["XCTestBundlePath"] == nil else { return nil }
        return SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }()
}

@main struct PigeonApp: App {
    @State private var dictation: Dictation

    init() {
        let engine = Dictation()
        _dictation = State(initialValue: engine)
        engine.launch()
    }

    @State private var page: Page = .home
    @AppStorage("theme") private var theme: Theme = .system
    @Environment(\.openWindow) private var openWindow
    @Environment(\.scenePhase) private var phase
    private let updates = AppUpdates.controller

    var body: some Scene {
        Window("Pigeon", id: "home") {
            Desktop(engine: dictation, ready: dictation.ready, page: $page)
                .preferredColorScheme(theme.scheme)
                .environment(\.locale, Locale(identifier: "en_US"))
                .onChange(of: phase) { _, value in if value == .active { dictation.refreshPermissions() } }
        }.windowStyle(.hiddenTitleBar).defaultSize(width: 1350, height: 850)
        .commands {
            CommandGroup(replacing: .newItem) { Button("Show Pigeon", action: show).keyboardShortcut("1") }
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    page = .preferences
                    show()
                }.keyboardShortcut(",")
            }
            CommandGroup(after: .appInfo) {
                if let updates { Button("Check for Updates…") { updates.checkForUpdates(nil) } }
            }
        }
        MenuBarExtra("Pigeon", systemImage: dictation.recording ? "mic.fill" : "waveform") {
            Button("Open Pigeon", action: show)
            if dictation.ready {
                Button(dictation.recording ? "Finish Dictation" : "Start Dictation") { dictation.toggle() }
                if dictation.recording { Button("Cancel Dictation") { dictation.cancel() } }
            }
            Divider()
            if let updates { Button("Check for Updates…") { updates.checkForUpdates(nil) } }
            Button("Quit Pigeon") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
        }
    }
    private func show() { openWindow(id: "home"); NSApp.activate(ignoringOtherApps: true) }
}
