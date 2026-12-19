import SwiftUI

struct DictionaryView: View {
    let history: History
    @State private var spelling = ""
    @State private var heard = ""
    @State private var editing: UUID?
    @FocusState private var focused: Bool
    private var word: String { spelling.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var alias: String { heard.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Give Rumble a spelling hint for names and technical terms. Add a misheard phrase to replace it whenever it appears.")
                .foregroundStyle(Color.muted).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 13) {
                HStack(spacing: 16) {
                    VStack(alignment: .leading) {
                        Text("Preferred spelling").fontWeight(.medium)
                        TextField("SwiftUI", text: $spelling).focused($focused)
                    }
                    VStack(alignment: .leading) {
                        Text("Heard as (optional)").fontWeight(.medium)
                        TextField("swift you eye", text: $heard)
                    }
                }.controlSize(.large).onSubmit(save)
                HStack {
                    if editing != nil { Button("Cancel", action: reset) }
                    Spacer()
                    Button(action: save) { ActionLabel(title: editing == nil ? "Add word" : "Save changes", symbol: editing == nil ? "plus" : "checkmark") }
                        .buttonStyle(PressStyle()).disabled(!valid).opacity(valid ? 1 : 0.6)
                }
            }.padding(20).surface()
            SectionTitle("My words (\(history.terms.count))")
            ForEach(history.terms) { term in
                HStack {
                    Text(term.spelling).fontWeight(.medium)
                    if !term.heard.isEmpty { Text("Replaces “\(term.heard)”").foregroundStyle(Color.muted) }
                    Spacer()
                    IconButton(icon: "pencil", title: "Edit word") {
                        spelling = term.spelling; heard = term.heard; editing = term.id; focused = true
                    }
                    IconButton(icon: "trash", title: "Delete word") { if editing == term.id { reset() }; history.remove(term) }
                }
                Divider()
            }
        }
    }
    private var valid: Bool { !word.isEmpty && word.count <= 100 && alias.count <= 100 }
    private func reset() { spelling = ""; heard = ""; editing = nil }
    private func save() {
        guard valid else { return }
        let existing = history.terms.first { $0.spelling.lowercased() == word.lowercased() }
        history.add(Term(id: editing ?? existing?.id ?? UUID(), spelling: word, heard: alias))
        reset(); focused = true
    }
}
