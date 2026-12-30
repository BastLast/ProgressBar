import UIKit

/// There is no button: the number of the level is the button. It beats now and then to draw the eye.
final class NumberButton: Level {
    private var nextBeat = 3.0

    override func down(_ p: CGPoint) {
        guard number.frame.insetBy(dx: -20, dy: -6).contains(p) else { return }
        filled += 20
        number.beat()
    }

    override func tick(_ dt: Double) {
        if time > nextBeat { nextBeat = time + 3; number.beat() }
    }
}
