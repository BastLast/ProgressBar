import UIKit

/// Send the ball from one end to the other: right, then left, and so on.
final class PingPong: SwipeLevel {
    private var onTheLeft = true
    private lazy var ball = slide(self)

    override func build() { _ = ball }

    override func swiped(_ toTheRight: Bool) {
        guard toTheRight == onTheLeft else { fail(); return }
        onTheLeft.toggle()
        UIView.animate(withDuration: 0.16) { self.ball.center.x = self.onTheLeft ? 28 : 260 - 28 }
        filled += 17
    }
}
