import UIKit

/// Hold both buttons at once.
final class BothButtons: Level {
    private lazy var left = key("+", "left") {}
    private lazy var right = key("+", "right") {}

    override func build() {
        add(left, barLeft + 52, below)
        add(right, barLeft + barWidth - 52, below)
    }

    override func tick(_ dt: Double) { filled += dt * (left.isHighlighted && right.isHighlighted ? 66 : -130) }
}
