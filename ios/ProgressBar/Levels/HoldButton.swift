import UIKit

/// Hold the button down: letting it go empties the bar.
final class HoldButton: Level {
    private lazy var button = key("+", "key") {}

    override func build() { add(button, W / 2, below) }

    override func tick(_ dt: Double) {
        if button.isHighlighted { filled += dt * 33 } else if filled > 0 { fail() }
    }
}
