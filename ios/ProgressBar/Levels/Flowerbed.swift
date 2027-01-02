import UIKit

/// The flowers of `LinkedPieces` in their box, which is the bar, and the roots that link them below.
final class Flowerbed {
    static let top: CGFloat = 122, low: CGFloat = 152
    private struct Flower { let all: UIView, head: UIView, petals: Stamped, bud: UIView, face: Shape, awake: Shape, asleep: Shape, fill: Shape; let high: CGFloat }
    /// From 0, shut, to 1.
    var open: [CGFloat] = []
    private let stage: Scenery, paint: Paint, count: Int, pitch: CGFloat, size: CGFloat
    private var flowers: [Flower] = [], pulses: [Shape] = [], drops: [Shape] = []
    private let bee = UIView(), wing = UIView(), can = UIView()
    /// Where the bee is, and where it goes.
    private var at = CGPoint(x: 0, y: -20), goal = 2, stay: CGFloat = 0

    private func x(_ flower: Int) -> CGFloat { (CGFloat(flower) - CGFloat(count - 1) / 2) * pitch }

    init(_ stage: Scenery, _ paint: Paint, count: Int) {
        (self.stage, self.paint, self.count) = (stage, paint, count)
        pitch = 2 * stage.reach / CGFloat(count)
        size = min(1, pitch / 122)
        buildGround()
        let petals = Stamped.picture(40) { [paint] view in
            for petal in 0..<7 {
                let one = view.group()
                one.transform = .init(rotationAngle: CGFloat(petal) * 2 * .pi / 7)
                one.oval(-11, -36, 11, -8, paint.ground)
                one.oval(-9, -34, 9, -8, paint.fill)
            }
        }
        for index in 0..<count { buildFlower(index, petals) }
        buildBee()
    }

    /// Two neighbours hold each other by this one.
    private func root(_ left: Int, _ colour: UIColor, _ width: CGFloat) -> Shape {
        let from = x(left), to = x(left + 1), low = Flowerbed.low
        return stage.piece(stroke: colour, width: width) { path in
            path.move(to: CGPoint(x: from, y: low))
            path.bend(from + self.pitch * 0.1, low + 62, to - self.pitch * 0.1, low + 62, to, low)
        }
    }

    /// The earth is cut open, to see what goes on there.
    private func buildGround() {
        let top = Flowerbed.top, low = Flowerbed.low, far = stage.right + 20, side = pitch / 2 - 1
        stage.box(-far, top + 14, far, stage.low + 20, stage.shade(0.09))
        for (stone, y) in [(-0.93, 186), (-0.52, 214), (-0.1, 204), (0.34, 216), (0.62, 200), (0.95, 180)] as [(CGFloat, CGFloat)] { stage.oval(stone * stage.reach - 9, y - 5, stone * stage.reach + 9, y + 5, stage.shade(0.17)) }
        for left in 0..<count - 1 { _ = root(left, stage.shade(0.38), 5) }
        for left in 0..<count - 1 { pulses.append(root(left, paint.fill, 6)) }
        for flower in 0..<count {
            stage.piece(stroke: stage.shade(0.28), width: 3) { path in
                for way in [-1, 0, 1] as [CGFloat] {
                    path.move(to: CGPoint(x: self.x(flower), y: low - 2))
                    path.addQuadCurve(to: CGPoint(x: self.x(flower) + way * 14 + 3, y: low + 26), controlPoint: CGPoint(x: self.x(flower) + way * 10, y: low + 12))
                }
            }
            stage.box(x(flower) - side, top, x(flower) + side, low, round: 10, paint.ground)
            stage.box(x(flower) - side + 2, top + 2, x(flower) + side - 2, low - 2, round: 9, paint.track)
        }
    }

    private func buildFlower(_ index: Int, _ picture: UIImage) {
        // They are not as tall as each other
        let high = (66 + ([6, -6, 10, -2, 4] as [CGFloat])[index % 5]) * size, side = pitch / 2 - 4, all = UIView()
        let fill = stage.box(x(index) - side, Flowerbed.top + 5, x(index) + side, Flowerbed.low - 5, round: 7, paint.fill)
        stage.addSubview(all.at(x(index), Flowerbed.top))
        all.isUserInteractionEnabled = false
        all.piece(stroke: stage.shade(0.5), width: 6 * size) { path in
            path.move(to: CGPoint(x: 0, y: 4))
            path.addQuadCurve(to: CGPoint(x: 0, y: -high), controlPoint: CGPoint(x: -5 * self.size, y: -high / 2))
        }
        for (way, share) in [(-1, 0.3), (1, 0.46)] as [(CGFloat, CGFloat)] {
            let leaf = all.group(-2, -high * share)
            leaf.transform = .init(scaleX: way * size, y: size)
            leaf.piece(fill: stage.shade(0.5)) { path in
                path.move(to: .zero)
                path.addQuadCurve(to: CGPoint(x: 26, y: -14), controlPoint: CGPoint(x: 6, y: -16))
                path.addQuadCurve(to: .zero, controlPoint: CGPoint(x: 20, y: 4))
            }
        }
        let head = all.group(0, -high), petals = Stamped(picture)
        head.addSubview(petals)
        let bud = head.group()
        func shut(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -15, y: 4))
            path.bend(-22, -14, -8, -26, 0, -36)
            path.bend(8, -26, 22, -14, 15, 4)
            path.close()
        }
        bud.piece(stroke: paint.ground, width: 5, shut)
        bud.piece(fill: stage.shade(0.3), shut)
        head.disc(0, 0, 15.5, paint.ground)
        let face = head.disc(0, 0, 13.5, paint.ink)
        let awake = head.piece(stroke: paint.ground, width: 2.2) { $0.arc(0, 2, 4.8, 20, 140); $0.disc(-4.6, -2, 0.9); $0.disc(4.6, -2, 0.9) }
        let asleep = head.piece(stroke: paint.ground, width: 2.2) { $0.line(-7.1, -1, -2.1, -1); $0.line(2.1, -1, 7.1, -1); $0.line(-2, 5, 2, 5) }
        flowers.append(Flower(all: all, head: head, petals: petals, bud: bud, face: face, awake: awake, asleep: asleep, fill: fill, high: high))
    }

    private func buildBee() {
        wing.oval(-5, -13, 5, 0, paint.ink.withAlphaComponent(0.6))
        bee.addSubview(wing.at(-2, -4))
        bee.oval(-11, -7, 11, 7, paint.ground)
        bee.oval(-9, -5.5, 9, 5.5, stage.shade(0.85))
        for x in [-3.5, 1.5] as [CGFloat] { bee.line(x, -4, x, 4, paint.ground, 2.6) }
        bee.disc(6, -1, 1.2, paint.ground)
        bee.isUserInteractionEnabled = false
        stage.addSubview(bee)
    }

    /// In the HARDCORE mode: the can, and the drops that are left in it.
    func buildCan(_ all: Int) {
        let metal = stage.shade(0.6), corner = stage.group(stage.reach - 62, -112)
        corner.addSubview(can)
        can.facet(metal, (-26, -14), (20, -14), (24, 24), (-30, 24))
        can.line(-26, 12, -54, -12, metal, 8)
        can.line(-61, -8, -49, -20, metal, 7)
        can.piece(stroke: metal, width: 6) { $0.move(to: CGPoint(x: 18, y: -8)); $0.bend(52, -16, 48, 22, 24, 16) }
        for drop in 0..<all {
            let one = corner.piece(fill: paint.fill) { path in
                path.move(to: CGPoint(x: 0, y: -10))
                path.bend(7, 0, 7, 8, 0, 8)
                path.bend(-7, 8, -7, 0, 0, -10)
            }
            drops.append(one.at(-46 + CGFloat(drop) * 17, 44))
        }
    }

    func show(drops left: Int) { for (index, drop) in drops.enumerated() { drop.shape.fillColor = (index < left ? paint.fill : paint.track).cgColor } }

    func live(_ dt: CGFloat, _ t: CGFloat, touched: Int?, since: CGFloat, beating: Int?) {
        let pulse = (1 - since * 1.8).clamped(0, 1), push = sin(min(1, since * 5) * .pi) * 0.1
        for (left, one) in pulses.enumerated() { one.alpha = touched == left || touched == left + 1 ? pulse : 0 }
        for (index, flower) in flowers.enumerated() {
            let open = self.open[index], beat = index == beating ? max(0, sin(t * 7)) * 0.12 : 0, pushed = index == touched ? push : 0
            flower.fill.isHidden = open < 0.02
            flower.fill.transform = .init(a: max(0.001, open), b: 0, c: 0, d: 1, tx: x(index) * (1 - open), ty: 0)
            flower.all.transform = CGAffineTransform(rotationAngle: sin(t * 1.4 + CGFloat(index) * 1.1) * 0.052 * (0.4 + open)).scaledBy(x: 1 + pushed + beat, y: 1 - pushed + beat)
            // Shut, it hangs its head; open, it looks up
            flower.head.transform = CGAffineTransform(rotationAngle: (1 - open) * 0.42).scaledBy(x: size, y: size)
            flower.petals.isHidden = open < 0.05
            flower.petals.transform = CGAffineTransform(rotationAngle: t * 0.07 + CGFloat(index) * 0.35).scaledBy(x: max(0.01, open), y: max(0.01, open))
            flower.bud.isHidden = open >= 0.6
            flower.bud.transform = .init(scaleX: max(0.01, 1 - open), y: max(0.01, 1 - open))
            flower.face.shape.fillColor = (open > 0.5 ? paint.ink : stage.shade(0.45)).cgColor
            flower.awake.isHidden = open <= 0.5
            flower.asleep.isHidden = open > 0.5
        }
        can.transform = .init(rotationAngle: -0.45 * (1 - since * 3).clamped(0, 1))
        layBee(dt, t)
    }

    private func layBee(_ dt: CGFloat, _ t: CGFloat) {
        stay -= dt
        if stay < 0 || open[goal] < 0.5 {
            stay = 2.2
            goal = open.indices.filter { open[$0] > 0.5 && $0 != goal }.randomElement() ?? goal
        }
        let to = x(goal) + sin(t * 2.1) * 30, side: CGFloat = to > at.x ? 1 : -1
        at = CGPoint(x: at.x.towards(to, 2.4, dt), y: at.y.towards(Flowerbed.top - flowers[goal].high - 46 + cos(t * 3.3) * 9, 3, dt))
        bee.center = at
        bee.transform = .init(scaleX: side, y: 1)
        wing.transform = CGAffineTransform(rotationAngle: -0.42).scaledBy(x: 1, y: 0.5 + abs(sin(t * 38)) / 2)
    }
}
