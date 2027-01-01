import UIKit

/// Press one button, then the other.
///
/// HARDCORE: the bar leaks, and a press is worth less.
final class TwoButtons: Level {
    private var last: Key?
    private lazy var gain = hard(13.0, 7.0)
    override var fuse: Double { 20 }

    override func build() {
        for (name, x) in [("left", barLeft + 52), ("right", barLeft + barWidth - 52)] {
            let key = Key("+", paint).named(name)
            key.onPress = { [unowned self, unowned key] in
                if key === self.last { self.fail() } else { self.filled += self.gain }
                self.last = key
            }
            add(key, x, below)
        }
    }

    override func tick(_ dt: Double) { if isHard { filled -= dt * 15 } }
}
