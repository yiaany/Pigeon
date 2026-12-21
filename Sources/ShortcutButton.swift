import SwiftUI

struct ShortcutButton: View {
    let engine: Dictation
    var isPaste = false
    @State private var conflict = false
    @State private var proposed: Shortcut?
    private var current: Shortcut? { isPaste ? engine.pasteShortcut : engine.shortcut }
    private var name: String { isPaste ? "paste last dictation" : "dictation" }

    private func assign(_ shortcut: Shortcut, confirmed: Bool = false) {
        let other = isPaste ? engine.shortcut : engine.pasteShortcut
        if let other, shortcut.conflicts(with: other) { conflict = true; return }
        if shortcut.takesOverTyping && !confirmed { proposed = shortcut; return }
        if isPaste { engine.pasteShortcut = shortcut } else { engine.shortcut = shortcut }
    }

    @State private var recorder = ShortcutRecorder()
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var editing: Bool { recorder.editing }

    var body: some View {
        HStack(spacing: 8) {
            if !editing && isPaste && current != nil {
                IconButton(icon: "xmark", title: "Disable paste shortcut") { engine.pasteShortcut = nil }
            }
            if !editing && current != (isPaste ? .paste : .fn) {
                IconButton(icon: "arrow.counterclockwise", title: isPaste ? "Reset to ⌃⌥ V" : "Reset to fn") { assign(isPaste ? .paste : .fn) }
            }
            Button {
                if editing {
                    recorder.stop()
                } else {
                    recorder.start(hotkey: engine.hotkey) { assign($0) }
                }
            } label: {
                HStack(spacing: 10) {
                    Text(editing ? recorder.prompt : (current?.label ?? "Set shortcut"))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .lineLimit(1).contentTransition(.opacity)
                    Image(systemName: editing ? "xmark" : "pencil")
                        .font(.system(size: 12, weight: .medium)).opacity(0.75)
                        .contentTransition(reduce ? .opacity : .symbolEffect(.replace))
                }
                .padding(.horizontal, 12).frame(minWidth: 78, minHeight: 32)
                .foregroundStyle(editing ? Color.paper : Color.ink)
                .background(editing ? Color.ink : Color.paper, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.ink.opacity(0.17)))
            }.buttonStyle(PressStyle())
                .help(editing ? "Press Esc to cancel" : "Record a new \(name) shortcut")
                .accessibilityLabel(editing ? "Cancel shortcut recording" : "Change \(name) shortcut")
                .accessibilityValue(editing ? recorder.prompt : (current?.label ?? "Set shortcut"))
        }
        .animation(reduce ? nil : .easeOut(duration: 0.16), value: editing)
        .alert("Shortcuts overlap", isPresented: $conflict) {
            Button("OK", role: .cancel) {}
        } message: { Text("Choose a different combination or change the other shortcut first.") }
        .alert("Use this key everywhere?", isPresented: Binding(get: { proposed != nil }, set: { if !$0 { proposed = nil } }), presenting: proposed) { key in
            Button("Use key", role: .destructive) { assign(key, confirmed: true) }
            Button("Cancel", role: .cancel) {}
        } message: { key in
            Text("While Pigeon is running, pressing \(key.label) will trigger \(name) instead of typing in other apps.")
        }
        .onDisappear { recorder.stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in recorder.stop() }
        .onChange(of: engine.recording) { _, recording in if recording { recorder.stop() } }
    }
}

@MainActor @Observable final class ShortcutRecorder {
    private var capture = ShortcutCapture()
    private var monitor: Any?
    private weak var hotkey: Hotkey?
    var editing: Bool { monitor != nil }
    var prompt: String { capture.prompt }

    func start(hotkey: Hotkey, save: @escaping (Shortcut) -> Void) {
        guard !editing else { return }
        self.hotkey = hotkey
        capture = ShortcutCapture()
        let events: NSEvent.EventTypeMask = [.keyDown, .keyUp, .flagsChanged, .leftMouseUp, .rightMouseUp]
        monitor = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            let pass = MainActor.assumeIsolated {
                guard let self else { return true }
                if event.type == .leftMouseUp || event.type == .rightMouseUp {
                    // Let the button's own click handler run before cancelling.
                    DispatchQueue.main.async { self.stop() }
                    return true
                }
                if event.type == .keyDown && event.isARepeat { return false }
                let type: CGEventType = switch event.type {
                case .keyDown: .keyDown
                case .keyUp: .keyUp
                default: .flagsChanged
                }
                let key = event.type == .keyDown ? event.characters(byApplyingModifiers: []) ?? "" : ""
                let flags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
                switch self.capture.receive(type, code: Int64(event.keyCode), flags: flags, character: key) {
                case .waiting: break
                case .cancel: self.stop()
                case .save(let binding):
                    save(binding)
                    self.stop()
                }
                return false
            }
            return pass ? event : nil
        }
        hotkey.capturing = editing
    }

    func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        hotkey?.capturing = false
        hotkey = nil
    }
}
