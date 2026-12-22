import Foundation
import GRDB
import Observation

struct Transcript: Codable, FetchableRecord, PersistableRecord, Identifiable, Sendable {
    let id: String
    let date: Date
    let text: String
    let app: String
    let seconds: Double
    let words: Int
    init(id: UUID, date: Date, text: String, app: String, seconds: Double) {
        self.id = id.uuidString; self.date = date; self.text = text; self.app = app; self.seconds = seconds
        words = text.split(whereSeparator: \.isWhitespace).count
    }
}

struct Totals: FetchableRecord, Decodable {
    var words = 0, seconds = 0.0, count = 0
    var wpm: Int { seconds > 0 ? Int((Double(words) * 60 / seconds).rounded()) : 0 }
    var time: String {
        let s = Int(seconds.rounded())
        if s < 60 { return "\(s)s" }
        if s < 3600 { return "\(s / 60)m \(s % 60)s" }
        return "\(s / 3600)h \(s / 60 % 60)m"
    }
}

@MainActor @Observable final class History {
    private let queue: DatabaseQueue?
    private(set) var totals = Totals()
    private(set) var rows: [Transcript] = []
    private(set) var terms: [Term] = []
    private(set) var more = false
    var query = "" { didSet { if oldValue != query { refresh() } } }
    var issue: String?
    private var reload: Task<Void, Never>?

    init(directory: URL = ModelFiles.support) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let db = try DatabaseQueue(path: directory.appending(path: "history.sqlite").path)
            try db.write { db in
                try db.execute(sql: """
                CREATE TABLE IF NOT EXISTS transcript (
                    id TEXT PRIMARY KEY, date DATETIME NOT NULL, text TEXT NOT NULL,
                    app TEXT NOT NULL, seconds REAL NOT NULL, words INTEGER NOT NULL);
                CREATE INDEX IF NOT EXISTS chronological ON transcript(date DESC);
                CREATE TABLE IF NOT EXISTS term (id TEXT PRIMARY KEY, spelling TEXT NOT NULL, heard TEXT NOT NULL);
                """)
            }
            queue = db
        } catch { queue = nil; issue = error.localizedDescription }
        refresh()
    }

    private func write(_ change: (Database) throws -> Void) {
        guard let queue else { issue = "History is unavailable. Restart Pigeon to try again."; return }
        do { try queue.write(change); refresh() } catch { issue = error.localizedDescription }
    }
    func latestText() throws -> String? {
        guard let queue else { throw PigeonError.message("History is unavailable.") }
        return try queue.read { db in
            try String.fetchOne(db, sql: "SELECT text FROM transcript ORDER BY date DESC, rowid DESC LIMIT 1")
        }
    }
    func save(_ entry: Transcript) { write { try entry.insert($0) } }
    func delete(_ entry: Transcript) { write { _ = try entry.delete($0) } }
    func clear() { write { _ = try Transcript.deleteAll($0) } }
    func add(_ term: Term) { write { try term.save($0) } }
    func remove(_ term: Term) { write { _ = try term.delete($0) } }

    func settle() async { await reload?.value }
    func refresh(limit: Int = 75) {
        guard let queue else { return }
        reload?.cancel()
        let filter = query.trimmingCharacters(in: .whitespacesAndNewlines)
        reload = Task {
            do {
                if !filter.isEmpty { try await Task.sleep(for: .milliseconds(120)) }
                let result = try await queue.read { db in
                    let totals = try Totals.fetchOne(db, sql: "SELECT coalesce(sum(words),0) words, coalesce(sum(seconds),0) seconds, count(*) count FROM transcript")
                    let terms = try Term.fetchAll(db, sql: "SELECT * FROM term ORDER BY rowid DESC")
                    let entries = try Transcript.fetchAll(db, sql: """
                        SELECT * FROM transcript WHERE ? = '' OR instr(swiftLocalizedLowercaseString(text),swiftLocalizedLowercaseString(?)) > 0
                        ORDER BY date DESC LIMIT ?
                        """, arguments: [filter, filter, limit + 1])
                    return (totals, terms, entries)
                }
                try Task.checkCancellation()
                totals = result.0 ?? Totals(); terms = result.1
                more = result.2.count > limit
                rows = Array(result.2.prefix(limit))
            } catch { if !Task.isCancelled { issue = error.localizedDescription } }
        }
    }
}

extension Term: FetchableRecord, PersistableRecord {}

struct AppUsage: FetchableRecord, Decodable, Sendable {
    let app: String
    let words: Int
}

extension History {
    func appUsage() async -> [AppUsage] {
        guard let queue else { return [] }
        do {
            return try await queue.read { db in
                try AppUsage.fetchAll(db, sql: """
                    SELECT app, sum(words) AS words FROM transcript
                    GROUP BY app ORDER BY words DESC, app COLLATE NOCASE
                    """)
            }
        } catch {
            if !Task.isCancelled { issue = "Couldn’t read activity by app." }
            return []
        }
    }
}
