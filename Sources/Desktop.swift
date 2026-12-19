import SwiftUI

enum Page: String, CaseIterable {
    case home = "Home", history = "History", dictionary = "Dictionary", preferences = "Settings"
    var icon: String {
        switch self { case .home: "house"; case .history: "clock.arrow.circlepath"; case .dictionary: "book.closed"; case .preferences: "gearshape" }
    }
}

struct Desktop: View {
    let engine: Dictation
    @State var page: Page = .home
    @State private var hovered: Page?
    @AppStorage("theme") private var theme: Theme = .system
    private var name: String { NSFullUserName().split(separator: " ").first.map(String.init) ?? "" }
    private var title: String {
        if page != .home { return page.rawValue }
        let greeting = engine.history.totals.count == 0 ? "Welcome" : "Welcome back"
        return name.isEmpty ? greeting : "\(greeting), \(name)"
    }
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 9) {
                    Mark()
                    Text("Wispr").font(.system(size: 21, weight: .semibold)).tracking(-0.65)
                }.padding(.leading, 12).padding(.bottom, 25)
                ForEach(Page.allCases, id: \.self) { item in
                    if item == .preferences { Spacer() }
                    Button { page = item } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.icon).frame(width: 19)
                            Text(item.rawValue).fontWeight(page == item ? .semibold : .regular)
                            Spacer()
                        }.padding(.horizontal, 12).frame(height: 36)
                            .background(Color.ink.opacity(page == item ? 0.095 : hovered == item ? 0.055 : 0), in: RoundedRectangle(cornerRadius: 9))
                            .contentShape(Rectangle())
                    }.buttonStyle(PressStyle()).onHover { hovered = $0 ? item : nil }
                        .accessibilityAddTraits(page == item ? .isSelected : [])
                }
            }.padding(.horizontal, 12).padding(.top, 55).padding(.bottom, 20).frame(width: 182)
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Text(title).font(.system(size: 25, weight: .semibold)).tracking(-0.7).lineLimit(1)
                    Spacer()
                    if engine.ready {
                        Button { engine.toggle() } label: {
                            ActionLabel(title: engine.recording ? "Finish" : "Dictate", symbol: engine.recording ? "checkmark" : "mic.fill")
                        }.buttonStyle(PressStyle())
                    }
                    IconButton(icon: "circle.lefthalf.filled", title: "Change appearance") {
                        theme = (theme.scheme ?? (NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light)) == .dark ? .light : .dark
                    }
                }.frame(height: 42).padding(.top, 25).padding(.horizontal, 34).padding(.bottom, 20)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let issue = engine.history.issue { Text(issue).foregroundStyle(Color.highlight) }
                        switch page {
                        case .home:
                            HStack(alignment: .top, spacing: 24) {
                                VStack(alignment: .leading, spacing: 22) {
                                    if !engine.ready { Setup(engine: engine) }
                                    if engine.ready || engine.history.totals.count > 0 {
                                        Timeline(history: engine.history, recent: true)
                                        if engine.history.totals.count > 12 { Button("View all transcripts") { page = .history } }
                                    }
                                }.frame(maxWidth: .infinity)
                                VStack(spacing: 18) {
                                    if engine.ready || engine.history.totals.count > 0 { Statistics(totals: engine.history.totals) }
                                    guide
                                }.frame(width: 198)
                            }
                        case .history: Timeline(history: engine.history, recent: false)
                        case .dictionary: DictionaryView(history: engine.history)
                        case .preferences: Preferences(engine: engine)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 34).padding(.bottom, 32)
                }.id(page)
            }.background(Color.paper, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.line))
                .padding([.bottom, .trailing], 7).padding(.top, 34)
        }.foregroundStyle(Color.ink).font(.system(size: 13)).background(Color.rail.ignoresSafeArea())
            .frame(minWidth: 910, minHeight: 610)
    }

    private var guide: some View {
        VStack(alignment: .leading, spacing: 17) {
            SectionTitle("How to dictate")
            Keycap(key: engine.shortcut.rawValue)
            Text("Hold to talk. Release to insert your text.")
            Divider()
            Text("Tap once or twice to go hands-free. Tap again to finish.")
            HStack(spacing: 9) { Keycap(key: "esc"); Text("Cancel") }
            Button { page = .preferences } label: { Text("Change shortcut").foregroundStyle(Color.highlight).fontWeight(.medium) }.buttonStyle(.plain)
        }.lineSpacing(3).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(20).surface()
    }
}
