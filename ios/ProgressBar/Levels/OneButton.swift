import UIKit

/// Press the button.
///
/// HARDCORE: its sign changes, and nobody knows when: pressed on a minus, it is a fall.
final class OneButton: Level {
    private lazy var button = key("+", "key") { [unowned self] in self.press() }
    private(set) var isPlus = true
    private var nextTurn = Double.random(in: 0.9...1.6)
    override var fuse: Double { 20 }

    override func build() { add(button, W / 2, below) }

    private func press() {
        guard isPlus else { filled -= 20; fall(); return }
        filled += 20
        if isHard { turnOver(false) }
    }

    /// The other sign, for a while.
    private func turnOver(_ plus: Bool) {
        isPlus = plus
        button.title = plus ? "+" : "−"
        button.alpha = plus ? 1 : 0.45
        nextTurn = time + .random(in: plus ? 0.9...1.6 : 0.6...1.3)
    }

    override func tick(_ dt: Double) { if isHard && time > nextTurn { turnOver(!isPlus) } }
}
