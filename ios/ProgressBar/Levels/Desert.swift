import UIKit

/// Where `BlindSearch` is played: the bar is the horizon, and somebody, out of sight, holds a metal detector over the sand.
final class Desert {
    private let stage: Scenery, paint: Paint, hasMoles: Bool
    private let waves = UIView(), junk = UIView(), pit = Shape(), hole = UIView(), heaps = UIView(), mouth = Shape(), window = UIView(), loot = UIView(), ring = Shape()
    private let plate = UIView(), box = UIView(), lamp = Shape(), needle = UIView(), shafts = [Shape(), Shape()]
    private var treasures: [UIView] = [], rubbish: [UIView] = [], which = 0, turn = 0
    /// The middle of the plate, which glides to the finger; left alone, it goes on looking by itself.
    private var at = CGPoint(x: 150, y: 158), lean: CGFloat = 1, light: CGFloat = 0, since: CGFloat = 9

    init(_ stage: Scenery, _ paint: Paint, hasMoles: Bool) {
        (self.stage, self.paint, self.hasMoles) = (stage, paint, hasMoles)
        buildLand()
        buildCactus()
        buildRubbish()
        stage.addSubview(waves)
        buildHole()
        buildDetector()
    }

    private func buildLand() {
        let right = stage.right + 20, low = stage.low + 20, sun = stage.reach * 0.68
        // The sun goes down behind the bar
        stage.piece(fill: paint.fill) { $0.arc(sun, 0, 46, 180, 180, closed: true) }
        stage.box(-right, 0, right, low, stage.shade(0.12))
        stage.piece(fill: stage.shade(0.16)) { path in
            path.move(to: CGPoint(x: -right, y: 74))
            path.bend(-right * 0.5, 20, -right * 0.1, 96, right * 0.3, 62)
            path.bend(right * 0.6, 38, right * 0.8, 78, right, 54)
            path.to(right, low)
            path.to(-right, low)
        }
        stage.piece(fill: stage.shade(0.2)) { path in
            path.move(to: CGPoint(x: -right, y: 190))
            path.bend(-right * 0.4, 130, right * 0.2, 220, right, 150)
            path.to(right, low)
            path.to(-right, low)
        }
        stage.piece(stroke: stage.shade(0.27), width: 3) { path in
            for (x, y) in [(-210, 118), (-60, 92), (90, 130), (250, 104), (-140, 204), (30, 196)] as [(CGFloat, CGFloat)] {
                for row in [0, 1] as [CGFloat] { path.line(x + row * 14, y + row * 8, x + 26 + row * 14, y + row * 8) }
            }
        }
    }

    /// A cactus, and somebody who did not find anything.
    private func buildCactus() {
        let cactus = stage.group(46 - stage.reach, 62)
        for (colour, width) in [(paint.ground, 27), (stage.shade(0.48), 20)] as [(UIColor, CGFloat)] {
            cactus.line(0, -2, 0, -96, colour, width)
            cactus.piece(stroke: colour, width: width * 0.7) { $0.chain([(0, -38), (-32, -38), (-32, -66)]); $0.chain([(0, -54), (30, -54), (30, -84)]) }
        }
        for y in [-88, -66, -24] as [CGFloat] { cactus.line(-3, y, -3, y + 9, stage.shade(0.25), 3) }
        cactus.disc(0, -108, 6, paint.fill)
        // Its foot is in the sand
        cactus.oval(-26, 2, 26, 18, stage.shade(0.16))
        let skull = stage.group(-20, 206), bone = stage.shade(0.75)
        skull.oval(-15, -14, 15, 12, bone)
        skull.box(-8, 4, 8, 18, round: 4, bone)
        for side in [-1, 1] as [CGFloat] {
            skull.disc(side * 6, -1, 4, stage.shade(0.16))
            skull.piece(stroke: bone, width: 6) { path in
                path.move(to: CGPoint(x: side * 13, y: -6))
                path.addQuadCurve(to: CGPoint(x: side * 30, y: -22), controlPoint: CGPoint(x: side * 30, y: -6))
            }
        }
    }

    /// A boot, a tin and a bone.
    private func buildRubbish() {
        pit.shape.fillColor = paint.ground.cgColor
        pit.draw { $0.disc(0, 1, 34, 14) }
        stage.addSubview(pit)
        stage.addSubview(junk)
        let shapes: [(UIBezierPath) -> Void] = [
            { $0.chain([(-10, -22), (8, -22), (9, 2), (24, 8), (24, 18), (-10, 18)], closed: true) },
            { $0.box(-12, -18, 12, 18, 4); $0.box(-12, -25, 9, -20, 2) },
            { path in
                path.box(-16, -4, 16, 4)
                for x in [-18, 18] as [CGFloat] { for y in [-6, 6] as [CGFloat] { path.disc(x, y, 7) } }
            }
        ]
        for shape in shapes {
            let one = junk.group()
            one.piece(stroke: paint.ground, width: 7, shape)
            one.piece(fill: stage.shade(0.6), shape)
            rubbish.append(one)
        }
    }

    /// What is there comes out of it.
    private func buildHole() {
        stage.addSubview(hole)
        hole.addSubview(heaps)
        for (x, y, size) in [(-1.05, 0.5, 17), (1, 0.6, 19), (-0.5, 1.15, 15), (0.45, 1.2, 16), (-0.9, -0.5, 11), (0.95, -0.4, 12)] as [(CGFloat, CGFloat, CGFloat)] {
            heaps.oval(x * 54 - size, y * 21.6 - size * 0.6, x * 54 + size, y * 21.6 + size * 0.5, stage.shade(0.3))
        }
        mouth.shape.fillColor = paint.ground.cgColor
        mouth.draw { $0.disc(0, 1, 54, 22.5) }
        hole.addSubview(mouth)
        let seen = hole.window(-90, -200, 90, 16)
        seen.addSubview(loot)
        if hasMoles { treasures = [mole()] } else { treasures = [chest(), crown()] }
        ring.shape.strokeColor = paint.ink.cgColor
        ring.shape.fillColor = nil
        ring.shape.lineWidth = 6
        ring.draw { $0.arc(0, 0, 66, -90, 360) }
        hole.addSubview(ring)
        next()
        turn = 0
        showTreasure()
    }

    private func chest() -> UIView {
        let one = loot.group()
        one.box(-36, -24, 36, 26, round: 8, paint.ground)
        one.box(-32, -20, 32, 22, round: 6, paint.fill)
        one.line(-32, -3, 32, -3, paint.ground, 4)
        for x in [-20, 20] as [CGFloat] { one.line(x, -18, x, 20, paint.onFill.withAlphaComponent(0.4), 4) }
        one.box(-7, -9, 7, 7, round: 3, paint.ink)
        return one
    }

    private func crown() -> UIView {
        let one = loot.group(), points: [(CGFloat, CGFloat)] = [(-30, 22), (-34, -12), (-14, 4), (0, -22), (14, 4), (34, -12), (30, 22)]
        one.piece(stroke: paint.ground, width: 9) { $0.chain(points, closed: true) }
        one.piece(fill: paint.fill) { $0.chain(points, closed: true) }
        for (x, y) in [(-32, -16), (0, -26), (32, -16)] as [(CGFloat, CGFloat)] { one.disc(x, y, 5, paint.ink) }
        one.line(-24, 14, 24, 14, paint.onFill.withAlphaComponent(0.5), 4)
        return one
    }

    /// Caught, with its helmet on.
    private func mole() -> UIView {
        let one = loot.group()
        one.box(-29, -28, 29, 60, round: 28, paint.ground)
        one.box(-25, -24, 25, 60, round: 25, stage.shade(0.45))
        one.oval(-9, 0, 9, 12, paint.ink)
        one.oval(-5, 0, 5, 6, paint.fill)
        for x in [-11, 11] as [CGFloat] { one.disc(x, -4, 3, paint.ground) }
        one.piece(fill: paint.fill) { $0.arc(0, -13, 25, 180, 180, closed: true) }
        one.line(-27, -13, 27, -13, paint.fill, 5)
        one.disc(0, -26, 6, paint.ink)
        return one
    }

    private func buildDetector() {
        for (shape, colour, width) in [(shafts[0], paint.ground, 15), (shafts[1], stage.shade(0.6), 8)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            stage.addSubview(shape)
        }
        stage.addSubview(box)
        // Its box, where a lamp beats too
        box.box(-21, -15, 21, 15, round: 7, paint.ground)
        box.box(-18, -12, 18, 12, round: 5, stage.shade(0.8))
        lamp.draw { $0.disc(9, 0, 5.5) }
        box.addSubview(lamp)
        needle.line(0, 0, 10, 0, paint.ground, 2.5)
        box.addSubview(needle.at(-7, 5))
        stage.addSubview(plate)
        plate.oval(-40, -17, 40, 17, nil, stroke: paint.ground, width: 15)
        plate.oval(-40, -17, 40, 17, nil, stroke: paint.ink, width: 8)
        plate.line(-34, 0, 34, 0, paint.ink, 4)
    }

    func beat() { light = 1 }

    func wave(_ p: CGPoint, _ far: Double) {
        let wave = Shape(stroke: paint.ink, width: 5), wide = CGFloat((3.4 - far / 150).clamped(1.1, 3.4))
        wave.draw { $0.disc(0, 0, 35, 19) }
        waves.addSubview(wave.at(p.x, p.y))
        wave.transform = .init(scaleX: 0.5, y: 0.5)
        UIView.animate(withDuration: (far * 0.0016).clamped(0.2, 0.65), delay: 0, options: .curveEaseOut, animations: {
            wave.transform = .init(scaleX: wide, y: wide)
            wave.alpha = 0
        }, completion: { _ in wave.removeFromSuperview() })
    }

    func rubbish(_ p: CGPoint) {
        for view in [pit, junk] { view.center = p }
        since = 0
        which = (which + 1) % rubbish.count
    }

    /// Another treasure lies there from now on.
    func next() {
        turn += 1
        showTreasure()
    }

    private func showTreasure() { for (index, one) in treasures.enumerated() { one.isHidden = index != turn % treasures.count } }

    func dig(at p: CGPoint, _ dug: CGFloat, leaving: CGFloat, isFound: Bool) {
        hole.isHidden = dug <= 0
        guard dug > 0 else { return }
        let dug = min(1, dug), size = (16 + 38 * dug) / 54
        hole.center = p
        hole.alpha = 1 - leaving * 0.9
        heaps.transform = .init(scaleX: size, y: size)
        mouth.transform = .init(scaleX: size, y: size)
        loot.center = CGPoint(x: 0, y: 52 * (1 - dug) - 42 - leaving * 40)
        ring.isHidden = isFound
        ring.shape.strokeEnd = dug
    }

    func live(_ dt: CGFloat, _ t: CGFloat, _ finger: CGPoint?) {
        let goal = finger ?? CGPoint(x: 150 + sin(t * 1.1) * 60, y: 158 - cos(t * 2.2) * 5), speed: CGFloat = finger == nil ? 3 : 22
        at = CGPoint(x: at.x.towards(goal.x, speed, dt), y: at.y.towards(goal.y, speed, dt))
        lean = lean.towards(at.x > 60 ? -1 : at.x < -60 ? 1 : lean > 0 ? 1 : -1, 4, dt)
        light = max(0, light - dt * 5)
        since += dt
        plate.center = at
        let end = CGPoint(x: at.x + lean * 120, y: max(stage.low + 10, at.y + 120))
        for shaft in shafts { shaft.draw { $0.line(self.at.x, self.at.y - 4, end.x, end.y) } }
        box.center = CGPoint(x: at.x + (end.x - at.x) * 0.42, y: at.y + (end.y - at.y) * 0.42)
        lamp.shape.fillColor = (light > 0.05 ? paint.fill : stage.shade(0.45)).cgColor
        needle.transform = .init(rotationAngle: -2.4 + light * 1.6)
        // What a wrong place gives
        let way = min(1, since), seen = min(1, (1 - way) * 4)
        for view in [pit, junk] { view.isHidden = since >= 1; view.alpha = seen }
        for (index, one) in rubbish.enumerated() {
            one.isHidden = index != which
            one.center.y = -44 * sin(min(1, way * 1.6) * .pi * 0.75)
            one.transform = .init(rotationAngle: (way * 160 - 30) * .pi / 180)
        }
    }
}
