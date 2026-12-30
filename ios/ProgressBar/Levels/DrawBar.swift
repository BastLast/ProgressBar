import UIKit

/// There is no bar: draw it, from one dot to the other.
final class DrawBar: Level {
    private var dots: [UIView] = []
    private let trace = Shape()
    private var points: [CGPoint] = [], goal: Int?, settling: Double?

    override func build() {
        bar.isHidden = true
        trace.shape.strokeColor = paint.fill.cgColor
        trace.shape.fillColor = nil
        trace.shape.lineWidth = 16
        add(trace, 0, 0)
        for index in 0..<2 {
            let dot = UIView().sized(26, 26).named("dot\(index)")
            dot.layer.cornerRadius = 13
            dot.isUserInteractionEnabled = false
            if index == 0 {
                dot.backgroundColor = paint.fill
            } else {
                dot.layer.borderColor = paint.mid.cgColor
                dot.layer.borderWidth = 5
            }
            dots.append(add(dot, index == 0 ? barLeft + 8 : barLeft + barWidth - 8, barY))
        }
        idle(dots[0]) { t in
            let size = 1 + CGFloat(1 - cos(t * 4.5)) * 0.22
            return .init(scaleX: size, y: size)
        }
    }

    override func down(_ p: CGPoint) {
        guard settling == nil else { return }
        guard let start = dots.firstIndex(where: { $0.center.distance(to: p) < 50 }) else {
            // Not from there
            dots.forEach { $0.hop(12, 0.3) }
            return
        }
        goal = 1 - start
        points = [dots[start].center]
        dots[start].beat(1.7, 0.3)
        tap()
    }

    override func move(_ p: CGPoint) {
        guard let goal, let first = points.first, let last = points.last else { return }
        let end = dots[goal].center
        if last.distance(to: p) > 3 { points.append(p) }
        if p.distance(to: end) < 48 {
            points.append(end)
            self.goal = nil
            settling = 0
            tap()
            after(0.45) { [unowned self] in
                self.bar.isHidden = false
                self.trace.isHidden = true
                self.dots.forEach { $0.isHidden = true }
                self.filled = 100
            }
        } else {
            filled = max(filled, min(95, Double(abs(p.x - first.x) / abs(end.x - first.x)) * 100))
        }
        draw(0)
    }

    override func up(_ p: CGPoint) {
        guard goal != nil else { return }
        goal = nil
        // Wiped off like chalk
        let chalk = Shape(stroke: paint.fill, width: 16)
        chalk.shape.path = trace.shape.path
        insertSubview(chalk, aboveSubview: trace)
        if points.count > 6 { shake(chalk) }
        UIView.animate(withDuration: 0.35, animations: { chalk.alpha = 0 }, completion: { _ in chalk.removeFromSuperview() })
        points = []
        draw(0)
        filled = 0
    }

    /// The line drawn by hand straightens into a bar.
    override func tick(_ dt: Double) {
        guard let settling else { return }
        self.settling = settling + dt
        draw(CGFloat(min(1, (settling + dt) / 0.25)))
    }

    private func draw(_ share: CGFloat) {
        let ease = share * share * (3 - 2 * share), ends = dots[0].center.x...dots[1].center.x
        trace.draw { path in
            for (index, p) in self.points.enumerated() {
                let q = CGPoint(x: p.x + (p.x.clamped(ends.lowerBound, ends.upperBound) - p.x) * ease, y: p.y + (self.barY - p.y) * ease)
                index == 0 ? path.move(to: q) : path.addLine(to: q)
            }
        }
    }
}
