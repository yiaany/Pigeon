import AppKit
import SwiftUI

enum BarEdge: String, CaseIterable {
    case left = "Left", bottom = "Bottom", right = "Right"

    static func nearest(to point: CGPoint, in screen: CGRect) -> Self {
        let left = point.x - screen.minX, right = screen.maxX - point.x
        if point.y - screen.minY <= min(left, right) { return .bottom }
        return left < right ? .left : .right
    }

    func frame(for size: CGSize, in screen: CGRect) -> CGRect {
        let inset: CGFloat = 12
        var x = screen.midX - size.width / 2, y = screen.midY - size.height / 2
        switch self {
        case .bottom: y = screen.minY + inset
        case .left: x = screen.minX + inset
        case .right: x = screen.maxX - inset - size.width
        }
        return CGRect(origin: CGPoint(x: x.rounded(), y: y.rounded()), size: size)
    }
}

@MainActor @Observable final class Overlay {
    enum Mode: Equatable { case idle, listening, processing, cancelled, notice(String) }
    var mode: Mode = .idle
    var edge: BarEdge {
        didSet {
            guard edge != oldValue else { return }
            defaults.set(edge.rawValue, forKey: "recordingEdge")
            if mode != .idle && !dragging { layout() }
        }
    }
    var handsFree = false
    private var hovering = false
    var levels = [Double](repeating: 0, count: 13)
    var finish: () -> Void = {}
    var cancel: () -> Void = {}
    var undo: () -> Void = {}
    var dismiss: () -> Void = {}
    private let defaults: UserDefaults
    private let panel = MeterPanel()
    private var screen: NSScreen?
    private var expiry: Task<Void, Never>?
    private var resize: Task<Void, Never>?
    private var transition: Task<Void, Never>?
    private(set) var folded = false
    private(set) var dragging = false
    @ObservationIgnored private lazy var guide: MeterPanel = {
        let guide = MeterPanel()
        guide.ignoresMouseEvents = true
        let host = NSHostingView(rootView: EdgeGuide())
        host.sizingOptions = []
        guide.contentView = host
        return guide
    }()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        edge = defaults.string(forKey: "recordingEdge").flatMap(BarEdge.init) ?? .bottom
        let host = MeterHost(rootView: RecordingBar(state: self))
        host.addTrackingArea(NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited],
                                            owner: host, userInfo: nil))
        host.sizingOptions = []
        panel.contentView = host
    }

    var expanded: Bool { mode == .listening && (hovering || handsFree) }
    var vertical: Bool { edge != .bottom && (mode == .listening || mode == .processing) }

    var size: CGSize {
        let length: CGFloat = expanded ? 108 : 64
        let thickness: CGFloat = expanded ? 30 : 28
        switch mode {
        case .listening, .processing:
            return vertical ? CGSize(width: thickness, height: length) : CGSize(width: length, height: thickness)
        case .cancelled: return CGSize(width: 196, height: 36)
        case .notice(let message):
            let font = NSFont.systemFont(ofSize: 13, weight: .medium)
            let width = (message as NSString).size(withAttributes: [.font: font]).width
            return CGSize(width: ceil(width) + 54, height: 36)
        case .idle: return .zero
        }
    }

    private func display(at point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main
    }

    private func layout(snap: Bool = false) {
        if !NSScreen.screens.contains(where: { $0 == screen }) { screen = display(at: NSEvent.mouseLocation) }
        guard let screen, mode != .idle else { return }
        panel.place(edge.frame(for: size, in: screen.visibleFrame), snap: snap)
    }

    func show(_ next: Mode, seconds: Int? = nil) {
        expiry?.cancel()
        resize?.cancel()
        transition?.cancel()
        if dragging { guide.orderOut(nil); dragging = false }
        if next == .idle, mode == .processing, panel.isVisible {
            folded = true
            panel.ignoresMouseEvents = true
            transition = Task { [weak self] in
                do { try await Task.sleep(for: .milliseconds(150)) } catch { return }
                self?.mode = .idle
                self?.panel.hide()
            }
            return
        }
        let contract = expanded && next == .processing
        panel.ignoresMouseEvents = false
        folded = next == .listening && !panel.isVisible
        if mode == .idle || next == .listening { screen = display(at: NSEvent.mouseLocation) }
        mode = next
        hovering = false
        if next != .listening { handsFree = false }
        guard next != .idle else {
            panel.hide()
            return
        }
        if contract { shrinkAfterTransition() } else { layout() }
        panel.orderFrontRegardless()
        if folded {
            panel.contentView?.layoutSubtreeIfNeeded()
            transition = Task { [weak self] in
                guard !Task.isCancelled else { return }
                self?.folded = false
            }
        }
        if let seconds {
            expiry = Task { [weak self] in
                try? await Task.sleep(for: .seconds(seconds))
                if !Task.isCancelled { self?.dismiss() }
            }
        }
    }

    func lock() {
        guard mode == .listening else { return }
        handsFree = true
        if !dragging { layout() }
    }

    func hover(_ inside: Bool) {
        guard mode == .listening, !handsFree, !dragging, !panel.moving, hovering != inside else { return }
        hovering = inside
        resize?.cancel()
        if expanded { layout(); return }
        shrinkAfterTransition()
    }

    private func shrinkAfterTransition() {
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { layout(); return }
        // Keep enough space for the closing spring, then release the transparent hit area.
        resize = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            if !Task.isCancelled { self?.layout() }
        }
    }

    func drag(to point: CGPoint, offset: CGSize) {
        guard mode == .listening, let target = display(at: point) else { return }
        resize?.cancel()
        dragging = true
        panel.stopMoving()
        panel.setFrameOrigin(CGPoint(x: point.x - offset.width, y: point.y - offset.height))
        let frame = target.visibleFrame
        let proposed = BarEdge.nearest(to: point, in: frame)
        let hint = proposed == .bottom ? CGSize(width: 108, height: 30) : CGSize(width: 30, height: 108)
        guide.setFrame(proposed.frame(for: hint, in: frame), display: true)
        if !guide.isVisible { guide.order(.below, relativeTo: panel.windowNumber) }
    }

    @discardableResult func endDrag(at point: CGPoint? = nil) -> Bool {
        guard dragging else { return false }
        guide.orderOut(nil)
        if let point, let target = display(at: point) {
            screen = target
            edge = .nearest(to: point, in: target.visibleFrame)
        }
        dragging = false
        hovering = false
        layout(snap: true)
        return true
    }
}

// Hover and the first click must work while the text editor remains the active app.
private final class MeterHost: NSHostingView<RecordingBar> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { rootView.state.hover(true) }
    override func mouseExited(with event: NSEvent) { rootView.state.hover(false) }
}

private struct EdgeGuide: View {
    var body: some View {
        Capsule().fill(.black.opacity(0.35))
            .overlay(Capsule().strokeBorder(.white.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
    }
}

private final class MeterPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    private var link: CADisplayLink?
    var moving: Bool { link != nil }
    private var from = CGPoint.zero, to = CGPoint.zero
    private var start: CFTimeInterval = 0

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isFloatingPanel = true
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        animationBehavior = .none
        isReleasedWhenClosed = false
    }

    func stopMoving() {
        link?.invalidate()
        link = nil
    }

    func hide() {
        stopMoving()
        orderOut(nil)
    }

    func place(_ target: CGRect, snap: Bool) {
        stopMoving()
        guard snap, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            setFrame(target, display: true)
            return
        }
        from = CGPoint(x: frame.midX - target.width / 2, y: frame.midY - target.height / 2)
        to = target.origin
        setFrame(CGRect(origin: from, size: target.size), display: true)
        start = CACurrentMediaTime()
        link = displayLink(target: self, selector: #selector(step))
        link?.add(to: .main, forMode: .common)
    }

    @objc private func step() {
        let progress = min(1, (CACurrentMediaTime() - start) / 0.25)
        let t = 1 - pow(1 - progress, 3)
        setFrameOrigin(CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t))
        if progress >= 1 { stopMoving() }
    }
}
