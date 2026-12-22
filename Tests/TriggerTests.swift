import AppKit
import Testing
@testable import Pigeon

@Test func doubleTapKeepsTheOriginalRecording() {
    var t = Trigger()
    #expect(t.press(10) == .begin)
    #expect(t.release(10.08) == nil)
    #expect(t.press(10.21) == nil)
    #expect(t.release(10.3) == nil)
    #expect(t.press(11) == .finish)
    #expect(t.release(11.1) == nil)
    #expect(t.press(11.2) == .begin)
    #expect(t.press(11.5) == nil)
    #expect(t.release(12) == .finish)
}


@Test func captureSavesOnReleaseAndCanBeCancelled() {
    var capture = ShortcutCapture()
    #expect(capture.receive(.flagsChanged, code: 55, flags: .maskCommand) == .waiting)
    #expect(capture.receive(.keyDown, code: 2, flags: [.maskCommand, .maskShift], character: "d") == .waiting)
    #expect(capture.prompt == "⇧⌘ D")
    #expect(capture.receive(.flagsChanged, code: 55, flags: .maskShift) == .waiting)
    let binding = Shortcut(code: 2, flags: [.maskCommand, .maskShift], key: "D")
    #expect(capture.receive(.keyUp, code: 2, flags: []) == .save(binding))
    capture = ShortcutCapture()
    #expect(capture.receive(.keyDown, code: 2, flags: [], character: "d") == .waiting)
    #expect(capture.receive(.keyUp, code: 2, flags: []) == .save(Shortcut(code: 2, flags: [], key: "D")))
    #expect(capture.receive(.keyDown, code: 53, flags: []) == .cancel)
}

@Test func modifierAndFunctionKeyBindings() {
    var capture = ShortcutCapture()
    #expect(capture.receive(.flagsChanged, code: 63, flags: .maskSecondaryFn) == .waiting)
    #expect(capture.receive(.flagsChanged, code: 63, flags: []) == .save(.fn))
    capture = ShortcutCapture()
    #expect(capture.receive(.flagsChanged, code: 58, flags: .maskAlternate) == .waiting)
    #expect(capture.receive(.flagsChanged, code: 55, flags: [.maskCommand, .maskAlternate]) == .waiting)
    let chord = Shortcut(code: nil, flags: [.maskCommand, .maskAlternate])
    #expect(capture.receive(.flagsChanged, code: 58, flags: .maskCommand) == .save(chord))
    capture = ShortcutCapture()
    #expect(capture.receive(.keyDown, code: 122, flags: .maskSecondaryFn) == .waiting)
    #expect(capture.receive(.keyUp, code: 122, flags: []) == .save(Shortcut(code: 122, flags: [], key: "F1")))
}

@Test func shortcutRequiresExactModifiersAndReleasesOnce() {
    let binding = Shortcut(code: 2, flags: [.maskCommand, .maskShift], key: "D")
    var matcher = ShortcutMatcher()
    func send(_ type: CGEventType, _ code: Int64, _ flags: CGEventFlags, repeatKey: Bool = false) -> ShortcutMatcher.Response {
        matcher.receive(type, code: code, flags: flags, repeating: repeatKey, shortcut: binding)
    }
    #expect(send(.keyDown, 2, .maskCommand) == .pass)
    #expect(send(.keyDown, 2, [.maskCommand, .maskShift, .maskControl]) == .pass)
    #expect(send(.keyDown, 2, binding.flags) == .press)
    #expect(send(.keyDown, 2, binding.flags, repeatKey: true) == .swallow)
    #expect(send(.flagsChanged, 55, .maskShift) == .release)
    #expect(send(.keyUp, 2, []) == .swallow)
    #expect(send(.keyDown, 2, binding.flags) == .press)
    #expect(send(.keyUp, 2, binding.flags) == .release)
    #expect(send(.flagsChanged, 56, .maskCommand) == .pass)
}

@Test func shortcutReadsOldSettingsAndPersistsCustomKeys() throws {
    let name = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    defaults.set("Right Option", forKey: "shortcut")
    let old = Shortcut.load(from: defaults)
    var matcher = ShortcutMatcher()
    #expect(matcher.receive(.flagsChanged, code: 58, flags: .maskAlternate, repeating: false, shortcut: old) == .pass)
    #expect(matcher.receive(.flagsChanged, code: 61, flags: .maskAlternate, repeating: false, shortcut: old) == .press)
    #expect(matcher.receive(.flagsChanged, code: 61, flags: [], repeating: false, shortcut: old) == .release)
    let custom = Shortcut(code: 49, flags: [.maskControl, .maskShift], key: "Space")
    custom.save(to: defaults)
    #expect(Shortcut.load(from: defaults) == custom)
}

@MainActor @Test func localRecorderSuspendsDictationAndCommitsOnKeyUp() throws {
    let hotkey = Hotkey()
    let recorder = ShortcutRecorder()
    defer { recorder.stop() }
    let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
    func send(_ type: NSEvent.EventType, code: UInt16, flags: NSEvent.ModifierFlags = []) throws {
        let event = try #require(NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags,
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
            characters: " ", charactersIgnoringModifiers: " ", isARepeat: false, keyCode: code))
        NSApp.sendEvent(event)
    }
    var saved = [Shortcut]()
    recorder.start(hotkey: hotkey) { saved.append($0) }
    #expect(hotkey.capturing)
    try send(.keyDown, code: 49, flags: [.control, .shift])
    #expect(recorder.prompt == "⌃⇧ Space")
    #expect(saved.isEmpty)
    try send(.keyUp, code: 49)
    #expect(saved == [Shortcut(code: 49, flags: [.maskControl, .maskShift], key: "Space")])
    #expect(!hotkey.capturing)
    #expect(!recorder.editing)
    recorder.start(hotkey: hotkey) { saved.append($0) }
    try send(.keyDown, code: 53)
    #expect(!hotkey.capturing)
    #expect(saved.count == 1)
    recorder.start(hotkey: hotkey) { saved.append($0) }
    try send(.keyDown, code: 0)
    try send(.keyDown, code: 1)
    try send(.keyDown, code: 2)
    #expect(recorder.editing)
    try send(.keyUp, code: 1)
    #expect(saved.last?.codes == [0, 1, 2])
    #expect(!hotkey.capturing)
}

@Test func captureMultipleOrdinaryKeys() throws {
    for count in 2...4 {
        let codes = Array([Int64(0), 1, 2, 3].prefix(count))
        let flags: CGEventFlags = count == 2 ? [] : [.maskCommand, .maskShift]
        var capture = ShortcutCapture()
        for code in codes {
            #expect(capture.receive(.keyDown, code: code, flags: flags, character: ["a","s","d","f"][Int(code)]) == .waiting)
        }
        guard case .save(let shortcut) = capture.receive(.keyUp, code: 0, flags: flags) else {
            Issue.record("Expected the entire chord"); return
        }
        #expect(shortcut.codes == codes)
        #expect(shortcut.flags == flags)
        #expect(shortcut.label.hasSuffix(["A","S","D","F"].prefix(count).joined(separator: " + ")))
        let encoded = try JSONEncoder().encode(shortcut)
        #expect(try JSONDecoder().decode(Shortcut.self, from: encoded) == shortcut)
        var matcher = ShortcutMatcher()
        for code in codes.reversed() {
            let expected: ShortcutMatcher.Response = code == 0 ? .press : .deferKey
            #expect(matcher.receive(.keyDown, code: code, flags: flags, repeating: false, shortcut: shortcut) == expected)
        }
        #expect(matcher.receive(.keyDown, code: 1, flags: flags, repeating: true, shortcut: shortcut) == .swallow)
        for code in codes {
            let expected: ShortcutMatcher.Response = code == 0 ? .release : .swallow
            #expect(matcher.receive(.keyUp, code: code, flags: flags, repeating: false, shortcut: shortcut) == expected)
        }
    }
}

@Test func typingAndExpiredPrefixesDoNotStartDictation() {
    var matcher = ShortcutMatcher()
    let shortcut = Shortcut(code: 0, flags: [], key: "A + S", additionalCodes: [1])
    func send(_ type: CGEventType, _ code: Int64) -> ShortcutMatcher.Response {
        matcher.receive(type, code: code, flags: [], repeating: false, shortcut: shortcut)
    }
    #expect(send(.keyDown, 0) == .deferKey)
    #expect(send(.keyUp, 0) == .pass)
    #expect(send(.keyDown, 1) == .deferKey)
    #expect(send(.keyDown, 3) == .pass)
    #expect(send(.keyDown, 0) == .deferKey)
    matcher.expire()
    #expect(send(.keyDown, 1) == .deferKey)
}

@Test func pasteFiresOnceForOneTwoOrThreeKeys() {
    for n in 1...3 {
        let keys = Array([Int64(0), 1, 2].prefix(n))
        let shortcut = Shortcut(code: 0, flags: [], key: "A", additionalCodes: Array(keys.dropFirst()))
        var router = ShortcutRouter()
        var hits = 0
        func send(_ type: CGEventType, _ code: Int64, repeatKey: Bool = false) {
            let (action, response) = router.receive(type, code: code, flags: [], repeating: repeatKey,
                binding: .fn, pasteBinding: shortcut)
            if response == .press {
                #expect(action == .paste)
                hits += 1
            }
        }
        for code in keys.reversed() { send(.keyDown, code) }
        send(.keyDown, 0, repeatKey: true)
        for code in keys { send(.keyUp, code) }
        #expect(hits == 1)
        #expect(shortcut.takesOverTyping == (n == 1))
    }
}

@Test func pasteShortcutPersistenceAndCollisions() throws {
    let name = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    #expect(Shortcut.loadPaste(from: defaults, avoiding: .fn) == .paste)
    #expect(Shortcut.loadPaste(from: defaults, avoiding: .paste) == nil)
    let pair = Shortcut(code: 0, flags: [], key: "A + S", additionalCodes: [1])
    pair.save(to: defaults, forKey: "pasteShortcut")
    #expect(Shortcut.loadPaste(from: defaults, avoiding: .fn) == pair)
    #expect(Shortcut.load(from: defaults) == .fn)
    #expect(pair.conflicts(with: Shortcut(code: 1, flags: [], key: "S")))
    #expect(pair.conflicts(with: Shortcut(code: 1, flags: [], key: "S + A", additionalCodes: [0])))
    #expect(!pair.conflicts(with: .paste))
    #expect(Shortcut.paste.conflicts(with: Shortcut(code: 61, flags: .maskAlternate)))
    defaults.set(Data(), forKey: "pasteShortcut")
    #expect(Shortcut.loadPaste(from: defaults, avoiding: .fn) == nil)
}
