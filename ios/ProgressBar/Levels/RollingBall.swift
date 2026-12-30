import UIKit

/// Swipe to the right: the ball rolls, and comes back for the next one.
final class RollingBall: SwipeLevel {
    private lazy var ball = slide(self)

    override func build() { _ = ball }

    override func swiped(_ toTheRight: Bool) {
        guard toTheRight else { fail(); return }
        filled += 20
        UIView.animate(withDuration: 0.16, delay: 0, options: .allowUserInteraction, animations: {
            self.ball.center.x = 260 - 28
        }, completion: { _ in
            UIView.animate(withDuration: 0.16, delay: 0, options: .allowUserInteraction) { self.ball.center.x = 28 }
        })
    }
}
