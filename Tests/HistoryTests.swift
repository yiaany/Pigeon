import Foundation
import Testing
@testable import Pigeon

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

@Test @MainActor func usageIncludesAllAppsRegardlessOfSearchAndPagination() async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let history = History(directory: directory)
    for (name, text) in [("Notes", "First note"), ("Mail", "One"), ("Notes", "Другая запись")] {
        history.save(Transcript(id: UUID(), date: .now, text: text, app: name, seconds: 1))
    }
    history.query = "One"
    history.refresh(limit: 1)
    await history.settle()
    #expect(history.rows.count == 1)
    let usage = await history.appUsage()
    #expect(usage.map(\.app) == ["Notes", "Mail"])
    #expect(usage.map(\.words) == [4, 1])
    history.clear()
    await history.settle()
    #expect(await history.appUsage().isEmpty)
}

@MainActor @Test func pasteLastUsesNewestSurvivingTranscriptAcrossSearchAndRestart() throws {
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let history = History(directory: dir)
    let now = Date()
    let recent = Transcript(id: UUID(), date: now, text: "new", app: "Notes", seconds: 2)
    history.save(recent)
    history.save(Transcript(id: UUID(), date: now.addingTimeInterval(-10), text: "old", app: "Mail", seconds: 1))
    history.query = "old"
    #expect(try history.latestText() == "new")
    #expect(try History(directory: dir).latestText() == "new")
    history.delete(recent)
    #expect(try history.latestText() == "old")
    history.clear()
    #expect(try history.latestText() == nil)
}
