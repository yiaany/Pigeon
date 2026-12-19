import Testing
@testable import Wispr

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
