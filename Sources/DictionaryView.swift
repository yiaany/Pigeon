import SwiftUI

struct DictionaryView: View {
    let history: History
    private enum Filter: String, CaseIterable {
        case all = "All", spelling = "Spellings", replacements = "Replacements"
    }

    @State private var filter: Filter = .all
    @State private var search = ""
    @State private var searching = false
    @State private var alphabetical = false
    @State private var editing: Term?
    @AppStorage("hideDictionaryIntro") private var hideIntro = false
    @FocusState private var focused: Bool
    @Namespace private var tabs
    @Environment(\.accessibilityReduceMotion) private var reduce

    private var entries: [Term] {
        let matches = history.terms.filter { term in
            if filter == .spelling && !term.heard.isEmpty { return false }
            if filter == .replacements && term.heard.isEmpty { return false }
            return search.isEmpty || term.spelling.localizedCaseInsensitiveContains(search)
                || term.heard.localizedCaseInsensitiveContains(search)
        }
        return alphabetical ? matches.sorted { $0.spelling.localizedStandardCompare($1.spelling) == .orderedAscending } : matches
    }

    var body: some View {
        let words = entries
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Text("Dictionary").pageTitle()
                Spacer()
                Button { editing = Term(spelling: "", heard: "") } label: {
                    ActionLabel(title: "Add new", symbol: "")
                }.buttonStyle(PressStyle())
            }.padding(.bottom, 14)
            controls
            if !hideIntro {
                introduction.transition(reduce ? .opacity : .opacity.combined(with: .scale(scale: 0.98)))
            }
            if words.isEmpty {
                Text(history.terms.isEmpty ? "Add a spelling or a phrase you often correct." : "No matching words.")
                    .foregroundStyle(Color.muted).frame(maxWidth: .infinity, minHeight: 95).surface(.paper)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(words) { term in
                        if words.first?.id != term.id { Hairline() }
                        HStack(spacing: 6) {
                            if !term.heard.isEmpty {
                                Text(term.heard).foregroundStyle(Color.muted)
                                Image(systemName: "arrow.right").font(.system(size: 12)).foregroundStyle(Color.muted)
                            }
                            Text(term.spelling).fontWeight(.medium)
                            Spacer()
                            IconButton(icon: "pencil", title: "Edit word") { editing = term }
                            IconButton(icon: "trash", title: "Delete word") { history.remove(term) }
                        }.padding(.leading, 16).padding(.trailing, 10).padding(.vertical, 10)
                    }
                }.surface(.paper)
            }
        }
        .sheet(item: $editing) { term in
            WordEditor(history: history, draft: term) {
                search = ""
                filter = .all
                editing = nil
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 6) {
            if searching {
                TextField("Search words and phrases", text: $search).textFieldStyle(.plain)
                    .focused($focused).onAppear { focused = true }.onExitCommand { closeSearch() }
                IconButton(icon: "xmark", title: "Close search", action: closeSearch)
            } else {
                HStack(spacing: 24) {
                    ForEach(Filter.allCases, id: \.self) { item in
                        Button { filter = item } label: {
                            Text(item.rawValue).fontWeight(.medium).frame(height: 44)
                                .foregroundStyle(item == filter ? Color.ink : .muted)
                                .overlay(alignment: .bottom) {
                                    if item == filter {
                                        Rectangle().fill(Color.ink).frame(height: 2)
                                            .matchedGeometryEffect(id: "filter", in: tabs)
                                    }
                                }
                        }.buttonStyle(.plain).accessibilityAddTraits(item == filter ? .isSelected : [])
                    }
                }.animation(reduce ? nil : .spring(duration: 0.22, bounce: 0), value: filter)
                Spacer()
                IconButton(icon: "magnifyingglass", title: "Search dictionary") { searching = true }
                    .keyboardShortcut("f", modifiers: .command)
            }
            IconButton(icon: alphabetical ? "clock" : "arrow.up.arrow.down",
                       title: alphabetical ? "Newest first" : "Sort alphabetically") { alphabetical.toggle() }
        }.frame(height: 44)
            .background(alignment: .bottom) { Hairline() }
            .animation(.easeOut(duration: 0.16), value: searching)
    }

    private func closeSearch() { search = ""; searching = false }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Make every name sound familiar.").font(.custom("Georgia", size: 30)).tracking(-0.7)
            Text("Add a name or technical term to guide spelling. Use “Heard as” to replace a phrase that Pigeon often gets wrong.")
                .lineSpacing(4).frame(maxWidth: 560, alignment: .leading).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Text("swift you eye").foregroundStyle(.white.opacity(0.82))
                Image(systemName: "arrow.right").font(.caption)
                Text("SwiftUI").fontWeight(.semibold)
            }.padding(.horizontal, 12).frame(height: 34).background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(24).padding(.trailing, 24).frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                LinearGradient(colors: [Color(red: 0.16, green: 0.12, blue: 0.18),
                                        Color(red: 0.34, green: 0.18, blue: 0.12),
                                        Color(red: 0.68, green: 0.38, blue: 0.16)],
                               startPoint: .leading, endPoint: .trailing)
                RadialGradient(colors: [Color(red: 0.13, green: 0.12, blue: 0.23), .clear],
                               center: UnitPoint(x: 0.68, y: 0), startRadius: 24, endRadius: 208)
                RadialGradient(colors: [Color.orange.opacity(0.42), .clear],
                               center: UnitPoint(x: 0.16, y: 1.25), startRadius: 0, endRadius: 208)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { withAnimation(.easeOut(duration: 0.18)) { hideIntro = true } } label: {
                Image(systemName: "xmark").frame(width: 32, height: 32).contentShape(Rectangle())
            }.buttonStyle(PressStyle()).padding(8).accessibilityLabel("Dismiss dictionary tip")
        }
        .foregroundStyle(.white).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private struct WordEditor: View {
    let history: History
    @State var draft: Term
    let saved: () -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    private var word: String { draft.spelling.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var alias: String { draft.heard.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var editing: Bool { history.terms.contains { $0.id == draft.id } }
    private var duplicate: Bool {
        history.terms.contains { $0.id != draft.id && $0.spelling.lowercased() == word.lowercased() }
    }
    private var valid: Bool { !word.isEmpty && word.count <= 100 && alias.count <= 100 && !duplicate }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(editing ? "Edit word" : "Add a word").font(.title2.bold())
            LabeledContent("Preferred spelling") {
                TextField("SwiftUI", text: $draft.spelling).focused($focused)
            }
            LabeledContent("Heard as (optional)") {
                TextField("swift you eye", text: $draft.heard)
            }
            if duplicate { Text("This spelling is already in your dictionary.") }
            if word.count > 100 || alias.count > 100 { Text("Use up to 100 characters in each field.") }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(editing ? "Save changes" : "Add word") {
                    history.add(Term(id: draft.id, spelling: word, heard: alias))
                    saved()
                }.keyboardShortcut(.defaultAction).disabled(!valid)
            }
        }.padding(26).frame(width: 448).controlSize(.large).onAppear { focused = true }
    }
}
