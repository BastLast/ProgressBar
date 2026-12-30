import UIKit

/// Press slowly: the button goes out, and has to be left alone until it is lit again.
final class SlowButton: Level {
    private static let patience = 0.9
    private var litAt = 0.0
    private lazy var button = key("+", "key") { [unowned self] in self.press() }

    override func build() { add(button, W / 2, below) }

    private func press() {
        if time < litAt { fail() } else { filled += 20 }
        litAt = time + SlowButton.patience
    }

    override func tick(_ dt: Double) { button.alpha = CGFloat(1 - 0.75 * max(0, litAt - time) / SlowButton.patience) }
}
