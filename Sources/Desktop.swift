import SwiftUI

enum Page: String, CaseIterable {
    case home = "Home", history = "History", insights = "Insights", dictionary = "Dictionary"
    case style = "Style", preferences = "Settings", help = "Help"
}

struct Desktop: View {
    let engine: Dictation
    let ready: Bool
    @Binding var page: Page
    var displayName = NSFullUserName()
    @State private var collapsed = false
    @State private var hovered: Page?
    @State private var privacy = false
    @State private var shortcuts = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.colorScheme) private var scheme
    @Namespace private var selection
    @AppStorage("theme") private var theme: Theme = .system

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            HStack(spacing: 0) {
                navigation
                    .frame(width: collapsed ? 60 : 216)
                GeometryReader { bounds in
                    let compact = bounds.size.width < 870
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            if let issue = engine.history.issue { Text(issue).foregroundStyle(Color.muted) }
                            if page != .dictionary {
                                Text(page == .home ? greeting : page.rawValue).pageTitle()
                                    .lineLimit(1).truncationMode(.tail)
                            }
                            content(compact: compact)
                        }
                        .frame(maxWidth: page == .home ? 1220 : 800, alignment: .leading)
                        .padding(compact ? 26 : 40)
                        .frame(maxWidth: .infinity)
                    }
                    .id(page)
                    .transition(reduce ? .opacity : .asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 6)), removal: .opacity))
                }
                .animation(.easeOut(duration: 0.18), value: page)
                .background(Color.paper)
                .clipShape(RoundedRectangle(cornerRadius: 23))
                .overlay(RoundedRectangle(cornerRadius: 23).strokeBorder(Color.line).allowsHitTesting(false))
                .padding([.trailing, .bottom], 8)
            }
        }
        .foregroundStyle(Color.ink).font(.system(size: 14)).tint(Color.ink)
        .background(Color.rail).ignoresSafeArea(.container, edges: .top)
        .frame(minWidth: 910, minHeight: 610)
    }

    private var greeting: String {
        let first = displayName.split(separator: " ").first.map(String.init) ?? ""
        let prefix = engine.history.totals.count == 0 ? "Welcome" : "Welcome back"
        return first.isEmpty ? prefix : "\(prefix), \(first)"
    }

    private var titleBar: some View {
        HStack(spacing: 4) {
            IconButton(icon: "sidebar.left", title: "Toggle sidebar") {
                withAnimation(reduce ? nil : .spring(duration: 0.28, bounce: 0)) { collapsed.toggle() }
            }.keyboardShortcut("s", modifiers: [.command, .control])
                .offset(y: -8) // Native traffic lights are centered 16 pt from the top.
            Spacer()
            if ready && (page != .home || engine.recording) {
                IconButton(icon: engine.recording ? "checkmark.circle" : "waveform",
                           title: engine.recording ? "Finish dictation" : "Dictate to History") { engine.toggle() }
            }
            Button { privacy.toggle() } label: {
                Label("On this Mac", systemImage: "lock")
                    .font(.custom("AvenirNext-Medium", size: 14))
                    .padding(.horizontal, 12).frame(height: 32)
                    .background(Color.plumWash, in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(Color.plum)
            }.buttonStyle(PressStyle()).padding(.trailing, 2)
                .popover(isPresented: $privacy) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Local dictation", systemImage: "lock").font(.headline)
                        Text("Pigeon processes your speech on this Mac. Your transcripts and dictionary stay here. Audio is never saved.")
                            .fixedSize(horizontal: false, vertical: true).lineSpacing(3)
                        Button("Open data folder") { NSWorkspace.shared.open(ModelFiles.support) }
                    }.padding(20).frame(width: 300)
                }
            IconButton(icon: scheme == .dark ? "sun.max" : "moon", title: "Change appearance") {
                theme = scheme == .dark ? .light : .dark
            }
            IconButton(icon: "keyboard", title: "Keyboard shortcuts") { shortcuts.toggle() }
                .popover(isPresented: $shortcuts) {
                    ShortcutGuide(shortcut: engine.shortcut, paste: engine.pasteShortcut).padding(22).frame(width: 322)
                }
            IconButton(icon: "person.crop.circle", title: "My activity") { page = .insights }
        }
        .padding(.leading, 84).padding(.trailing, 8).frame(height: 48)
        .background(Color.clear.contentShape(Rectangle()).gesture(WindowDragGesture()))
    }

    private var navigation: some View {
        VStack(alignment: .leading, spacing: 4) {
            Group {
                if collapsed {
                    Mark().frame(width: 36, height: 36)
                } else {
                    Image(.wordmark).renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Color.ink).frame(width: 116, height: 34).padding(.leading, 9)
                }
            }.accessibilityLabel("Pigeon").frame(height: 24).padding(.top, 16).padding(.bottom, 27)
            ForEach(Page.allCases, id: \.self) { item in
                if item == .preferences { Spacer(); Hairline().padding(.bottom, 6) }
                Button { page = item } label: {
                    HStack(spacing: 8) {
                        NavigationGlyph(item: item)
                        if !collapsed { Text(item.rawValue).font(.custom("AvenirNext-Medium", size: 14)).fixedSize() }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 9).frame(height: 36)
                    .background {
                        if page == item {
                            RoundedRectangle(cornerRadius: 6).fill(Color.selected)
                                .matchedGeometryEffect(id: "selectedPage", in: selection)
                        } else if hovered == item {
                            RoundedRectangle(cornerRadius: 6).fill(Color.ink.opacity(0.055))
                        }
                    }.contentShape(Rectangle())
                }.buttonStyle(PressStyle()).help(item.rawValue).accessibilityLabel(item.rawValue)
                    .onHover { hovered = $0 ? item : nil }
                    .accessibilityAddTraits(page == item ? .isSelected : [])
            }
        }.animation(reduce ? nil : .spring(duration: 0.24, bounce: 0), value: page)
            .animation(.easeOut(duration: 0.12), value: hovered)
            .padding(.horizontal, 12).padding(.bottom, 12).clipped()
    }

    @ViewBuilder private func content(compact: Bool) -> some View {
        switch page {
        case .home:
            HStack(alignment: .top, spacing: compact ? 16 : 24) {
                VStack(spacing: 24) {
                    if !ready { Setup(engine: engine) }
                    if ready || engine.history.totals.count > 0 {
                        Timeline(history: engine.history, recent: true, compact: compact) { page = .history }
                    }
                }.frame(maxWidth: .infinity)
                ActivityCard(engine: engine, ready: ready, compact: compact) { page = .preferences }
                    .frame(width: compact ? 212 : 250)
            }
        case .history: Timeline(history: engine.history, recent: false, compact: compact)
        case .insights: Insights(history: engine.history)
        case .dictionary: DictionaryView(history: engine.history)
        case .style: StyleView(engine: engine)
        case .preferences: Preferences(engine: engine)
        case .help: ShortcutGuide(shortcut: engine.shortcut, paste: engine.pasteShortcut).padding(24).surface()
        }
    }
}

struct ShortcutGuide: View {
    let shortcut: Shortcut
    let paste: Shortcut?
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            SectionTitle("How to dictate")
            HStack { Keycap(key: shortcut.label); Text("Hold to talk, release to insert.") }
            Text("Tap once or twice to go hands-free. Tap again to finish.").lineSpacing(3)
            Hairline()
            if let paste { HStack { Keycap(key: paste.label); Text("Paste last dictation") } }
            HStack { Keycap(key: "esc"); Text("Cancel dictation") }
            Text("Change the dictation shortcut in Settings.")
                .foregroundStyle(Color.muted).lineSpacing(3)
        }.frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
    }
}
