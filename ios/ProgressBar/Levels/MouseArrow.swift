import UIKit

/// The arrow of a computer is what clicks, not the finger: slide to move it, touch to click. Three buttons.
final class MouseArrow: Level {
    private lazy var button = Key("+", paint)
    private let arrow = Shape()
    private var tip = CGPoint.zero, from: (finger: CGPoint, tip: CGPoint)?
    private var travelled: CGFloat = 0
    private var spots: [CGPoint] = []

    override func build() {
        spots = [CGPoint(x: W * 0.27, y: below + 20), CGPoint(x: W * 0.55, y: below - 20)]
        button.isUserInteractionEnabled = false
        button.layer.borderColor = paint.ink.cgColor
        add(button, W * 0.76, below)
        arrow.shape.fillColor = paint.ink.cgColor
        arrow.shape.strokeColor = paint.ground.cgColor
        arrow.shape.lineWidth = 2.5
        arrow.draw { path in
            for (index, point) in [(0, 0), (0, 32), (8, 25), (13, 37), (20, 34), (14, 23), (25, 23)].enumerated() {
                let to = CGPoint(x: point.0, y: point.1)
                if index == 0 { path.move(to: to) } else { path.addLine(to: to) }
            }
            path.close()
        }
        tip = CGPoint(x: W * 0.2, y: below - 50)
        add(arrow, tip.x, tip.y)
        arrow.layer.zPosition = 5
    }

    private var isOver: Bool { button.frame.contains(tip) }

    override func down(_ p: CGPoint) {
        from = (p, tip)
        travelled = 0
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        travelled = max(travelled, p.distance(to: from.finger))
        guard travelled > 6 else { return }
        tip = CGPoint(x: (from.tip.x + (p.x - from.finger.x) * 1.3).clamped(4, W - 12), y: (from.tip.y + (p.y - from.finger.y) * 1.3).clamped(4, H - 12))
        arrow.center = tip
        button.layer.borderWidth = isOver ? 4 : 0
    }

    override func up(_ p: CGPoint) {
        defer { from = nil }
        guard from != nil, travelled <= 8 else { return }
        // The click is over there, at the tip
        arrow.beat(0.8, 0.2)
        Sounds.shared.play(.click)
        let ripple = Shape(stroke: paint.ink, width: 3)
        ripple.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -34, y: -34, width: 68, height: 68))) }
        add(ripple, tip.x, tip.y)
        ripple.transform = .init(scaleX: 0.2, y: 0.2)
        UIView.animate(withDuration: 0.7, animations: { ripple.transform = .init(scaleX: 1.3, y: 1.3); ripple.alpha = 0 },
                       completion: { _ in ripple.removeFromSuperview() })
        guard isOver else { return }
        tap()
        button.beat(0.9, 0.15)
        filled += 34
        if !isWon, !spots.isEmpty {
            let to = spots.removeFirst()
            UIView.animate(withDuration: 0.15) { self.button.center = to }
            button.layer.borderWidth = 0
        }
    }
}
