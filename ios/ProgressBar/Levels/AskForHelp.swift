import simd
import UIKit

/// There is nothing to do here but ask for help, and the help is the solution.
final class AskForHelp: Level {
    private var asked = 0
    override var isClueHelp: Bool { false }

    override func build() {
        offerHelp()
        guard let helpSign else { return }
        // Nobody wants to touch it: it only insists after a while
        idle(helpSign) { [unowned self] t in
            guard self.time > 12 || self.asked > 0 else { return .identity }
            let size = 1 + CGFloat(max(0, sin(t * 2 * .pi / 1.1))) * 0.16
            return .init(scaleX: size, y: size)
        }
    }

    override func help() {
        guard asked < 5 else { return }
        asked += 1
        // Both clues are read here, then they stay on screen
        if asked <= 2 { super.help() }
        tap(.medium)
        if let sign = helpSign {
            let size: CGFloat = [44, 64, 88, 114, 140][asked - 1]
            sign.isHidden = false
            sign.sign.font = Fonts.heavy(size)
            sign.sign.fit()
            sign.sized(max(76, size * 1.2), max(76, size * 1.2))
            sign.setNeedsLayout()
            // Where the clues never go
            if asked == 1 {
                UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0, options: .allowUserInteraction) {
                    sign.center = CGPoint(x: self.W / 2, y: self.below)
                }
            }
            sign.hop(16, 0.4)
        }
        filled = Double(asked) * 20
    }

    /// Everywhere else, it calls: here!
    override func down(_ p: CGPoint) {
        helpSign?.hop(20, 0.5)
        // It was the button of another level: not this time
        if p.distance(to: number.center) < 60 { number.shakeSideways(8) }
    }
}
