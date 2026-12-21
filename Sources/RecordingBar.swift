import SwiftUI

struct Wave: View {
    let levels: [Double]
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        HStack(spacing: 1.5) {
            ForEach(levels.indices, id: \.self) { i in
                let value = levels[i]
                Capsule().frame(width: 2.5, height: reduce ? 10 : 2.5 + 14 * value)
                    .opacity(reduce ? 0.32 + value * 0.68 : 0.82 + value * 0.18)
                    .animation(reduce ? nil : .spring(duration: 0.16, bounce: 0), value: value)
            }
        }.frame(width: 51, height: 18).accessibilityLabel("Microphone activity")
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
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let side = state.vertical
        Capsule()
            .fill(LinearGradient(colors: [Color(white: 0.09), .black], startPoint: .top, endPoint: .bottom))
            .frame(width: state.size.width, height: state.size.height)
            .overlay { contents(side: side).fixedSize() }
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(contrast == .increased ? 0.65 : 0.23), lineWidth: 1))
            .contentShape(Capsule())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(reduce ? nil : .spring(duration: 0.2, bounce: 0), value: state.expanded)
            .animation(reduce ? nil : .easeOut(duration: 0.16), value: state.mode == .processing)
            .scaleEffect(x: reduce || !state.folded ? 1 : (side ? 0.28 : 0.55),
                         y: reduce || !state.folded ? 1 : (side ? 0.55 : 0.28))
            .opacity(state.folded ? 0.1 : 1)
            .animation(reduce ? .easeOut(duration: 0.12) : .spring(duration: 0.16, bounce: 0), value: state.folded)
            .environment(\.colorScheme, .dark)
    }

    // Keep the same cancel control through transcription. Its target follows the
    // leading end of the capsule, even when the long axis runs vertically.
    private func meter(side: Bool) -> some View {
        let processing = state.mode == .processing
        let reach: CGFloat = state.expanded ? 40 : 17
        let inset: CGFloat = processing ? 13 : 0
        return ZStack {
            if processing {
                ProcessingDots()
                    .rotationEffect(.degrees(side ? 90 : 0))
                    .offset(x: side ? 0 : inset, y: side ? inset : 0)
            } else {
                Wave(levels: state.levels)
                    .rotationEffect(.degrees(side ? 90 : 0))
                    .frame(width: side ? 28 : 52, height: side ? 52 : 28)
                    .overlay(DragHandle(state: state))
                    .help("Drag to the left, bottom or right edge")
                    .accessibilityAction(named: "Cancel", state.cancel)
                    .accessibilityAction(named: "Finish", state.finish)
            }
            circle("xmark", "Cancel", false, state.cancel)
                .offset(x: side ? 0 : -reach, y: side ? -reach : 0)
                .opacity(state.expanded || processing ? 1 : 0)
                .allowsHitTesting(state.expanded || processing)
            circle("checkmark", "Finish", true, state.finish)
                .offset(x: side ? 0 : reach, y: side ? reach : 0)
                .opacity(state.expanded ? 1 : 0).allowsHitTesting(state.expanded)
        }.frame(width: side ? 30 : 108, height: side ? 108 : 30)
    }

    private func contents(side: Bool) -> some View {
        HStack(spacing: 0) {
            switch state.mode {
            case .idle: EmptyView()
            case .listening, .processing: meter(side: side)
            case .cancelled:
                Text("Cancelled").padding(.trailing, 14)
                Button(action: state.undo) {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 10).frame(height: 25)
                        .background(.white.opacity(0.15), in: Capsule()).contentShape(Capsule())
                }.padding(.trailing, 4)
                circle("xmark", "Dismiss", false, state.dismiss)
            case .notice(let message):
                Text(message).padding(.trailing, 10)
                circle("xmark", "Dismiss", false, state.dismiss)
            }
        }
        .buttonStyle(PressStyle()).font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
    }

    private func circle(_ symbol: String, _ label: String, _ light: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(light ? Color.black : Color.white).frame(width: 20, height: 20)
                .background(light ? Color.white : Color(white: 0.23), in: Circle())
                .frame(width: 28, height: 28).contentShape(Rectangle())
        }.accessibilityLabel(label).help(label)
    }
}

private struct ProcessingDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var playing = false
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3) { index in
                Circle().frame(width: 4, height: 4)
                    .opacity(playing && !reduce ? 0.35 : 1)
                    .animation(reduce ? nil : .easeInOut(duration: 0.42).repeatForever().delay(Double(index) * 0.12), value: playing)
            }
        }.onAppear { playing = true }
            .accessibilityElement(children: .ignore).accessibilityLabel("Transcribing").help("Transcribing")
    }
}

// Track in screen coordinates so moving the window never changes the next drag delta.
private struct DragHandle: NSViewRepresentable {
    let state: Overlay
    func makeNSView(context: Context) -> Handle {
        let handle = Handle()
        handle.state = state
        return handle
    }
    func updateNSView(_ nsView: Handle, context: Context) {}

    final class Handle: NSView {
        weak var state: Overlay?
        private var down: CGPoint?
        private var moved = false
        private var offset = CGSize.zero
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
        override func mouseDown(with event: NSEvent) {
            guard let window else { return }
            let point = NSEvent.mouseLocation
            moved = false
            down = point
            offset = CGSize(width: point.x - window.frame.minX, height: point.y - window.frame.minY)
        }
        override func mouseDragged(with event: NSEvent) {
            guard let down, let state else { return }
            let point = NSEvent.mouseLocation
            if moved && !state.dragging { return }
            guard state.dragging || hypot(point.x - down.x, point.y - down.y) > 4 else { return }
            moved = true
            state.drag(to: point, offset: offset)
        }
        override func mouseUp(with event: NSEvent) {
            down = nil
            state?.endDrag(at: NSEvent.mouseLocation)
        }
    }
}
