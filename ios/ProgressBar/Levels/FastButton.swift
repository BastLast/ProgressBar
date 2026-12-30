import UIKit

/// Press fast: the bar leaks.
final class FastButton: Level {
    override func build() {
        add(key("+", "key") { [unowned self] in self.filled += 9 }, W / 2, below)
    }

    override func tick(_ dt: Double) { filled -= dt * 12.5 }
}
