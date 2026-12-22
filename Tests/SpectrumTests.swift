import Foundation
import Testing
@testable import Pigeon

@Test func frequencyBandsFollowPitch() {
    let meter = Spectrum()
    func tone(_ hz: Double) -> [Double] {
        meter.measure((0..<512).map { Float(sin(Double($0) * .pi * hz / 8000) * 0.1) })
    }
    #expect(tone(125)[1] > tone(4000)[1] + 0.7)
    #expect(tone(4000)[10] > tone(125)[10] + 0.7)
    #expect(tone(0).allSatisfy { $0 == 0 })
}
