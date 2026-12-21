import SwiftUI
import XCTest
@testable import Nubrix

final class NotchAnimationScaleTests: XCTestCase {
    func testScaleIsClampedToSliderRange() {
        XCTAssertEqual(NotchAnimation.clamped(0.1), 0.5)
        XCTAssertEqual(NotchAnimation.clamped(5), 2)
        XCTAssertEqual(NotchAnimation.clamped(1.25), 1.25)
        XCTAssertEqual(NotchAnimation.clamped(.nan), 1)
    }

    func testDefaultScaleKeepsTheAnimationUnchanged() {
        let spring = Animation.spring(response: 0.42, dampingFraction: 0.8)
        XCTAssertEqual(spring.notchScaled(1), spring)
        XCTAssertNotEqual(spring.notchScaled(2), spring)
    }

    func testDoubleScaleStretchesExtensionTransitions() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let normal = NotchExtensionTransition.opening(detached: false, start: start, scale: 1)
        let slow = NotchExtensionTransition.opening(detached: false, start: start, scale: 2)

        XCTAssertEqual(slow.duration, normal.duration * 2, accuracy: 0.0001)
        let t = normal.duration / 3
        XCTAssertEqual(
            slow.progress(at: start.addingTimeInterval(t * 2)),
            normal.progress(at: start.addingTimeInterval(t)),
            accuracy: 0.0001
        )
        XCTAssertEqual(slow.progress(at: start.addingTimeInterval(slow.duration)), 1)

        let closing = NotchExtensionTransition.closing(detached: true, from: 1, start: start, scale: 2)
        XCTAssertEqual(closing.duration, NotchExtensionMetrics.closeDuration * 2, accuracy: 0.0001)
        XCTAssertEqual(closing.progress(at: start.addingTimeInterval(NotchExtensionMetrics.closeDuration)), 0.5, accuracy: 0.0001)
    }
}
