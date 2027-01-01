import CoreHaptics
import UIKit

/// The bar lies: it is already full. Push its end back to the start, without letting go.
///
/// HARDCORE: it pushes back as soon as the finger slows down, and once empty it lies again, from its other end. Whoever
/// lets go, or lets it slip, falls.
final class LyingBar: Level {
    private var left = 100.0
    private var isPushing = false
    /// In the hard version: whether it is pushed from its other end, since when the finger has not moved, and how much
    /// of it came back meanwhile.
    private(set) var isBackwards = false
    private var still = 0.0, slipped = 0.0
    /// In hundredths of the bar: how much of it comes back in a second, and how much is too much; and the rest it bears.
    private static let pushesBack = 30.0, slips = 15.0, patient = 0.09
    override var fuse: Double { 20 }

    override func build() { bar.set(100, animated: false) }

    /// Followed for the whole screen: the bar is much thinner than a finger.
    override func down(_ p: CGPoint) {
        isPushing = abs(p.x - barLeft - (isBackwards ? 0 : barWidth)) < 56 && abs(p.y - barY) < 56
    }

    override func move(_ p: CGPoint) {
        guard isPushing else { return }
        let share = Double((p.x - barLeft) / barWidth) * 100, before = left
        left = min(left, max(0, isBackwards ? 100 - share : share))
        if left < before { (still, slipped) = (0, 0); bar.transform = .init(scaleX: isBackwards ? -1 : 1, y: 1) }
        if slipped == 0 { bar.set(left) }
        if left <= 2 {
            isPushing = false
            if isHard && !isBackwards { lieAgain(); return }
            filled = 100
        }
    }

    private func lieAgain() {
        isBackwards = true
        left = 100
        bar.transform = .init(scaleX: -1, y: 1)
        bar.set(100)
        tap(.medium)
        Sounds.shared.play(.drop)
    }

    /// It gives way to a finger that goes on, no more.
    override func tick(_ dt: Double) {
        guard isHard, isPushing else { return }
        still += dt
        guard still > LyingBar.patient else { return }
        slipped += LyingBar.pushesBack * dt
        bar.set(min(100, left + slipped))
        bar.transform = .init(scaleX: isBackwards ? -1 : 1, y: 1 + CGFloat(sin(slipped * 9)) * 0.3)
        if slipped > LyingBar.slips { isPushing = false; fall() }
    }

    override func up(_ p: CGPoint) {
        if isHard {
            if isPushing && left < 100 { fall() }
            isPushing = false
            return
        }
        if isPushing && left < 100 {
            left = 100
            bar.set(100)
            shake()
        }
        isPushing = false
    }
}
