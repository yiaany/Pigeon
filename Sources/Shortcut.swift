import AppKit

struct Trigger {
    enum Action { case begin, finish }
    private(set) var down: Double?
    private(set) var lockedAt: Double?
    mutating func press(_ time: Double) -> Action? {
        guard down == nil else { return nil }
        down = time
        if let lockedAt {
            // A second fast tap confirms hands-free mode. Never toggle twice.
            guard time - lockedAt > 0.4 else { return nil }
            self.lockedAt = nil
            down = nil
            return .finish
        }
        return .begin
    }
    mutating func release(_ time: Double) -> Action? {
        guard let start = down else { return nil }
        down = nil
        guard lockedAt == nil else { return nil }
        if time - start >= 0.28 { return .finish }
        lockedAt = time
        return nil
    }
    mutating func lock(at time: Double) { down = nil; lockedAt = time }
}

@MainActor final class Hotkey {
    var shortcut = Shortcut.fn { didSet { flush(); matcher = ShortcutMatcher() } }
    var trigger = Trigger()
    var handle: (Trigger.Action) -> Void = { _ in }
    var cancel: () -> Void = {}
    var escapeDrag: () -> Bool = { false }
    var lock: () -> Void = {}
    var canCancel = false
    private var port: CFMachPort?
    var capturing = false { didSet { if capturing { flush() } } }
    private var matcher = ShortcutMatcher()

    // Only delay potential members of a multi-key shortcut. A regular tap
    // is forwarded on key-up, an unrelated key or the short chord deadline.
    private var buffered: [CGEvent] = []
    private var deadline: Task<Void, Never>?
    private var destination: pid_t?

    private func flush(proxy: CGEventTapProxy? = nil, discard: Bool = false) {
        guard !buffered.isEmpty else { return }
        deadline?.cancel()
        deadline = nil
        matcher.expire()
        defer { buffered.removeAll(); destination = nil }
        guard !discard, destination == NSWorkspace.shared.frontmostApplication?.processIdentifier else { return }
        for key in buffered {
            if let proxy { key.tapPostEvent(proxy) }
            else { key.post(tap: .cgAnnotatedSessionEventTap) }
        }
    }

    private func buffer(_ event: CGEvent) -> Bool {
        guard let copy = event.copy() else { flush(); matcher.expire(); return false }
        if buffered.isEmpty {
            destination = NSWorkspace.shared.frontmostApplication?.processIdentifier
            deadline = Task { [weak self] in
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                self?.flush()
            }
        }
        buffered.append(copy)
        return true
    }

    func install() -> Bool {
        if let port, CFMachPortIsValid(port) { CGEvent.tapEnable(tap: port, enable: true); return true }
        let mask = [CGEventType.flagsChanged, .keyDown, .keyUp].reduce(UInt64(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { proxy, type, event, context in
            let owner = Unmanaged<Hotkey>.fromOpaque(context!).takeUnretainedValue()
            // The source is installed exclusively on the main run loop.
            let consume = MainActor.assumeIsolated { owner.receive(type, event, proxy) }
            return consume ? nil : Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        port = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    private func receive(_ type: CGEventType, _ event: CGEvent, _ proxy: CGEventTapProxy) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            flush()
            matcher = ShortcutMatcher()
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            if trigger.down != nil { trigger.lock(at: ProcessInfo.processInfo.systemUptime); lock() }
            return false
        }
        guard !capturing else { return false }
        let code = event.getIntegerValueField(.keyboardEventKeycode)
        let time = Double(event.timestamp) / 1e9
        if !buffered.isEmpty && destination != NSWorkspace.shared.frontmostApplication?.processIdentifier {
            flush(discard: true)
        }
        if code == 53, type == .keyDown, canCancel {
            flush(proxy: proxy)
            if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 || escapeDrag() { return true }
            trigger = Trigger()
            DispatchQueue.main.async { self.cancel() }
            return true
        }
        let response = matcher.receive(type, code: code, flags: event.flags,
            repeating: event.getIntegerValueField(.keyboardEventAutorepeat) != 0, shortcut: shortcut)
        if response == .deferKey { return buffer(event) }
        if response == .pass {
            guard !buffered.isEmpty else { return false }
            flush(proxy: proxy)
            event.tapPostEvent(proxy)
            return true
        }
        if response == .press { flush(discard: true) }
        if response == .swallow { return true }
        let pressed = response == .press
        let wasLocked = trigger.lockedAt != nil
        if let action = pressed ? trigger.press(time) : trigger.release(time) {
            DispatchQueue.main.async { self.handle(action) }
        } else if !wasLocked && trigger.lockedAt != nil {
            DispatchQueue.main.async { self.lock() }
        }
        // Swallow modifier events only for a single bound key, preserving balanced pairs for chords.
        return type != .flagsChanged || (shortcut.modifiersOnly && shortcut.code != nil)
    }
}
