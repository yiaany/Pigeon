import SwiftUI
import Sparkle

@main struct WisprApp: App {
    @State private var dictation = Dictation()
    @AppStorage("theme") private var theme: Theme = .system
    @Environment(\.openWindow) private var openWindow
    @Environment(\.scenePhase) private var phase
    private let updates: SPUStandardUpdaterController? = {
        guard Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil,
              Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") != nil else { return nil }
        return SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }()

    var body: some Scene {
        Window("Wispr", id: "home") {
            Desktop(engine: dictation)
                .preferredColorScheme(theme.scheme)
                .environment(\.locale, Locale(identifier: "en_US"))
                .onAppear { dictation.launch() }
                .onChange(of: phase) { _, value in if value == .active { dictation.refreshPermissions() } }
        }.windowStyle(.hiddenTitleBar).defaultSize(width: 1032, height: 666)
        .commands {
            CommandGroup(replacing: .newItem) { Button("Show Wispr", action: show).keyboardShortcut("1") }
            CommandGroup(after: .appInfo) {
                if let updates { Button("Check for Updates…") { updates.checkForUpdates(nil) } }
            }
        }
        MenuBarExtra("Wispr", systemImage: dictation.recording ? "mic.fill" : "waveform") {
            Button("Open Wispr", action: show)
            if dictation.ready {
                Button(dictation.recording ? "Finish Dictation" : "Start Dictation") { dictation.toggle() }
                if dictation.recording { Button("Cancel Dictation") { dictation.cancel() } }
            }
            Divider()
            Button("Quit Wispr") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
        }
    }
    private func show() { openWindow(id: "home"); NSApp.activate(ignoringOtherApps: true) }
}
