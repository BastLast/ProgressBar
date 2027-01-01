import UIKit

/// Where the 8 of `InfinityEight` tries to sleep. The sheep run along the bar, and leap over the number.
final class Bedroom {
    static let eightX: CGFloat = 44, middle: CGFloat = 118, bed = CGRect(x: -16, y: 50, width: 230, height: 176)
    private static let crossing: CGFloat = 1.5
    private let stage: Scenery, paint: Paint
    private let flock = UIView(), button = UIView(), sleeper = UIView(), leaning = UIView(), turned = UIView()
    private let eyes = UIView(), shut = Shape(), line = Shape(), snore = Shape(), cap = Shape(), edge = Shape(), pompom = UIView(), dreams = UIView()
    private var pupils: [Shape] = [], lids: [Shape] = [], sheep: [(view: Stamped, age: CGFloat)] = []
    private var pressed: CGFloat = 0, hop: CGFloat = 1, slept: CGFloat = 0
    private lazy var picture = Stamped.picture(26) { [unowned self] in self.drawSheep($0) }

    init(_ stage: Scenery, _ paint: Paint) {
        (self.stage, self.paint) = (stage, paint)
        stage.addSubview(flock)
        buildRoom()
        buildWindow()
        buildButton()
        buildSleeper()
        stage.box(-4, 164, 176, 190, round: 8, paint.fill)
        for x in [30, 74, 118] as [CGFloat] { stage.line(x, 166, x + 12, 188, paint.onFill.withAlphaComponent(0.35), 4) }
        for _ in 0..<3 { dreams.piece(stroke: paint.ink, width: 4) { $0.chain([(-6, -6), (6, -6), (-6, 6), (6, 6)]) } }
        stage.addSubview(dreams)
    }

    private func buildRoom() {
        let wood = stage.shade(0.34), far = stage.right + 20
        stage.box(-far, 214, far, stage.low + 20, stage.shade(0.12))
        stage.line(-far, 214, far, 214, stage.shade(0.26), 4)
        // A rug, a nightstand
        stage.box(-30, 219, 230, 226, round: 4, stage.shade(0.26))
        stage.box(-104, 146, -16, 210, round: 6, stage.shade(0.22))
        stage.box(-110, 142, -10, 152, round: 4, wood)
        stage.line(-68, 176, -52, 176, stage.shade(0.5), 5)
        for x in [-94, -26] as [CGFloat] { stage.line(x, 208, x, 212, wood, 8) }
        // The bed
        stage.box(176, 108, 192, 214, round: 7, wood)
        stage.box(-16, 148, -2, 214, round: 6, wood)
        stage.box(-4, 184, 180, 200, wood)
        stage.box(118, 144, 176, 170, round: 12, stage.shade(0.8))
        // Another sleepless night, in rows of five
        let wall = 40 - stage.reach
        for group in [0, 50] as [CGFloat] {
            for stroke in 0..<4 { stage.line(wall + group + CGFloat(stroke) * 9, 100, wall + group + CGFloat(stroke) * 9 - 1, 122, stage.shade(0.3), 3) }
            stage.line(wall - 6 + group, 118, wall + 33 + group, 105, stage.shade(0.3), 3)
        }
    }

    private func buildWindow() {
        let wood = stage.shade(0.34), window = stage.group(stage.reach - 116, 0)
        window.box(0, 34, 96, 142, round: 6, stage.shade(0.07))
        window.disc(62, 66, 17, stage.shade(0.85))
        window.disc(70, 60, 15, stage.shade(0.07))
        for (x, y) in [(20, 58), (30, 104), (72, 116), (40, 78)] as [(CGFloat, CGFloat)] { window.disc(x, y, 2, stage.shade(0.7)) }
        window.box(0, 34, 96, 142, round: 6, nil, stroke: wood, width: 7)
        window.line(48, 34, 48, 142, wood, 4)
        window.line(0, 90, 96, 90, wood, 4)
        window.line(-8, 146, 104, 146, wood, 8)
    }

    /// The 8 is what it adds: they are read together.
    private func buildButton() {
        stage.box(-96, 102, -24, 150, round: 14, stage.shade(0.45))
        stage.addSubview(button)
        button.box(-96, 90, -24, 138, round: 14, paint.fill)
        button.line(-75, 114, -45, 114, paint.onFill, 9)
        button.line(-60, 99, -60, 129, paint.onFill, 9)
    }

    private func buildSleeper() {
        stage.addSubview(sleeper)
        // It leans from its feet, but is turned around its middle
        sleeper.addSubview(leaning.at(0, 48))
        leaning.addSubview(turned.at(0, -48))
        for (colour, width) in [(paint.ground, 23), (paint.ink, 15)] as [(UIColor, CGFloat)] {
            turned.disc(0, -23, 19, nil, stroke: colour, width: width)
            turned.disc(0, 20, 23, nil, stroke: colour, width: width)
        }
        turned.disc(0, -23, 12, paint.ground)
        for x in [-5.5, 5.5] as [CGFloat] {
            eyes.disc(x, -25, 4.6, paint.ink)
            pupils.append(eyes.disc(x, -25, 1.9, paint.ground))
            lids.append(eyes.box(x - 5, 0, x + 5, 1, paint.ground))
        }
        for shape in [shut, line] {
            shape.shape.strokeColor = paint.ink.cgColor
            shape.shape.fillColor = nil
            shape.shape.lineWidth = 2
        }
        shut.draw { $0.arc(-5.5, -24.5, 3.5, 10, 160); $0.arc(5.5, -24.5, 3.5, 10, 160) }
        line.draw { $0.line(-2.5, -16.5, 2.5, -16.5) }
        snore.shape.fillColor = paint.ink.cgColor
        for view in [eyes, shut, line, snore] { turned.addSubview(view) }
        edge.shape.fillColor = paint.ground.cgColor
        edge.shape.strokeColor = paint.ground.cgColor
        edge.shape.lineWidth = 6
        cap.shape.fillColor = paint.fill.cgColor
        turned.addSubview(edge)
        turned.addSubview(cap)
        turned.line(-19, -38, 19, -38, paint.ground, 13)
        turned.line(-19, -38, 19, -38, stage.shade(0.75), 9)
        pompom.disc(1, 2, 7, stage.shade(0.75))
        turned.addSubview(pompom)
    }

    private func drawSheep(_ one: UIView) {
        for (from, to) in [(-9, -14), (-4, -1), (6, 3), (10, 15)] as [(CGFloat, CGFloat)] { one.line(from, 6, to, 15, stage.shade(0.5), 4) }
        for (colour, width) in [(paint.ground, 5), (paint.ink, 0)] as [(UIColor, CGFloat)] {
            for (x, y, radius) in [(-11, -1, 8), (-5, -7, 8), (4, -7, 8), (10, -1, 8), (0, 3, 9)] as [(CGFloat, CGFloat, CGFloat)] { one.disc(x, y, radius, colour, stroke: width > 0 ? colour : nil, width: width) }
        }
        let head = one.group(17, -6)
        head.transform = .init(rotationAngle: 0.35)
        head.oval(-7, -6, 8, 6, paint.ground)
        head.oval(-5, -4.5, 7, 4.5, stage.shade(0.5))
        head.disc(1.5, -1.5, 1.3, paint.ground)
    }

    func press() { pressed = 1 }

    func leap() {
        let one = Stamped(picture)
        flock.addSubview(one)
        sheep.append((one, 0))
        hop = 0
    }

    func live(_ dt: CGFloat, _ t: CGFloat, angle: CGFloat, isAsleep: Bool, isHeld: Bool, isWaking: Bool) {
        pressed = max(0, pressed - dt * 6)
        button.center.y = 7 * pressed
        hop = min(1, hop + dt * 4)
        slept = isAsleep ? slept + dt : 0
        layFlock(dt)
        let turn = angle * .pi / 180, lying = abs(sin(turn)), side: CGFloat = sin(turn) < 0 ? -1 : 1
        // Up, it nods now and then, and wakes with a start; down, its head is on the pillow
        let isIdle = !isHeld && lying <= 0.05, drowse = min(1, t.truncatingRemainder(dividingBy: 3.4) / 2.6), nod = isIdle && drowse < 1 ? drowse * drowse * 15 : 0
        sleeper.center = CGPoint(x: Bedroom.eightX + lying * lying * 44 * side, y: Bedroom.middle + lying * 20 - sin(hop * .pi) * 12 * (1 - lying))
        leaning.transform = .init(rotationAngle: nod * .pi / 180)
        turned.transform = .init(rotationAngle: turn)
        let open: CGFloat = isAsleep ? (isWaking ? 0.45 : 0) : isIdle && drowse < 1 ? 1 - drowse * 0.8 : 1
        eyes.isHidden = open < 0.1
        shut.isHidden = !eyes.isHidden
        line.isHidden = isAsleep
        snore.isHidden = !isAsleep
        snore.draw { $0.disc(0, -17, 2 + sin(t * 3) * 0.8) }
        for index in 0..<2 {
            pupils[index].center.x = sin(t * 2) * 1.2
            let x = CGFloat(index * 2 - 1) * 5.5
            lids[index].draw { $0.box(x - 5, -30.5, x + 5, -30.5 + max(0.1, 9.6 * (1 - open))) }
        }
        layCap(nod * 0.5 + sin(t * 2.3) * 2, lying)
        dreams.isHidden = !isAsleep
        for (index, letter) in dreams.subviews.enumerated() {
            let way = (slept * 0.5 + CGFloat(index) / 3).truncatingRemainder(dividingBy: 1)
            letter.alpha = slept < 2 && slept * 0.5 < way ? 0 : min(1, (1 - way) * 2)
            letter.center = CGPoint(x: 132 + way * 46 + sin(way * 8) * 5, y: 96 - way * 56)
            letter.transform = .init(scaleX: 0.5 + way, y: 0.5 + way)
        }
    }

    /// Its tip hangs, whichever way is down.
    private func layCap(_ swing: CGFloat, _ lying: CGFloat) {
        let tip = CGPoint(x: 30 + swing - lying * 8, y: -46 - lying * 26 + swing * 0.5)
        cap.draw { path in
            path.move(to: CGPoint(x: -19, y: -38))
            path.bend(-16, -66, 0, -80, 12, -74)
            path.bend(24, -70, tip.x + 5, tip.y - 14, tip.x + 3, tip.y)
            path.bend(tip.x - 4, tip.y - 6, 18, -58, 19, -38)
            path.close()
        }
        edge.shape.path = cap.shape.path
        pompom.center = tip
    }

    private func layFlock(_ dt: CGFloat) {
        for index in sheep.indices {
            sheep[index].age += dt
            let age = sheep[index].age, x = -stage.right - 30 + age / Bedroom.crossing * (stage.right * 2 + 60), over = max(0, 1 - abs(x) / 150)
            sheep[index].view.center = CGPoint(x: x, y: -24 - 128 * over * (2 - over) - (over == 0 ? abs(sin(age * 22)) * 4 : 0))
            sheep[index].view.transform = .init(rotationAngle: over > 0 ? x * 0.0028 : 0)
        }
        sheep.removeAll { one in
            if one.age > Bedroom.crossing { one.view.removeFromSuperview() }
            return one.age > Bedroom.crossing
        }
    }
}
