import UIKit

/// Press one button, then the other.
final class TwoButtons: Level {
    private var last: Key?

    override func build() {
        for (name, x) in [("left", barLeft + 52), ("right", barLeft + barWidth - 52)] {
            let key = Key("+", paint).named(name)
            key.onPress = { [unowned self, unowned key] in
                if key === self.last { self.fail() } else { self.filled += 13 }
                self.last = key
            }
            add(key, x, below)
        }
    }
}
