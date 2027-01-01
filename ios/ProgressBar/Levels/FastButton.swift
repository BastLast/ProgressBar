import UIKit

/// Press fast: the bar leaks.
///
/// HARDCORE: twice as fast, and a press is worth less.
final class FastButton: Level {
    private lazy var gain = hard(9.0, 7.0)
    private lazy var leak = hard(12.5, 25.0)
    override var fuse: Double { 20 }

    override func build() {
        add(key("+", "key") { [unowned self] in self.filled += self.gain }, W / 2, below)
    }

    override func tick(_ dt: Double) { filled -= dt * leak }
}
