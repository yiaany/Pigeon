import AppKit
import Testing
@testable import Pigeon

@MainActor @Test func delayedReaderGetsOnlyTheCurrentSession() async {
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    board.setString("Before dictation", forType: .string)
    for text in ["First transcript", "Второй текст"] {
        let success = await Insertion.paste(text, board: board, focused: { true }) {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(340))
                #expect(board.string(forType: .string) == text)
            }
        }
        #expect(success)
        #expect(board.string(forType: .string) == "Before dictation")
    }
    _ = await Insertion.paste("Another transcript", board: board, focused: { true }) {
        board.clearContents()
        board.setString("New copy", forType: .string)
    }
    #expect(board.string(forType: .string) == "New copy")
    _ = await Insertion.paste("Stale target", board: board, focused: { false }) { Issue.record("Pasted after focus changed") }
    #expect(board.string(forType: .string) == "New copy")
}
