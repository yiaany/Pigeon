import AppKit
import Synchronization

/// A separate data source for every paste. Never reuse a previous transcript.
private final class PasteReceipt: NSObject, NSPasteboardItemDataProvider {
    let text: String
    private let read = Mutex<ContinuousClock.Instant?>(nil)
    init(_ text: String) { self.text = text }
    var lastRead: ContinuousClock.Instant? { read.withLock { $0 } }
    func pasteboard(_ pasteboard: NSPasteboard?, item: NSPasteboardItem, provideDataForType type: NSPasteboard.PasteboardType) {
        if item.setString(text, forType: type) { read.withLock { $0 = .now } }
    }
}

@MainActor enum Insertion {
    static func send(_ text: String, to destination: Destination) async -> Bool {
        guard !text.isEmpty, destination.unchanged else { return false }
        // Web editors can acknowledge AXSelectedText without editing their document.
        // Use one targeted paste so the editor receives its normal input events.
        guard let down = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: true),
              let up = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: false) else { return false }
        down.flags = .maskCommand; up.flags = .maskCommand
        return await paste(text, board: .general, focused: { destination.unchanged }) {
            down.postToPid(destination.pid); up.postToPid(destination.pid)
        }
    }

    static func paste(_ text: String, board: NSPasteboard, focused: () -> Bool, inject: () -> Void) async -> Bool {
        let savedCount = board.changeCount
        var saved = [NSPasteboardItem]()
        for item in board.pasteboardItems ?? [] {
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            if copy.types.isEmpty { return false }
            saved.append(copy)
        }
        let receipt = PasteReceipt(text)
        let item = NSPasteboardItem()
        guard item.setDataProvider(receipt, forTypes: [.string]), focused(),
              board.changeCount == savedCount else { return false }
        board.clearContents()
        let published = board.writeObjects([item])
        let ownership = board.changeCount
        defer {
            if board.changeCount == ownership {
                board.clearContents()
                if !saved.isEmpty { board.writeObjects(saved) }
            }
        }
        guard published, focused(), board.changeCount == ownership else { return false }
        let sent = ContinuousClock.now
        inject()
        // A clipboard manager can read before the target does. Ignore early reads,
        // then leave enough quiet time for browser probes and multi-stage paste.
        while sent.duration(to: .now) < .seconds(3) {
            do { try await Task.sleep(for: .milliseconds(25)) } catch { return false }
            if board.changeCount != ownership { return false }
            if let read = receipt.lastRead, read >= sent, read.duration(to: .now) >= .milliseconds(220) { return true }
        }
        return false
    }
}
