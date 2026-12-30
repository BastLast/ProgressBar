import CoreHaptics
import UIKit

/// The bar lies: it is already full. Push its end back to the start, without letting go.
final class LyingBar: Level {
    private var left = 100.0
    private var isPushing = false

    override func build() { bar.set(100, animated: false) }

    /// Followed for the whole screen: the bar is much thinner than a finger.
    override func down(_ p: CGPoint) {
        isPushing = abs(p.x - barLeft - barWidth) < 56 && abs(p.y - barY) < 56
    }

    override func move(_ p: CGPoint) {
        guard isPushing else { return }
        left = min(left, max(0, Double((p.x - barLeft) / barWidth) * 100))
        bar.set(left)
        if left <= 2 {
            isPushing = false
            filled = 100
        }
    }

    override func up(_ p: CGPoint) {
        if isPushing && left < 100 {
            left = 100
            bar.set(100)
            shake()
        }
        isPushing = false
    }
}
