import UIKit

/// The bar is the surface of a pond, by a haunted house. A ghost is only seen in it: touch it above the water, where the
/// real one should be. It goes elsewhere each time it is found.
///
/// HARDCORE: it no longer stays still, there is less room around it, and a finger that finds nothing falls.
final class PondReflection: Level {
    /// Away from the clue, which comes at the top right, and from the number.
    private static let spots = [CGPoint(x: -205, y: -62), CGPoint(x: -285, y: -104), CGPoint(x: -140, y: -84)]
    private static let caughtFor = 0.7, rippleFor = 1.1

    private lazy var shore = PondShore(self)
    private let pool = UIView(), deep = UIView()
    private var ghosts: [Picture] = [], rings: [(shape: Shape, age: Double, at: CGPoint, strength: CGFloat)] = [], glints: [UIView] = []
    private var found = 0, wave = 0.0, foundAt = CGPoint.zero
    /// Seconds since it was last found, for as long as it is seen above, and since it came where it is.
    private var caught: Double?, shown = 0.0, isGoing = false
    /// From 1 to 0 while it laughs at a finger in the water.
    private var laugh = 0.0
    private lazy var times = hard(3, 5)
    private lazy var gain = hard(34.0, 20.0)
    private let drift = Double.random(in: 0...6)
    override var fuse: Double { 25 }

    override func build() {
        pool.frame = CGRect(x: -2000, y: barY, width: W + 4000, height: H - barY + 2000)
        pool.clipsToBounds = true
        pool.isUserInteractionEnabled = false
        pool.backgroundColor = paint.ink.over(paint.ground, 0.1)
        insertSubview(pool, at: 0)
        let real = Scenery(self)
        shore.build(in: real)
        // All of it a second time, upside down
        pool.addSubview(deep.at(2000 + W / 2, 0))
        shore.build(in: deep)
        let copy = Text(number.text ?? "", Fonts.heavy(100), paint.ink, kern: -4).fit()
        copy.isAccessibilityElement = false
        deep.addSubview(copy.at(0, number.center.y - barY))
        let water = CAGradientLayer()
        water.frame = CGRect(x: 0, y: 0, width: pool.bounds.width, height: H - barY)
        water.colors = [paint.ink.over(paint.ground, 0.24).withAlphaComponent(0.55).cgColor, paint.ink.over(paint.ground, 0.03).withAlphaComponent(0.95).cgColor]
        pool.layer.addSublayer(water)
        for glint in 0..<7 {
            let depth = 22 + CGFloat(glint) * 31, half = 16 + depth * 0.16, line = pool.group(0, depth)
            line.line(-half, 0, half, 0, paint.ink, 2)
            glints.append(line)
        }
        let area = CGRect(x: -62, y: -66, width: 124, height: 136)
        ghosts = [true, false].map { isFound in Picture(self, area) { [unowned self] in self.ghost($0, isFound) } }
        pool.insertSubview(ghosts[1], belowSubview: glints[0])
        tick(0)
    }

    /// Where it is above the water, told from the middle of the bar.
    var ghost: CGPoint {
        let spot = PondReflection.spots[found % PondReflection.spots.count]
        guard isHard else { return spot }
        let t = time + drift + Double(found) * 2.3
        return CGPoint(x: spot.x * (found % 2 == 0 ? 0.85 : 1) + CGFloat(sin(t * 0.9)) * 46, y: -84 + CGFloat(sin(t * 1.5)) * 26)
    }

    override func down(_ p: CGPoint) {
        guard !isGoing else { return }
        let to = ghost, finger = CGPoint(x: p.x - W / 2, y: p.y - barY)
        if abs(finger.x - to.x) < hard(66, 56) && abs(finger.y - to.y) < hard(52, 48) {
            caught = 0
            isGoing = true
            foundAt = to
            ripple(CGPoint(x: to.x, y: -to.y), 1)
            tap(.medium)
            filled += gain
        } else if finger.y > 0 {
            wave = 1
            laugh = 1
            ripple(finger, 1)
        } else {
            // A touch above the water has its reflection too
            ripple(CGPoint(x: finger.x, y: -finger.y), 0.5)
            fall()
        }
    }

    private func ripple(_ at: CGPoint, _ strength: CGFloat) {
        for delay in [0, 0.18] {
            let ring = Shape(stroke: paint.ink, width: 3)
            pool.addSubview(ring)
            rings.append((ring, -delay, at, strength))
        }
    }

    /// Until it has given itself up.
    override func advance(_ dt: Double) {
        if isWon, let age = caught, age < 1 { live(dt); return }
        super.advance(dt)
    }

    override func tick(_ dt: Double) { live(dt) }

    private func live(_ dt: Double) {
        wave *= exp(-dt * 1.8)
        laugh = max(0, laugh - dt * 0.9)
        shown = min(1, shown + dt * 4)
        if let age = caught {
            caught = age + dt
            if isGoing && age + dt > 0.25 && !isWon {
                isGoing = false
                shown = 0
                found = (found + 1) % times
                Sounds.shared.play(.drop)
            }
            if age + dt >= PondReflection.caughtFor && !isWon { caught = nil }
        }
        for index in rings.indices {
            rings[index].age += dt
            let (ring, age, at, strength) = rings[index], size = CGFloat(max(0, age)) * 95
            ring.draw { $0.disc(at.x + 2000 + W / 2, at.y, size, size * 0.38) }
            ring.alpha = CGFloat(1 - age / PondReflection.rippleFor) * strength * 0.8
        }
        rings.filter { $0.age > PondReflection.rippleFor }.forEach { $0.shape.removeFromSuperview() }
        rings.removeAll { $0.age > PondReflection.rippleFor }
        for (index, glint) in glints.enumerated() {
            glint.center.x = 2000 + W / 2 + ((CGFloat(index) * 0.37).truncatingRemainder(dividingBy: 1) * 2 - 1) * W * 0.42 + CGFloat(sin(life * 0.5 + Double(index) * 2)) * 14
            glint.alpha = CGFloat(0.12 + 0.1 * sin(life + Double(index)))
        }
        life += dt
        let sway = CGFloat(sin(life * 1.7) * 0.05 + sin(life * 17) * wave * 0.25)
        deep.transform = CGAffineTransform(a: 1, b: 0, c: sway / 4, d: -1, tx: 0, ty: 0)
        shore.live(life)
        let at = isGoing ? foundAt : ghost, age = CGFloat(caught ?? 0)
        ghosts[1].center = CGPoint(x: 2000 + W / 2 + at.x, y: -at.y)
        ghosts[1].transform = CGAffineTransform(a: 1, b: 0, c: sway, d: -1, tx: 0, ty: 0)
        ghosts[1].alpha = isGoing ? max(0, 1 - age * 4) * 0.8 : CGFloat(shown) * 0.8
        // It was there all along
        ghosts[0].isHidden = caught == nil
        ghosts[0].center = CGPoint(x: W / 2 + foundAt.x, y: barY + foundAt.y - 16 * sin(min(1, age * 4) * .pi))
        ghosts[0].alpha = isWon ? 1 : 1 - ((age - 0.45) * 4).clamped(0, 1)
        ghosts.forEach { $0.redraw() }
    }

    private var life = 0.0
    private static let sheet = UIBezierPath.told("M -34 38 C -40 -10 -30 -46 0 -46 C 30 -46 40 -10 34 38 Q 26 25 17 38 Q 8 50 0 38 Q -8 25 -17 38 Q -26 50 -34 38 Z")
    private static let grin = UIBezierPath.told("M -13 1 Q 0 6 13 1 Q 10 15 0 15 Q -10 15 -13 1 Z")

    private func ghost(_ art: Picture, _ isFound: Bool) {
        let giggle = laugh > 0 ? CGFloat(sin(life * 30) * 2.5 * laugh) : 0, ink = paint.ink, dark = paint.ground
        art.at(0, 0, turn: CGFloat(sin(life * 2)) * 5 + giggle) {
            art.at(0, CGFloat(sin(life * 2.7)) * 3) {
                for side in [-1, 1] as [CGFloat] { art.stroke(side * 26, 2, side * 42, isFound ? -26 : 4 + CGFloat(sin(life * 5 + Double(side))) * 5, ink, 15) }
                art.fill(PondReflection.sheet, ink)
                for side in [-1, 1] as [CGFloat] {
                    if laugh > 0 { art.stroke(.from(side * 12 - 7, -10) { $0.bend(side * 12, -20, side * 12 + 7, -10) }, dark, 4) }
                    else { art.oval(side * 12 - 5, isFound ? -25 : -22, side * 12 + 5, -6, dark) }
                    art.oval(side * 23 - 5, -6, side * 23 + 5, 1, paint.fill)
                }
                if isFound { art.oval(-6, 0, 6, 14, dark); return }
                // It puts its tongue out at who looks for it in the water
                art.fill(PondReflection.grin, dark)
                art.box(-5, 6, 6, 20 + CGFloat(sin(life * 9)) * 2, 5.5, paint.fill)
            }
        }
    }
}

/// All that stands by the water: a house one would rather not enter, a dead tree, and reeds.
final class PondShore {
    private unowned let level: Level
    private var reeds: [(UIView, Double)] = [], stars: [(UIView, Double)] = [], windows: [UIView] = []
    init(_ level: Level) { self.level = level }

    func build(in view: UIView) {
        let paint = level.paint
        func shade(_ amount: CGFloat) -> UIColor { paint.ink.over(paint.ground, amount) }
        for (index, star) in [(-330, -120), (-240, -150), (-120, -140), (90, -148), (150, -112), (330, -138), (372, -96)].enumerated() {
            stars.append((view.disc(CGFloat(star.0), CGFloat(star.1), 1.6 + CGFloat(index % 2), paint.ink), Double(index)))
        }
        func told(_ view: UIView, _ path: String, fill: UIColor? = nil, stroke: UIColor? = nil, _ width: CGFloat = 0) { view.piece(fill: fill, stroke: stroke, width: width) { $0.append(.told(path)) } }
        told(view, "M 96 0 C 130 -18 170 -22 232 -22 C 300 -22 340 -14 372 0 Z", fill: shade(0.17))
        let house = view.group(232, 0), roofs = "M -56 -62 L -20 -102 L 4 -102 L 30 -62 Z M 14 -98 L 42 -142 L 70 -98 Z"
        told(house, "M -82 -14 C -78 -40 -92 -50 -86 -84", stroke: shade(0.22), 6)
        told(house, "M -84 -52 Q -104 -62 -106 -82 M -88 -66 Q -70 -76 -70 -96 M -86 -84 L -96 -104 M -86 -84 L -78 -108", stroke: shade(0.22), 3.5)
        told(house, "M -46 -16 L -42 -66 L 20 -66 L 22 -100 L 60 -100 L 64 -16 Z", fill: shade(0.3))
        told(house, roofs, stroke: paint.ground, 5)
        told(house, roofs, fill: shade(0.42))
        for (index, x) in ([-26, 6, 38] as [CGFloat]).enumerated() {
            house.box(x - 7, -52, x + 7, -32, round: 6, paint.ground)
            let light = house.box(x - 7, -52, x + 7, -32, round: 6, paint.fill)
            if index == 1 { windows.append(light) }
            house.line(x, -52, x, -32, shade(0.3), 2)
        }
        house.disc(42, -88, 6, paint.fill)
        told(house, "M -2 -16 L -2 -24 Q 6 -32 14 -24 L 14 -16 Z", fill: paint.ground)
        for (index, x) in ([-372, -360, -346, 62, 76, 92, 366] as [CGFloat]).enumerated() {
            let reed = view.group(x, 0), long = 34 + CGFloat(index % 3) * 11
            reed.line(0, 0, 0, -long, shade(0.3), 3)
            reed.line(0, -long, 0, -long - 13, shade(0.45), 7)
            reeds.append((reed, Double(index)))
        }
    }

    func live(_ life: Double) {
        for (reed, index) in reeds { reed.transform = .init(rotationAngle: CGFloat(sin(life * 1.2 + index)) * 0.07) }
        for (star, index) in stars { star.alpha = CGFloat(0.35 + 0.25 * sin(life * 1.4 + index * 2)) }
        for light in windows { light.isHidden = sin(life * 2.3) + sin(life * 7.1) < -1.2 }
    }
}
