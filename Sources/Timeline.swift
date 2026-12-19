import SwiftUI

struct Timeline: View {
    @Bindable var history: History
    var recent: Bool
    @State private var clearing = false
    @State private var copied: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if recent { SectionTitle("Recent dictations") }
            else {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.muted)
                    TextField("Search transcripts", text: $history.query).textFieldStyle(.plain)
                    if !history.query.isEmpty { IconButton(icon: "xmark.circle.fill", title: "Clear search") { history.query = "" } }
                    IconButton(icon: "trash", title: "Delete all transcripts") { clearing = true }
                        .disabled(history.totals.count == 0)
                }.padding(.horizontal, 12).frame(height: 40).surface()
            }
            if history.rows.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: history.query.isEmpty ? "waveform" : "magnifyingglass").font(.system(size: 24))
                    Text(history.query.isEmpty ? "Your first transcript will appear here." : "No matching transcripts.")
                }.foregroundStyle(Color.muted).frame(maxWidth: .infinity, minHeight: 140).surface()
            } else {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(history.rows.prefix(recent ? 12 : history.rows.count).enumerated()), id: \.element.id) { index, entry in
                        if index == 0 || !Calendar.current.isDate(entry.date, inSameDayAs: history.rows[index - 1].date) {
                            Text(entry.date, format: .dateTime.weekday(.wide).month(.wide).day().year())
                                .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.muted).padding(.top, index == 0 ? 0 : 20).padding(.bottom, 6)
                        }
                        HStack(alignment: .top, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.date, format: .dateTime.hour().minute()).monospacedDigit()
                                Text(entry.app).lineLimit(1).help(entry.app)
                            }.font(.system(size: 11)).foregroundStyle(Color.muted).frame(width: 72, alignment: .leading)
                            Text(entry.text).lineSpacing(3).textSelection(.enabled).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                            HStack(spacing: 0) {
                                IconButton(icon: copied == entry.id ? "checkmark" : "doc.on.doc", title: "Copy transcript") {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(entry.text, forType: .string)
                                    copied = entry.id
                                }
                                IconButton(icon: "trash", title: "Delete transcript") { history.delete(entry) }
                            }.padding(.top, -6)
                        }.padding(.vertical, 16)
                        Rectangle().fill(Color.line).frame(height: 1)
                    }
                    if history.more && !recent {
                        Button("Show more") { history.refresh(limit: history.rows.count + 75) }.padding(.top, 16)
                    }
                }
            }
        }.onDisappear { history.query = "" }
            .task(id: copied) { if copied != nil { try? await Task.sleep(for: .seconds(1)); if !Task.isCancelled { copied = nil } } }
            .alert("Delete all transcripts?", isPresented: $clearing) {
                Button("Delete All", role: .destructive) { history.clear() }
                Button("Cancel", role: .cancel) {}
            } message: { Text("This also clears your dictation statistics. You can’t undo this action.") }
    }
}

struct Statistics: View {
    let totals: Totals
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle("All time")
            metric(totals.words.formatted(), "words dictated")
            metric(totals.time, "speaking time")
            metric(totals.wpm.formatted(), "words per minute")
            metric(totals.count.formatted(), "dictations")
        }.frame(maxWidth: .infinity, alignment: .leading).padding(20).surface()
    }
    private func metric(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 22, weight: .medium)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            Text(label).foregroundStyle(Color.muted).font(.system(size: 12))
        }
    }
}
