import Foundation
import Testing
@testable import Wispr

@Test @MainActor func historySearchAndDeletion() async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let history = History(directory: directory)
    let entry = Transcript(id: UUID(), date: Date(), text: "Привет SwiftUI", app: "TextEdit", seconds: 2)
    history.save(entry)
    history.query = "привет"
    await history.settle()
    #expect(history.issue == nil)
    #expect(history.rows.first?.id == entry.id)
    #expect(history.totals.wpm == 60)
    history.delete(entry)
    await history.settle()
    #expect(history.totals.count == 0)
}
