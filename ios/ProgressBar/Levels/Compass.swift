import UIKit

/// Point the top of the screen to the north, or to the south for who already faces north: the letter that is painted has
/// to come under the mark. The compass lies on a map whose scale is the bar, and the way on it is walked as the bar fills.
///
/// HARDCORE: three courses, one after the other, that no letter tells: each is painted on the card of the compass.
final class Compass: Level {
    private static let closeEnough = 12.0, longEnough = 0.8
    private static let edge: CGFloat = 98, dial: CGFloat = 80
    private(set) var target: Double?
    /// How many courses are behind, in the hard version, out of three; and what tells the next one.
    private var legs = 0, flag: UIView?, dots: [UIView] = []
    override var fuse: Double { 45 }
    private var held = 0.0
    private var heading: Double?
    override var usesMotion: Bool { true }
    override var usesCompass: Bool { true }

    private var scene: Scenery!, rose: UIView!, walked: Shape!, cross: Shape!, mark: Shape!, holding: Shape!, found: Shape!
    /// The ends of the needle and their letters, the north first.
    private var ends: [(letter: Text, needle: Shape)] = []
    /// The needle takes its time, in degrees.
    private var needle: CGFloat = -38, swing: CGFloat = 0, way: CGFloat = 0, age: CGFloat = 0, near: CGFloat = 0, since: CGFloat = 0
    private var middle: CGFloat { scene.low / 2 + 6 }

    override func build() {
        scene = Scenery(self)
        drawMap()
        drawCase()
        drawRose()
        drawGlass()
        aim(atTheSouth: false)
        live(0)
    }

    private func drawMap() {
        let far = scene.reach, low = scene.low
        scene.box(-far - 24, -24, far + 24, low + 30, round: 12, scene.shade(0.1))
        let hills = scene.window(-far - 24, 24, far + 24, low)
        for (x, y, size) in [(-far * 0.68, 92, 1), (far * 0.64, low - 62, 1.1), (-far * 0.05, low, 0.9)] as [(CGFloat, CGFloat, CGFloat)] {
            for ring in 1...4 {
                hills.piece(stroke: scene.shade(0.22), width: 2) { path in
                    for point in 0..<40 {
                        let turn = CGFloat(point) * .pi / 20, wide = CGFloat(ring) * 21 * size * (1 + 0.16 * sin(turn * 3 + x) + 0.1 * cos(turn * 2 + CGFloat(ring) * 0.4))
                        let at = CGPoint(x: x + wide * 1.5 * cos(turn), y: y + wide * 0.8 * sin(turn))
                        point == 0 ? path.move(to: at) : path.addLine(to: at)
                    }
                    path.close()
                }
            }
        }
        for fold in [-far * 0.36, far * 0.36] { scene.line(fold, -22, fold, low + 30, paint.ground.withAlphaComponent(0.7), 2.5) }
        // The scale
        for mark in 0...20 {
            let x = -far + 8 + CGFloat(mark) * (far - 8) / 10
            scene.line(x, 13, x, mark % 5 == 0 ? 23 : 18, scene.shade(0.5), 2)
        }
        func drawWay(_ colour: UIColor) -> Shape {
            let way = scene.piece(stroke: colour, width: 4) { path in
                path.move(to: CGPoint(x: -far + 8, y: low - 30))
                path.addCurve(to: CGPoint(x: -far * 0.44, y: low - 74), controlPoint1: CGPoint(x: -far * 0.75, y: low - 120), controlPoint2: CGPoint(x: -far * 0.62, y: low + 20))
                path.addCurve(to: CGPoint(x: far * 0.42, y: low - 60), controlPoint1: CGPoint(x: -far * 0.2, y: 40), controlPoint2: CGPoint(x: far * 0.2, y: low + 10))
                path.addCurve(to: CGPoint(x: far * 0.84, y: 74), controlPoint1: CGPoint(x: far * 0.6, y: low - 150), controlPoint2: CGPoint(x: far * 0.66, y: low - 20))
            }
            way.shape.lineDashPattern = [13, 13]
            return way
        }
        _ = drawWay(scene.shade(0.42))
        walked = drawWay(paint.fill)
        cross = scene.piece(stroke: paint.ink, width: 5) { path in
            for lean in [-1, 1] as [CGFloat] { path.move(to: CGPoint(x: -10, y: -lean * 10)); path.addLine(to: CGPoint(x: 10, y: lean * 10)) }
        }.at(far * 0.84 + 10, 62)
    }

    private func drawCase() {
        let box = scene.group(0, middle), edge = Compass.edge
        // What it hangs by
        box.disc(-edge - 27, 0, 15, stroke: paint.ground, width: 11)
        box.disc(-edge - 27, 0, 15, stroke: scene.shade(0.6), width: 5)
        box.box(-edge - 15, -11, -edge + 10, 11, round: 5, scene.shade(0.6))
        box.disc(0, 0, edge + 4, paint.ground)
        box.disc(0, 0, edge, scene.shade(0.75))
        box.disc(0, 0, edge - 7, scene.shade(0.3))
        box.piece(stroke: scene.shade(0.8), width: 1.6) { path in
            for mark in 0..<72 {
                let turn = CGFloat(mark) * .pi / 36, from = edge - 11, to = edge - (mark % 9 == 0 ? 18 : 14)
                path.move(to: CGPoint(x: from * sin(turn), y: -from * cos(turn)))
                path.addLine(to: CGPoint(x: to * sin(turn), y: -to * cos(turn)))
            }
        }
        box.disc(0, 0, Compass.dial, paint.ground)
        rose = box.group()
    }

    /// The card turns with its needle.
    private func drawRose() {
        for point in stride(from: 7, through: 0, by: -1) {
            let ray = rose.group(), long: CGFloat = point % 2 == 0 ? 46 : 30
            ray.facet(scene.shade(0.34), (0, 0), (-9, -11), (0, -long))
            ray.facet(scene.shade(0.2), (0, 0), (9, -11), (0, -long))
            ray.transform = CGAffineTransform(rotationAngle: CGFloat(point) * .pi / 4)
        }
        for side in [-1, 1] as [CGFloat] { rose.disc(side * (Compass.dial - 20), 0, 3.5, scene.shade(0.5)) }
        for (index, name) in ["N", "S"].enumerated() {
            let end = rose.group(), letter = Text(name, Fonts.heavy(34), paint.fill).fit()
            end.addSubview(letter)
            letter.at(0, -Compass.dial + 18)
            letter.isAccessibilityElement = false
            ends.append((letter, end.facet(paint.fill, (-8.5, 0), (0, -Compass.dial + 36), (8.5, 0))))
            end.transform = CGAffineTransform(rotationAngle: CGFloat(index) * .pi)
        }
        if isHard {
            // A flag at the edge of the card, and as many dots as courses are left
            let flag = rose.group(), edge = -Compass.dial
            flag.piece(stroke: paint.ground, width: 6) { $0.chain([(-13, edge + 27), (0, edge + 3), (13, edge + 27)], closed: true) }
            flag.facet(paint.fill, (-13, edge + 27), (0, edge + 3), (13, edge + 27))
            dots = (0..<3).map { flag.disc(0, edge + 35 + CGFloat($0) * 9, 3, paint.fill) }
            flag.isHidden = true
            self.flag = flag
        }
        rose.disc(0, 0, 6.5, paint.ground)
        rose.disc(0, 0, 3, paint.ink)
    }

    /// The mark the letter has to come under, and what shines over it all.
    private func drawGlass() {
        let box = scene.group(0, middle), edge = Compass.edge, dial = Compass.dial
        box.arc(dial - 7, from: 196, over: 46, paint.ink.withAlphaComponent(0.22), 5)
        holding = box.arc(edge - 3.5, from: -90, over: 359.9, paint.fill, 7)
        mark = box.facet(paint.ink, (-10, -edge - 3), (10, -edge - 3), (0, -dial + 3))
        box.insertSubview(box.piece(stroke: paint.ground, width: 6) { $0.cgPath = self.mark.shape.path! }, belowSubview: mark)
        found = box.disc(0, 0, edge, stroke: paint.fill, width: 6)
    }

    private func aim(atTheSouth isSouth: Bool) {
        for (index, end) in ends.enumerated() {
            let isWanted = (index == 1) == isSouth && !isHard
            end.letter.textColor = isWanted ? paint.fill : scene.shade(0.55)
            end.letter.transform = isWanted ? .identity : CGAffineTransform(scaleX: 0.6, y: 0.6)
            end.needle.shape.fillColor = (isWanted ? paint.fill : scene.shade(0.65)).cgColor
        }
    }

    /// Tapped, the glass makes the needle jump.
    override func down(_ p: CGPoint) {
        let at = scene.toStage(p)
        if hypot(at.x, at.y - middle) < Compass.edge { swing += at.x > 0 ? 420 : -420 }
    }

    override func moved(_ motion: Motion, _ dt: Double) { heading = motion.heading ?? heading }

    override func tick(_ dt: Double) {
        if let heading, time > 0.6 {
            if isHard { follow(heading, dt); live(CGFloat(dt)); return }
            if target == nil {
                target = abs((heading + 180).truncatingRemainder(dividingBy: 360) - 180) < 60 ? 180 : 0
                aim(atTheSouth: target == 180)
            }
            let away = abs((heading - target! + 540).truncatingRemainder(dividingBy: 360) - 180)
            // It has to stay there for a moment, so that turning past it is not enough
            held = away < Compass.closeEnough ? held + dt : 0
            filled = held > Compass.longEnough ? 100 : min(99, (180 - away) * 99 / (180 - Compass.closeEnough))
        }
        live(CGFloat(dt))
    }

    private func follow(_ heading: Double, _ dt: Double) {
        if target == nil { set(from: heading) }
        let away = abs((heading - target! + 540).truncatingRemainder(dividingBy: 360) - 180)
        held = away < Compass.closeEnough ? held + dt : 0
        let isReached = held > Compass.longEnough, share = isReached ? 1 : min(1, (180 - away) / (180 - Compass.closeEnough)) * 0.9
        filled = legs == 2 && isReached ? 100 : (Double(legs) + share) * 100 / 3
        guard isReached, !isWon else { return }
        legs += 1
        held = 0
        since = 0.01
        tap(.medium)
        Sounds.shared.play(.click)
        set(from: heading)
    }

    /// Never where one is already, nor near.
    private func set(from heading: Double) {
        target = (heading + .random(in: 90...270)).truncatingRemainder(dividingBy: 360)
        flag?.isHidden = false
        flag?.transform = .init(rotationAngle: CGFloat(target! * .pi / 180))
        for (index, dot) in dots.enumerated() { dot.isHidden = index >= 3 - legs }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { since += CGFloat(dt); live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        if since > 0 && !isWon { since = since > 0.6 ? 0 : since + dt }
        // Never quite still; and without a magnet, lost
        let goal = heading.map { -CGFloat($0) + sin(age * 7) * 1.2 } ?? -38 + sin(age * 1.3) * 16
        let away = ((goal - needle).truncatingRemainder(dividingBy: 360) + 540).truncatingRemainder(dividingBy: 360) - 180
        swing = (swing + away * 70 * dt) * exp(-5 * dt)
        needle += swing * dt
        rose.transform = CGAffineTransform(rotationAngle: needle * .pi / 180)
        way = way.towards(CGFloat(filled) / 100, 7, dt)
        walked.shape.strokeEnd = way
        walked.isHidden = way < 0.01
        let size = 0.9 + 0.3 * way + sin(min(1, since * 3) * .pi) * 0.9
        cross.transform = CGAffineTransform(scaleX: size, y: size)
        cross.shape.strokeColor = (way > 0.97 ? paint.fill : paint.ink).cgColor
        near = near.towards(held > 0 ? 1 : 0, 10, dt)
        mark.shape.fillColor = (near > 0.5 ? paint.fill : paint.ink).cgColor
        // From the mark, both ways round
        holding.isHidden = held == 0
        let share = CGFloat(min(1, held / Compass.longEnough))
        holding.transform = CGAffineTransform(rotationAngle: -share * .pi)
        holding.shape.strokeEnd = share
        found.isHidden = since == 0
        found.transform = CGAffineTransform(scaleX: 1 + since * 2.6, y: 1 + since * 2.6)
        found.alpha = max(0, 1 - since * 2)
    }
}
