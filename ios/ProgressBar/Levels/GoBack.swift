import CoreHaptics
import UIKit

/// Go back, which nobody dares to do for fear of leaving: on an iPhone, by swiping from the left edge. The way
/// out is written on the screen instead.
final class GoBack: Level {
    private var from: CGPoint?
    private let page = UIView()
    override var edges: UIRectEdge { .left }

    override func build() {
        idle(add(symbol("arrow.uturn.backward", 50, paint.fill), W / 2, below)) { .init(translationX: CGFloat(cos($0 * 2 * .pi / 1.4) - 1) * 9, y: 0) }
        // What comes from the side while the finger goes back
        page.backgroundColor = paint.fill
        page.isUserInteractionEnabled = false
        page.frame = CGRect(x: 0, y: 0, width: 0, height: H)
        page.alpha = 0.35
        addSubview(page)
    }

    /// The way out is that of the phone: whoever leaves the game finds the menu again.
    override func woke(after nap: TimeInterval) { game.menu() }

    override func down(_ p: CGPoint) { from = p.x < 45 ? p : nil }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        page.frame.size.width = max(0, p.x - from.x)
    }

    override func up(_ p: CGPoint) {
        guard let from else { return }
        self.from = nil
        if p.x - from.x > 70 { filled += 20 }
        UIView.animate(withDuration: 0.18, delay: 0, options: .allowUserInteraction) { self.page.frame.size.width = 0 }
    }
}
