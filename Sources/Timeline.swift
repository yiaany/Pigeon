import SwiftUI

struct Timeline: View {
    @Bindable var history: History
    let recent: Bool
    let compact: Bool
    var openHistory: () -> Void = {}
    @State private var clearing = false
    @State private var searching = false
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce

    private var groups: [(day: Date, entries: [Transcript])] {
        let calendar = Calendar.current
        let items = history.rows.prefix(recent && !searching ? 12 : history.rows.count)
        return Dictionary(grouping: items) { calendar.startOfDay(for: $0.date) }
            .map { (day: $0.key, entries: $0.value) }.sorted { $0.day > $1.day }
    }

    private func label(_ day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return "Today’s dictations" }
        if Calendar.current.isDateInYesterday(day) { return "Yesterday’s dictations" }
        return day.formatted(.dateTime.month(.wide).day().year().locale(Locale(identifier: "en_US")))
    }

    var body: some View {
        let days = groups
        LazyVStack(alignment: .leading, spacing: 0) {
            toolbar(firstDay: days.first?.day ?? Date())
            if days.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: history.query.isEmpty ? "waveform" : "magnifyingglass").font(.system(size: 24))
                    Text(history.query.isEmpty ? "Your first dictation will appear here." : "No matching transcripts.")
                }.foregroundStyle(Color.muted).frame(maxWidth: .infinity, minHeight: 160).surface(.paper)
            }
            ForEach(days, id: \.day) { group in
                if group.day != days.first?.day || searching || !recent {
                    SectionTitle(label(group.day)).padding(.top, 24).padding(.bottom, 12)
                }
                VStack(spacing: 0) {
                    ForEach(group.entries) { entry in
                        if entry.id != group.entries.first?.id { Hairline() }
                        TranscriptRow(entry: entry, compact: compact) { history.delete(entry) }
                    }
                }.surface(.paper)
            }
            if recent && !searching && history.totals.count > 12 {
                Button("View all dictations", action: openHistory).padding(.top, 16)
            } else if history.more && (!recent || searching) {
                Button("Show more") { history.refresh(limit: history.rows.count + 75) }.padding(.top, 16)
            }
        }
        .onDisappear { history.query = "" }
        .alert("Delete all transcripts?", isPresented: $clearing) {
            Button("Delete All", role: .destructive) { history.clear() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This also clears your dictation statistics. You can’t undo this action.") }
    }

    private func toolbar(firstDay: Date) -> some View {
        HStack(spacing: 6) {
            if recent && !searching {
                SectionTitle(label(firstDay)).lineLimit(1)
                Spacer(minLength: 0)
                Button(action: openHistory) {
                    Label("View history", systemImage: "clock.arrow.circlepath")
                        .font(.custom("AvenirNext-Medium", size: 12)).padding(.horizontal, 12).frame(height: 32)
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.line))
                }.buttonStyle(PressStyle())
                IconButton(icon: "magnifyingglass", title: "Search all dictations") {
                    searching = true
                }.keyboardShortcut("f", modifiers: .command)
            } else {
                HStack(spacing: 9) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.muted)
                    TextField("Search all dictations", text: $history.query)
                        .textFieldStyle(.plain).focused($focused)
                        .onAppear { focused = searching }
                        .onExitCommand { endSearch() }
                    if searching || !history.query.isEmpty {
                        IconButton(icon: "xmark", title: "Clear search", action: endSearch)
                    }
                }.padding(.leading, 13).padding(.trailing, 4).frame(height: 38)
                    .background(Color.inset, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(focused ? Color.muted : .line))
                if !recent {
                    IconButton(icon: "trash", title: "Delete all transcripts") { clearing = true }
                        .disabled(history.totals.count == 0)
                }
            }
        }.frame(height: 40)
            .padding(.top, recent ? 12 : 0).padding(.bottom, recent ? 4 : 0)
            .animation(reduce ? nil : .spring(duration: 0.22, bounce: 0), value: searching)
    }

    private func endSearch() {
        history.query = ""
        searching = false
        focused = false
    }
}

private struct TranscriptRow: View {
    let entry: Transcript
    let compact: Bool
    let delete: () -> Void
    @State private var hover = false
    @State private var copied = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        let show = hover || copied || voiceOver
        HStack(spacing: compact ? 10 : 16) {
            Text(Self.timestamp.string(from: entry.date)).font(.custom("AvenirNext-Regular", size: 12))
                .foregroundStyle(Color.muted).lineLimit(1).frame(width: compact ? 58 : 82, alignment: .leading)
                .help(entry.app)
            Text(entry.text).font(.custom("AvenirNext-Regular", size: 14)).lineSpacing(1).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 2) {
                IconButton(icon: copied ? "checkmark" : "square.on.square", title: copied ? "Copied" : "Copy transcript", action: copy)
                IconButton(icon: "trash", title: "Delete transcript", action: delete)
            }.opacity(show ? 1 : 0).allowsHitTesting(show)
                .offset(x: show || reduce ? 0 : 4)
                .animation(.easeOut(duration: 0.14), value: show)
        }
        .padding(.horizontal, compact ? 12 : 16).padding(.vertical, 14)
        .frame(minHeight: 54)
        .background(hover ? Color.inset : Color.clear).contentShape(Rectangle())
        .animation(.easeOut(duration: 0.12), value: hover)
        .onHover { hover = $0 }
        .contextMenu {
            Text(entry.app)
            Button("Copy transcript", action: copy)
            Button("Delete transcript", role: .destructive, action: delete)
        }
        .task(id: copied) {
            guard copied else { return }
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            copied = false
        }
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        copied = NSPasteboard.general.setString(entry.text, forType: .string)
    }

    private static let timestamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "h:mma"
        formatter.amSymbol = "am"
        formatter.pmSymbol = "pm"
        return formatter
    }()
}
