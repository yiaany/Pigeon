import AppKit
import Testing
@testable import Pigeon

@Test func positionsUseTheVisibleAreaOfEachDisplay() {
    let screens = [CGRect(x: -1600, y: 72, width: 1520, height: 855), CGRect(x: 42, y: -1070, width: 1800, height: 990)]
    for screen in screens {
        for edge in BarEdge.allCases {
            let size = edge == .bottom ? CGSize(width: 108, height: 30) : CGSize(width: 30, height: 108)
            let frame = edge.frame(for: size, in: screen)
            #expect(screen.contains(frame))
            #expect(BarEdge.nearest(to: CGPoint(x: frame.midX, y: frame.midY), in: screen) == edge)
            switch edge {
            case .bottom: #expect(frame.minY == screen.minY + 12)
            case .left: #expect(frame.minX == screen.minX + 12)
            case .right: #expect(frame.maxX == screen.maxX - 12)
            }
        }
    }
}

@MainActor @Test func overlayKeepsEdgeThroughProcessingAndRestart() throws {
    let domain = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let bar = Overlay(defaults: defaults)
    #expect(bar.edge == .bottom)
    bar.mode = .listening
    #expect(bar.size == CGSize(width: 64, height: 28))
    bar.hover(true)
    #expect(bar.size == CGSize(width: 108, height: 30))
    bar.lock()
    bar.hover(false)
    #expect(bar.expanded)
    bar.edge = .right
    #expect(bar.size == CGSize(width: 30, height: 108))
    bar.mode = .processing
    #expect(bar.size == CGSize(width: 28, height: 64))
    #expect(Overlay(defaults: defaults).edge == .right)
}

@MainActor @Test func soundsAreBundled() throws {
    for name in ["Listen", "Stop"] {
        let sound = try #require(NSSound(named: NSSound.Name(name)))
        #expect((0.1...0.15).contains(sound.duration))
    }
}

@MainActor @Test func draggingCancelsOrCommitsWithoutActivatingThePanel() async throws {
    let domain = UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let bar = Overlay(defaults: defaults)
    let frame = try #require(NSScreen.main).visibleFrame
    let key = NSApp.keyWindow
    let point = CGPoint(x: frame.minX + 24, y: frame.midY)
    bar.show(.listening)
    defer { bar.show(.idle) }
    bar.lock()
    bar.drag(to: point, offset: CGSize(width: 54, height: 15))
    #expect(bar.endDrag())
    #expect(bar.mode == .listening)
    #expect(bar.edge == .bottom)
    #expect(!bar.endDrag(at: point))
    bar.drag(to: point, offset: CGSize(width: 54, height: 15))
    #expect(bar.endDrag(at: point))
    #expect(bar.edge == .left)
    try await Task.sleep(for: .milliseconds(330))
    let target = BarEdge.left.frame(for: bar.size, in: frame)
    let panel = try #require(NSApp.windows.first { $0.isVisible && $0.frame == target })
    #expect(!panel.canBecomeKey)
    #expect(NSApp.keyWindow === key)
    bar.show(.processing)
    bar.show(.idle)
    bar.show(.listening)
    try await Task.sleep(for: .milliseconds(200))
    #expect(bar.mode == .listening && panel.isVisible && !bar.folded)
    #expect(!panel.ignoresMouseEvents)
}
