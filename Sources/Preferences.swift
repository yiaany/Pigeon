import SwiftUI

struct Preferences: View {
    @Bindable var engine: Dictation
    @AppStorage("theme") private var theme: Theme = .system
    var body: some View {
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
                    Picker("Dictation shortcut", selection: $engine.shortcut) {
                        ForEach(Shortcut.allCases, id: \.self) { Text($0.rawValue) }
                    }.labelsHidden().frame(width: 157).disabled(engine.recording)
                }
            }.padding(20).surface()
            SectionTitle("Transcription").padding(.top, 14)
            VStack(spacing: 15) {
                Toggle("Write numbers as digits", isOn: $engine.style.digits)
                Divider()
                Toggle("Keep filler words", isOn: $engine.style.fillers)
                Divider()
                Toggle("Keep repeated words", isOn: $engine.style.repeats)
            }.toggleStyle(.switch).padding(20).surface()
            Text("Rumble 2 Flash · 8-bit · Automatic language detection").foregroundStyle(Color.muted)
            Label("Wispr saves text and statistics locally. Audio is never saved.", systemImage: "lock")
                .foregroundStyle(Color.muted).font(.system(size: 12))
        }
    }
}
