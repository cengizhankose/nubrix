import Defaults
import SwiftUI

extension Defaults.Keys {
    /// Multiplies how long the notch takes to open, close and switch tabs. 1 keeps the built-in timing.
    static let notchAnimationScale = Key<Double>("notchAnimationScale", default: 1)
}

enum NotchAnimation {
    static let scaleRange: ClosedRange<Double> = 0.5...2

    /// The saved scale, clamped to `scaleRange`.
    static var scale: Double { clamped(Defaults[.notchAnimationScale]) }

    static func clamped(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        return min(scaleRange.upperBound, max(scaleRange.lowerBound, value))
    }
}

extension Animation {
    /// Stretches this animation by the Animation duration setting: 2 takes twice as long, 0.5 half as long.
    func notchScaled(_ scale: Double = NotchAnimation.scale) -> Animation {
        let scale = NotchAnimation.clamped(scale)
        return scale == 1 ? self : speed(1 / scale)
    }
}
