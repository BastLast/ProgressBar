import UIKit

/// Press the button.
final class OneButton: Level {
    override func build() {
        add(key("+", "key") { [unowned self] in self.filled += 20 }, W / 2, below)
    }
}
