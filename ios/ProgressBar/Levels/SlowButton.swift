import UIKit

/// Press slowly: the button goes out, and has to be left alone until it is lit again.
///
/// HARDCORE: nobody knows when, and it is lit all at once.
final class SlowButton: Level {
    private var pause: Double { hard(0.9, .random(in: 0.6...2.2)) }
    override var fuse: Double { 25 }
    private var litAt = 0.0, dimmed = 0.9
    private lazy var button = key("+", "key") { [unowned self] in self.press() }

    override func build() { add(button, W / 2, below) }

    private func press() {
        if time < litAt { fail() } else { filled += 20 }
        dimmed = pause
        litAt = time + dimmed
    }

    override func tick(_ dt: Double) {
        let left = max(0, litAt - time) / dimmed
        button.alpha = CGFloat(1 - 0.75 * hard(left, left > 0 ? 1 : 0))
    }
}
