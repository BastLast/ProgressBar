import UIKit

/// Every mistake fills the bar: press the same button again and again, on purpose.
final class WrongOnPurpose: Level {
    private var last: Key?

    override func build() {
        filled = 50
        for (name, x) in [("left", barLeft + 52), ("right", barLeft + barWidth - 52)] {
            let key = Key("+", paint).named(name)
            key.onPress = { [unowned self, unowned key] in
                if key === self.last {
                    // The shake of a mistake, for what is none here
                    self.bar.shakeSideways()
                    self.tap(.medium)
                    self.filled += 13
                } else {
                    self.filled -= 13
                    key.title = "−"
                    self.after(0.5) { key.title = "+" }
                }
                self.last = key
            }
            add(key, x, below)
        }
    }
}
