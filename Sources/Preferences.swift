import SwiftUI
import Sparkle

struct Preferences: View {
    @Bindable var engine: Dictation
    @State private var automatic = AppUpdates.controller?.updater.automaticallyChecksForUpdates ?? true
    @AppStorage("theme") private var theme: Theme = .system
    var body: some View {
        @Bindable var overlay = engine.overlay
        @Bindable var sounds = engine.sounds
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle("General")
            VStack(spacing: 17) {
                HStack {
                    Label("Appearance", systemImage: "circle.lefthalf.filled")
                    Spacer()
                    Picker("Appearance", selection: $theme) {
                        ForEach(Theme.allCases, id: \.self) { Text($0.rawValue) }
                    }.labelsHidden().pickerStyle(.segmented).frame(width: 212)
                }
                Divider()
                HStack {
                    Label("Dictation shortcut", systemImage: "keyboard")
                    Spacer()
                    ShortcutButton(engine: engine).disabled(engine.recording)
                }
                Divider()
                HStack {
                    Label("Paste last dictation", systemImage: "doc.on.clipboard")
                    Spacer()
                    ShortcutButton(engine: engine, isPaste: true).disabled(engine.recording)
                }
                Divider()
                HStack {
                    Label("Automatically check for updates", systemImage: "arrow.triangle.2.circlepath")
                    Spacer()
                    Toggle("Automatically check for updates", isOn: $automatic)
                        .labelsHidden().toggleStyle(.switch).tint(.apricot)
                        .onChange(of: automatic) { _, value in
                            AppUpdates.controller?.updater.automaticallyChecksForUpdates = value
                        }
                }
            }.padding(20).surface()
            SectionTitle("Recording bar").padding(.top, 6)
            VStack(spacing: 14) {
                HStack {
                    Label("Screen edge", systemImage: "rectangle.bottomthird.inset.filled")
                    Spacer()
                    Picker("Screen edge", selection: $overlay.edge) {
                        ForEach(BarEdge.allCases, id: \.self) { Text($0.rawValue) }
                    }.labelsHidden().pickerStyle(.segmented).frame(width: 212)
                }
                Divider()
                HStack {
                    Label("Play start and stop sounds", systemImage: "speaker.wave.2")
                    Spacer()
                    Toggle("Play start and stop sounds", isOn: $sounds.enabled).labelsHidden().toggleStyle(.switch).tint(.apricot)
                }
            }.padding(20).surface()
        }
    }
}

struct StyleView: View {
    @Bindable var engine: Dictation
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var sample: String {
        let style = engine.style
        let start = style.fillers ? "Um, send " : "Send "
        let repeats = style.repeats ? "me, me " : "me "
        return start + repeats + (style.digits ? "3" : "three") + " copies by Friday."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle("Example")
                Text("“Um, send me, me three copies by Friday.”").foregroundStyle(Color.muted)
                Text(sample).font(.custom("Georgia", size: 24)).contentTransition(.opacity)
                    .animation(reduce ? nil : .easeOut(duration: 0.18), value: sample)
            }.padding(24).frame(maxWidth: .infinity, alignment: .leading).surface()
            SectionTitle("Transcription").padding(.top, 8)
            VStack(spacing: 15) {
                option("Write numbers as digits", $engine.style.digits)
                Divider()
                option("Keep filler words", $engine.style.fillers)
                Divider()
                option("Keep repeated words", $engine.style.repeats)
            }.toggleStyle(.switch).tint(.apricot).padding(20).surface()
            Text("These preferences apply to your next dictation.").foregroundStyle(Color.muted)
        }
    }
    private func option(_ title: String, _ enabled: Binding<Bool>) -> some View {
        HStack { Text(title); Spacer(); Toggle(title, isOn: enabled).labelsHidden() }
    }
}
