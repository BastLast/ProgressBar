import UIKit

/// Catch the button, which runs away at each press while the bar leaks.
final class RunawayButton: Level {
    private lazy var button = key("+", "key") { [unowned self] in self.press() }

    override func build() { add(button, W / 2, below) }

    override func tick(_ dt: Double) { filled -= dt * 6.7 }

    private func press() {
        filled += 12
        let to = CGPoint(x: .random(in: barLeft + 52...barLeft + barWidth - 52), y: .random(in: barY + 52...H - 50))
        UIView.animate(withDuration: 0.12, delay: 0, options: .allowUserInteraction) { self.button.center = to }
    }
}
