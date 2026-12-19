import AppKit

enum Shortcut: String, CaseIterable {
    case fn = "fn", rightOption = "Right Option", rightControl = "Right Control", optionSpace = "⌥ Space", controlSpace = "⌃ Space"
    var code: Int64 {
        switch self { case .fn: 63; case .rightOption: 61; case .rightControl: 62; default: 49 }
    }
    var flag: CGEventFlags {
        switch self { case .fn: .maskSecondaryFn; case .rightControl, .controlSpace: .maskControl; default: .maskAlternate }
    }
}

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
    var shortcut = Shortcut.fn
    var trigger = Trigger()
    var handle: (Trigger.Action) -> Void = { _ in }
    var cancel: () -> Void = {}
    var canCancel = false
    private var port: CFMachPort?
    private var swallowedKey: Int64?

    func install() -> Bool {
        if let port, CFMachPortIsValid(port) { CGEvent.tapEnable(tap: port, enable: true); return true }
        let mask = [CGEventType.flagsChanged, .keyDown, .keyUp].reduce(UInt64(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            let owner = Unmanaged<Hotkey>.fromOpaque(context!).takeUnretainedValue()
            // The source is installed exclusively on the main run loop.
            let consume = MainActor.assumeIsolated { owner.receive(type, event) }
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

    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            if trigger.down != nil { trigger.lock(at: ProcessInfo.processInfo.systemUptime) }
            return false
        }
        let code = event.getIntegerValueField(.keyboardEventKeycode)
        let time = Double(event.timestamp) / 1e9
        if code == 53, type == .keyDown, canCancel {
            trigger = Trigger()
            DispatchQueue.main.async { self.cancel() }
            return true
        }
        var pressed = false
        if type == .flagsChanged {
            guard code == shortcut.code else { return false }
            pressed = event.flags.contains(shortcut.flag)
        } else if type == .keyUp {
            guard code == swallowedKey else { return false }
            swallowedKey = nil
        } else {
            guard code == 49, code == shortcut.code else { return false }
            if swallowedKey == code { return true }
            guard event.flags.intersection([.maskAlternate,.maskControl,.maskShift,.maskCommand]) == shortcut.flag,
                  event.getIntegerValueField(.keyboardEventAutorepeat) == 0 else { return false }
            swallowedKey = code
            pressed = true
        }
        if let action = pressed ? trigger.press(time) : trigger.release(time) {
            DispatchQueue.main.async { self.handle(action) }
        }
        return true
    }
}
