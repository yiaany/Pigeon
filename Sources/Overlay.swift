import AppKit
import SwiftUI

@MainActor @Observable final class Overlay {
    enum Mode: Equatable { case idle, listening, processing, cancelled, notice(String) }
    var mode: Mode = .idle
    var vertical = false
    var levels = [Double](repeating: 0, count: 13)
    var finish: () -> Void = {}
    var cancel: () -> Void = {}
    var undo: () -> Void = {}
    var dismiss: () -> Void = {}
    private let panel: NSPanel
    private var expiry: Task<Void, Never>?

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isFloatingPanel = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.animationBehavior = .none
        panel.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: RecordingBar(state: self))
        host.sizingOptions = []
        panel.contentView = host
    }
    func show(_ next: Mode, seconds: Int? = nil) {
        expiry?.cancel()
        mode = next
        guard next != .idle else { panel.orderOut(nil); return }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }
        let side = vertical && next == .listening
        let width: CGFloat = switch next {
        case .listening: side ? 54 : 206
        case .processing: 170
        case .cancelled: 280
        case .notice(let message): min(frame.width - 32, max(220, (message as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 14)]).width + 90))
        case .idle: 0
        }
        let height: CGFloat = side ? 206 : 54
        let x = side ? frame.maxX - width - 18 : frame.midX - width / 2
        let y = side ? frame.midY - height / 2 : frame.minY + 18
        panel.setFrame(NSRect(x: x.rounded(), y: y.rounded(), width: width, height: height), display: true)
        panel.orderFrontRegardless()
        if let seconds {
            expiry = Task {
                try? await Task.sleep(for: .seconds(seconds))
                if !Task.isCancelled { self.dismiss() }
            }
        }
    }
}

struct Wave: View {
    var levels: [Double]
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        HStack(spacing: 4) {
            ForEach(levels.indices, id: \.self) { i in
                let value = levels[i]
                Capsule().frame(width: 4, height: reduce ? 13 : 4 + 24 * value)
                    .opacity(reduce ? 0.35 + value * 0.65 : 1)
                    .animation(reduce ? nil : .spring(duration: 0.16, bounce: 0), value: value)
            }
        }.frame(width: 104, height: 30).accessibilityLabel("Microphone activity")
    }
}

struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduce
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.76 : 1)
            .scaleEffect(configuration.isPressed && !reduce ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct RecordingBar: View {
    let state: Overlay
    var body: some View {
        let side = state.vertical && state.mode == .listening
        let layout = side ? AnyLayout(VStackLayout(spacing: 11)) : AnyLayout(HStackLayout(spacing: 11))
        layout {
            switch state.mode {
            case .idle: EmptyView()
            case .listening:
                circle("xmark", "Cancel", false, state.cancel)
                Button { state.vertical.toggle(); state.show(.listening) } label: {
                    Wave(levels: state.levels).rotationEffect(.degrees(side ? 90 : 0))
                        .frame(width: side ? 30 : 104, height: side ? 104 : 30)
                        .contentShape(Rectangle())
                }.accessibilityLabel(side ? "Move recording bar to bottom" : "Move recording bar to right edge")
                    .help(side ? "Move to bottom" : "Move to right edge")
                circle("checkmark", "Finish", true, state.finish)
            case .processing:
                ProgressView().controlSize(.small)
                Text("Transcribing")
                circle("xmark", "Cancel", false, state.cancel)
            case .cancelled:
                Text("Transcript cancelled")
                Button(action: state.undo) {
                    Text("Undo").padding(.horizontal, 12).frame(height: 32)
                        .background(.white.opacity(0.14), in: Capsule()).contentShape(Capsule())
                }
                circle("xmark", "Dismiss", false, state.dismiss)
            case .notice(let message):
                Text(message).lineLimit(2)
                circle("xmark", "Dismiss", false, state.dismiss)
            }
        }
        .buttonStyle(PressStyle()).font(.system(size: 14, weight: .medium)).foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black, in: Capsule()).overlay(Capsule().strokeBorder(.white.opacity(0.19)))
        .environment(\.colorScheme, .dark)
    }

    private func circle(_ symbol: String, _ label: String, _ light: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold))
                .foregroundStyle(light ? Color.black : Color.white).frame(width: 34, height: 34)
                .background(light ? Color.white : Color(white: 0.29), in: Circle())
        }.accessibilityLabel(label).help(label)
    }
}
