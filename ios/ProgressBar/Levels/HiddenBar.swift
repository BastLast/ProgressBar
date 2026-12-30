import UIKit

/// The game has no bar left: it has been hiding one above the screen, which comes down with the finger.
final class HiddenBar: Level {
    private var from: CGPoint?
    private let dots = Shape()
    private var pulled: CGFloat = 0
    override var edges: UIRectEdge { .top }
    override var overflow: CGRect { bar.frame }

    override func build() {
        bar.set(100, animated: false)
        bar.center.y = -30
        dots.shape.strokeColor = paint.mid.cgColor
        dots.shape.fillColor = nil
        dots.shape.lineWidth = 2
        dots.shape.lineDashPattern = [2, 8]
        dots.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -self.barWidth / 2, y: -8, width: self.barWidth, height: 16), cornerRadius: 8)) }
        add(dots, W / 2, barY)
        // A small screen, and an arrow that comes down from its upper edge
        let screen = Shape(stroke: paint.ink, width: 4), arrow = Shape(stroke: paint.fill, width: 6)
        screen.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -80, y: -44, width: 160, height: 88), cornerRadius: 14)) }
        arrow.draw { path in
            path.move(to: CGPoint(x: 0, y: -44))
            path.addLine(to: CGPoint(x: 0, y: -4))
            path.move(to: CGPoint(x: -13, y: -17))
            path.addLine(to: CGPoint(x: 0, y: -4))
            path.addLine(to: CGPoint(x: 13, y: -17))
        }
        add(screen, W / 2, below)
        add(arrow, W / 2, below)
        idle(arrow) { .init(translationX: 0, y: CGFloat($0.truncatingRemainder(dividingBy: 1.6) / 1.6) * 30) }
    }

    override func down(_ p: CGPoint) {
        from = p.y < 56 ? p : nil
        if from == nil { dots.shakeSideways(8) }
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        pulled = p.y - from.y
        bar.center.y = min(barY, -30 + pulled * 1.2)
        if pulled * 1.2 - 30 >= barY * 0.8 { land() }
    }

    override func up(_ p: CGPoint) {
        guard from != nil else { return }
        from = nil
        if pulled > 60 { land() } else { UIView.animate(withDuration: 0.2) { self.bar.center.y = -30 } }
    }

    private func land() {
        from = nil
        dots.isHidden = true
        UIView.animate(withDuration: 0.15) { self.bar.center.y = self.barY }
        after(0.2) { [unowned self] in self.filled = 100 }
    }
}
