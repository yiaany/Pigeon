import SwiftUI

struct ShortcutButton: View {
    let engine: Dictation
    @State private var recorder = ShortcutRecorder()
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var editing: Bool { recorder.editing }

    var body: some View {
        HStack(spacing: 8) {
            if !editing && engine.shortcut != .fn {
                IconButton(icon: "arrow.counterclockwise", title: "Reset to fn") { engine.shortcut = .fn }
            }
            Button {
                if editing {
                    recorder.stop()
                } else {
                    recorder.start(hotkey: engine.hotkey) { [engine] in engine.shortcut = $0 }
                }
            } label: {
                HStack(spacing: 10) {
                    Text(editing ? recorder.prompt : engine.shortcut.label)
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
                .help(editing ? "Press Esc to cancel" : "Record a new dictation shortcut")
                .accessibilityLabel(editing ? "Cancel shortcut recording" : "Change dictation shortcut")
                .accessibilityValue(editing ? recorder.prompt : engine.shortcut.label)
        }
        .animation(reduce ? nil : .easeOut(duration: 0.16), value: editing)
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
