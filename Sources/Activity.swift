import SwiftUI

struct ActivityCard: View {
    let engine: Dictation
    let ready: Bool
    let compact: Bool
    let openSettings: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        let totals = engine.history.totals
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                metric(totals.words.formatted(.number.notation(.compactName)), "total words")
                metric(totals.wpm.formatted(), "wpm")
                metric(totals.count.formatted(.number.notation(.compactName)), totals.count == 1 ? "dictation" : "dictations")
            }.frame(maxWidth: .infinity, alignment: .leading).padding(compact ? 18 : 24)
            Hairline()
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 7) {
                    Keycap(key: engine.shortcut.label)
                    Text("to dictate").fontWeight(.semibold)
                }
                Text("Hold to talk, then release to insert. Tap once for hands-free.")
                    .font(.custom("AvenirNext-Regular", size: 13)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                Button {
                    if ready { engine.toggle() } else { openSettings() }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: ready ? (engine.recording ? "checkmark" : "waveform") : "keyboard")
                        Text(ready ? (engine.recording ? "Finish" : "Dictate") : "Change shortcut")
                    }.font(.system(size: 14, weight: .medium))
                        .frame(maxWidth: .infinity, minHeight: 35)
                        .foregroundStyle(Color(white: 0.12))
                        .background(Color.apricot, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(.black.opacity(0.24), lineWidth: 1.5))
                }.buttonStyle(PressStyle()).padding(.top, 8)
                    .help(ready ? "Dictate directly to History" : "Open settings")
            }.padding(compact ? 18 : 24)
        }.surface()
    }

    private func metric(_ value: String, _ label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Text(value).font(.custom("Baskerville", size: 29)).tracking(-0.6)
                .contentTransition(reduce ? .opacity : .numericText())
                .animation(.easeOut(duration: 0.2), value: value)
            Text(label).font(.custom("AvenirNext-Medium", size: 15))
        }.lineLimit(1).minimumScaleFactor(0.75).frame(height: 32)
    }
}

struct Insights: View {
    let history: History
    @State private var apps: [AppUsage] = []
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        let totals = history.totals
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle("All time")
            HStack(spacing: 0) {
                metric(totals.words.formatted(), "Words")
                metric(totals.time, "Speaking time")
                metric(totals.wpm.formatted(), "Words / min")
                metric(totals.count.formatted(), "Dictations")
            }.padding(22).surface()
            SectionTitle("Words by app").padding(.top, 16)
            VStack(spacing: 22) {
                if apps.isEmpty {
                    Text("Dictate in an app to see its word count here.").foregroundStyle(Color.muted)
                }
                ForEach(apps, id: \.app) { usage in
                    VStack(spacing: 9) {
                        HStack {
                            Text(usage.app)
                            Spacer()
                            Text(usage.words.formatted()).monospacedDigit()
                        }
                        ProgressView(value: Double(usage.words), total: Double(max(1, apps.first?.words ?? 0)))
                            .tint(.apricot).accessibilityLabel(usage.app)
                    }
                }
            }.padding(24).frame(maxWidth: .infinity).surface(.paper)
        }
        .task(id: history.totals.count) {
            let result = await history.appUsage()
            guard !Task.isCancelled else { return }
            withAnimation(reduce ? nil : .easeOut(duration: 0.2)) { apps = result }
        }
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value).font(.custom("Baskerville", size: 29)).lineLimit(1).minimumScaleFactor(0.65)
            Text(label).foregroundStyle(Color.muted).font(.system(size: 13))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
