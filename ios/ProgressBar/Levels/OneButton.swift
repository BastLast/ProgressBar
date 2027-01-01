import UIKit

/// Press the button.
///
/// HARDCORE: its sign changes, and nobody knows when: pressed on a minus, it is a fall.
final class OneButton: Level {
    private lazy var button = key("+", "key") { [unowned self] in self.press() }
    private(set) var isPlus = true
    private var nextTurn = Double.random(in: 1.9...2.6), turnedAt = 0.0
    /// A finger already on its way when the sign turns is no mistake.
    private static let onItsWay = 0.15
    override var fuse: Double { 20 }

    override func build() { add(button, W / 2, below) }

    private func press() {
        guard isPlus else {
            if time - turnedAt > OneButton.onItsWay { filled -= 20; fall() }
            return
        }
        filled += 20
        if isHard { turnOver(false) }
    }

    /// The other sign, for a while.
    private func turnOver(_ plus: Bool) {
        isPlus = plus
        button.title = plus ? "+" : "−"
        button.alpha = plus ? 1 : 0.45
        turnedAt = time
        nextTurn = time + .random(in: plus ? 1.1...1.9 : 0.6...1.3)
    }

    override func tick(_ dt: Double) { if isHard && time > nextTurn { turnOver(!isPlus) } }
}
