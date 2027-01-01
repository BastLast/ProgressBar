import UIKit

/// The bar is a knotted lace: pulling on a loop tightens it, pulling on an end undoes it.
///
/// HARDCORE: a double knot. An end undoes the first one and is used up; only the other end undoes the second. Anything
/// else is a fall.
final class ShoeLace: Level {
    private enum Part { case leftEnd, rightEnd, leftLoop, rightLoop }

    override var fuse: Double { 20 }
    /// The end that undid the first knot of two, in the HARDCORE mode, and how undone that one is.
    private var used: Part?, second: CGFloat = 1
    private let other = Shape()
    private let bow = UIView(), knot = Shape(), folds = Shape(), strain = Shape()
    /// The ends then the loops, from the left: each is edged with the ground, to tell what passes over from what passes under.
    private var laces: [(edge: Shape, inside: Shape)] = [], tips: [Shape] = []
    private var tight: CGFloat = 0, drawnTight: CGFloat = 0, squeeze: CGFloat = 0, free: CGFloat = 0, isOpen = false
    private var held: Part?, from = CGPoint.zero, pull = CGPoint.zero
    private var middle: CGFloat { barY + 92 }
    private var low: CGFloat { barY + 152 }
    /// How far the ends are from the knot, on each side.
    private let far: CGFloat = 205
    override var overflow: CGRect { bar.frame }

    override func build() {
        bar.isHidden = true
        bow.isUserInteractionEnabled = false
        add(bow, 0, 0)
        for index in 0..<4 {
            let edge = Shape(stroke: paint.ground, width: 23), inside = Shape(stroke: paint.fill, width: 16)
            for lace in [edge, inside] { lace.shape.fillColor = nil; bow.addSubview(lace) }
            laces.append((edge, inside))
            guard index < 2 else { continue }
            // The hard tip of a lace
            let tip = Shape(fill: paint.onFill)
            tip.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -5, y: -5, width: 10, height: 10))) }
            tips.append(tip)
            bow.addSubview(tip)
        }
        for one in [knot, other] {
            one.shape.fillColor = paint.fill.cgColor
            one.shape.strokeColor = paint.ground.cgColor
            one.shape.lineWidth = 4
        }
        other.isHidden = !isHard
        folds.shape.strokeColor = paint.onFill.cgColor
        folds.shape.lineWidth = 2.5
        strain.shape.strokeColor = paint.ink.cgColor
        strain.shape.lineWidth = 4
        for part in [other, knot, folds, strain] { bow.addSubview(part) }
        lay()
    }

    override func down(_ p: CGPoint) {
        let isLeft = p.x < W / 2
        from = p
        if p.distance(to: CGPoint(x: W / 2 + (isLeft ? -far : far), y: low)) < 84 {
            held = isLeft ? .leftEnd : .rightEnd
        } else {
            held = p.y > barY - 40 && p.distance(to: CGPoint(x: W / 2, y: middle)) < 225 ? (isLeft ? .leftLoop : .rightLoop) : nil
        }
    }

    override func move(_ p: CGPoint) {
        guard let held, !isOpen else { return }
        let isEnd = held == .leftEnd || held == .rightEnd, length = p.distance(to: from)
        pull = p - from
        if isEnd && length > 60 {
            if isHard && used == nil {
                used = held
                self.held = nil
                squeeze = 1
                laces[used == .leftEnd ? 0 : 1].inside.shape.strokeColor = paint.ink.over(paint.ground, 0.45).cgColor
                tap(.medium)
                return
            }
            if used == held { self.held = nil; fall(); return }
            isOpen = true
            tap(.medium)
        }
        if !isEnd && length > 40 {
            tight = min(1, tight + 0.34)
            squeeze = 1
            self.held = nil
            if isHard { fall() } else { shake(bow) }
        }
    }

    override func up(_ p: CGPoint) { held = nil }

    override func tick(_ dt: Double) {
        drawnTight += (tight - drawnTight) * CGFloat(1 - exp(-dt * 14))
        if used != nil { second = second.towards(0, 9, CGFloat(dt)) }
        squeeze = max(0, squeeze - CGFloat(dt) * 2.5)
        if isOpen { free = min(1, free + CGFloat(dt) * 2.4) }
        // What was pulled springs back
        if held == nil || isOpen { let left = CGFloat(exp(-dt * 16)); pull = CGPoint(x: pull.x * left, y: pull.y * left) }
        lay()
        if free == 1 { bar.isHidden = false; bar.set(100, animated: false); bow.isHidden = true; filled = 100 }
    }

    /// How far this part is drawn after the finger.
    private func pulled(_ part: Part, _ share: CGFloat) -> CGPoint { held == part ? CGPoint(x: pull.x * share, y: pull.y * share) : .zero }

    private func lay() {
        let tied = 1 - free * free * (3 - 2 * free), straight = 1 - tied, reach = barWidth / 2
        let c = W / 2 + sin(squeeze * 25) * squeeze * 4 * tied, y = barY + (middle - barY) * tied
        let long = (1 - drawnTight * 0.42) * tied, high = (1 - drawnTight * 0.3) * tied, breath = CGFloat(sin(time * 1.6)) * 2
        for (index, side) in [-1, 1].enumerated() as EnumeratedSequence<[CGFloat]> {
            func p(_ x: CGFloat, _ below: CGFloat, _ by: CGPoint = .zero) -> CGPoint { CGPoint(x: c + side * x + by.x, y: y + below + by.y) }
            let drawn = pulled(index == 0 ? .leftEnd : .rightEnd, 0.8)
            let wag = CGFloat(sin(time * 3 + Double(side))) * 5 * tied
            let end = CGPoint(x: W / 2 + side * (far * tied + (reach - 8) * straight) + drawn.x, y: barY + (low - barY) * tied + wag + drawn.y)
            draw(index, tied) { path in
                path.move(to: p(0, 0))
                path.addCurve(to: end, controlPoint1: p(30 + 100 * straight, 52 * tied), controlPoint2: p(self.far * 0.55 * tied + reach * 0.6 * straight, 104 * tied))
            }
            tips[index].center = end
            tips[index].alpha = tied
            let by = pulled(index == 0 ? .leftLoop : .rightLoop, 0.7)
            draw(index + 2, tied) { path in
                path.move(to: p(0, 0))
                path.addCurve(to: p(206 * long, -26 * high, by), controlPoint1: p(70 * long, -112 * high), controlPoint2: p(236 * long, -118 * high + breath, by))
                path.addCurve(to: p(0, 0), controlPoint1: p(186 * long, 38 * high, by), controlPoint2: p(80 * long, 26 * high))
            }
        }
        drawKnot(CGPoint(x: c, y: y), tied)
    }

    private func draw(_ index: Int, _ tied: CGFloat, _ build: (UIBezierPath) -> Void) {
        laces[index].edge.draw(build)
        laces[index].edge.isHidden = tied < 0.05
        laces[index].inside.draw(build)
    }

    private func drawKnot(_ at: CGPoint, _ tied: CGFloat) {
        let wide = (24 - drawnTight * 7) * tied, high = (21 - drawnTight * 6) * tied
        for part in [knot, folds, strain] { part.isHidden = tied < 0.05; part.center = at }
        if isHard {
            let size = 0.5 + 0.4 * second
            other.isHidden = tied < 0.05 || second < 0.02
            other.center = CGPoint(x: at.x, y: at.y - 34 * second)
            other.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -wide * size - 2, y: -high * size - 2, width: wide * size * 2 + 4, height: high * size * 2 + 4), cornerRadius: 11)) }
        }
        // Its edge is half inside
        knot.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -wide - 2, y: -high - 2, width: wide * 2 + 4, height: high * 2 + 4), cornerRadius: min(14, high * 0.75))) }
        // Closer together when it is tight
        folds.draw { path in
            for fold in [-0.36, 0.36] as [CGFloat] {
                path.move(to: CGPoint(x: fold * wide - 2, y: -high * 0.55))
                path.addLine(to: CGPoint(x: fold * wide + 2, y: high * 0.55))
            }
        }
        strain.alpha = squeeze
        strain.draw { path in
            for side in [-1, 1] as [CGFloat] {
                for line in [-1, 0, 1] as [CGFloat] {
                    let start = wide + 14 + (1 - self.squeeze) * 12
                    path.move(to: CGPoint(x: line * 14, y: side * start))
                    path.addLine(to: CGPoint(x: line * 20, y: side * (start + 10)))
                }
            }
        }
    }
}
