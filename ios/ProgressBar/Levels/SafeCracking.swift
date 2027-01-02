import simd
import UIKit

/// A safe to crack: the phone is turned like a steering wheel, and its dial goes the same way, only faster. Its three
/// notches are not shown but felt, as `SafeLock` tells, in the hand first, then by the pointer, the ring around the dial
/// and a faint noise. Staying on one draws its bolt and fills a third of the bar. Gravity tells how far the phone is
/// turned, or the gyroscope when it lies flat. A finger does not turn the dial: the safe leans, as the phone should.
///
/// HARDCORE: a watchman goes by, now and then. His light is seen under the door first; as long as it is in the room, the
/// phone must be still. See SafeCrackingHard.
final class SafeCracking: Level {
    override var isStepFelt: Bool { false }

    /// How much faster than the phone the dial turns.
    private static let gear = 3.0
    private(set) var lock = SafeLock()
    /// How far the phone is turned clockwise, in degrees.
    private var angle = 0.0, before: Double?

    private lazy var stage = Scenery(self)
    private lazy var raccoon = Raccoon(stage, paint)
    private(set) lazy var watchman: Watchman? = isHard ? Watchman(stage, paint, over: self) : nil
    private let sack = UIView()
    override var fuse: Double { 75 }

    /// All is drawn around the middle of the dial; the door is 360 wide and 186 high.
    private let safe = UIView(), treasure = UIView(), door = UIView(), dial = UIView(), knob = UIView()
    private let mark = Shape(), pointer = UIView(), halo = Shape()
    private var bolts: [UIView] = [], drawn: [CGFloat] = [1, 1, 1]
    private var size: CGFloat = 1
    private var shownAngle = 0.0, opening = 0.0
    /// The last tooth felt, fading: it kicks the pointer to one side and lights the ring.
    private var kick = 0.0, side = 1.0, ring = 0.0, clack = 0.0
    /// The dial gives way a little under the finger, never more, and the safe leans with it.
    private var from: Double?, give = 0.0
    /// The safe leans one way then the other, now and then, for who does not turn the phone: how far along that is.
    private var leaning = 1.0, leaningWay = 1.0, stillFor = 3.3, stillAt = 0.0
    /// From 1 to 0 as soon as the phone turns: the safe then stands still, and only the dial moves.
    private var calm = 1.0
    private let teeth = UIImpactFeedbackGenerator(style: .rigid)
    override var usesMotion: Bool { true }

    override func build() {
        size = (H - barY) / 229
        let metal = paint.ink.over(paint.ground, 0.12), body = CGRect(x: -180, y: -93, width: 360, height: 186), rows = [-54, 0, 54] as [CGFloat]
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ round: CGFloat) -> (UIBezierPath) -> Void {
            { $0.append(UIBezierPath(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: round)) }
        }
        stage.box(-stage.right - 20, 216, stage.right + 20, stage.low + 20, stage.shade(0.12))
        stage.line(-stage.right - 20, 216, stage.right + 20, 216, stage.shade(0.24), 3)
        _ = watchman
        for view in [safe, treasure, door, dial] { view.isUserInteractionEnabled = false }
        add(safe, W / 2, barY + 122 * size)
        // What was worth so many bolts: bars
        safe.addSubview(treasure)
        treasure.isHidden = true
        treasure.piece(size, fill: paint.ink.over(paint.ground, 0.05), stroke: paint.ink.over(paint.ground, 0.4), width: 4) { $0.append(UIBezierPath(roundedRect: body, cornerRadius: 18)) }
        for (x, y) in [(-20, 74), (88, 74), (34, 42)] as [(CGFloat, CGFloat)] { treasure.piece(size, fill: paint.fill, box(x - 48, y - 13, 96, 26, 8)) }
        // The wall the bolts go into
        for y in rows { safe.piece(size, fill: paint.ink.over(paint.ground, 0.3), box(188, y - 17, 32, 34, 6)) }
        for y in rows { bolts.append(safe.piece(size, fill: paint.ink, box(160, y - 10, 50, 20, 5))) }
        safe.addSubview(door)
        door.piece(size, fill: metal, stroke: paint.ink, width: 4) { $0.append(UIBezierPath(roundedRect: body, cornerRadius: 18)) }
        door.piece(size, stroke: paint.ink, width: 8) { path in
            for hinge in [-52, 52] as [CGFloat] { path.move(to: CGPoint(x: -188, y: hinge - 14)); path.addLine(to: CGPoint(x: -188, y: hinge + 14)) }
        }
        door.addSubview(dial)
        // What the hand feels, for who feels nothing
        halo.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -77 * self.size, y: -77 * self.size, width: 154 * self.size, height: 154 * self.size))) }
        halo.shape.fillColor = nil
        halo.alpha = 0
        dial.addSubview(halo)
        dial.piece(size, fill: paint.ground, stroke: paint.ink, width: 4) { $0.append(UIBezierPath(ovalIn: CGRect(x: -68, y: -68, width: 136, height: 136))) }
        dial.addSubview(knob)
        for (width, isLong) in [(2.5, false), (3.5, true)] as [(CGFloat, Bool)] {
            knob.piece(size, stroke: paint.ink.over(paint.ground, 0.7), width: width) { path in
                for step in 1..<36 where (step % 3 == 0) == isLong {
                    let turn = CGFloat(step) * .pi / 18, inside: CGFloat = isLong ? 48 : 53
                    path.move(to: CGPoint(x: sin(turn) * 59, y: -cos(turn) * 59))
                    path.addLine(to: CGPoint(x: sin(turn) * inside, y: -cos(turn) * inside))
                }
            }
        }
        mark.shape.strokeColor = paint.fill.cgColor
        mark.draw { path in
            path.move(to: CGPoint(x: 0, y: -58 * self.size))
            path.addLine(to: CGPoint(x: 0, y: -44 * self.size))
        }
        knob.addSubview(mark)
        // The knob is a steering wheel
        knob.piece(size, stroke: paint.ink, width: 7) { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -32, y: -32, width: 64, height: 64)))
            path.move(to: CGPoint(x: -32, y: 0))
            path.addLine(to: CGPoint(x: 32, y: 0))
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 0, y: 32))
        }
        knob.piece(size, fill: paint.ink) { $0.append(UIBezierPath(ovalIn: CGRect(x: -9, y: -9, width: 18, height: 18))) }
        func triangle(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -10, y: 0))
            path.addLine(to: CGPoint(x: 10, y: 0))
            path.addLine(to: CGPoint(x: 0, y: 17))
            path.close()
        }
        pointer.piece(size, stroke: metal, width: 5, triangle)
        pointer.piece(size, fill: paint.ink, triangle)
        dial.addSubview(pointer.at(0, -88 * size))
        buildSack()
        insertSubview(raccoon, aboveSubview: safe)
        raccoon.at(W / 2, barY)
        if let watchman { watchman.light.at(W / 2, barY); addSubview(watchman.light) }
        lay()
    }

    /// Still empty.
    private func buildSack() {
        func cloth(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -26, y: -4))
            path.bend(-34, -34, -8, -38, -9, -42)
            path.addLine(to: CGPoint(x: 9, y: -42))
            path.bend(8, -38, 34, -34, 26, -4)
            path.addQuadCurve(to: CGPoint(x: -26, y: -4), controlPoint: CGPoint(x: 0, y: 6))
        }
        sack.piece(fill: stage.shade(0.42), cloth)
        sack.facet(stage.shade(0.42), (-11, -52), (0, -42), (11, -52))
        sack.line(-9, -38, 9, -38, paint.fill, 5)
        sack.box(-15, -22, 15, -14, round: 4, paint.ground)
        sack.isUserInteractionEnabled = false
        // The watchman has his door there
        if !isHard { stage.addSubview(sack.at(262, 216)) }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let x = motion.held.x, y = motion.held.y
        // Upright enough, gravity tells how it is turned; lying down, only the gyroscope does
        let now = hypot(x, y) > 0.35 ? atan2(-x, y) * 180 / .pi : nil
        if let now, let before { angle += remainder(now - before, 360) } else if now == nil && abs(motion.spin) > 0.015 { angle -= motion.spin * dt * 180 / .pi }
        before = now
    }

    override func slept() { before = nil }

    private var middle: CGPoint { CGPoint(x: W / 2, y: barY + 122 * size) }
    override func down(_ p: CGPoint) { from = p.distance(to: middle) < 92 * size ? turn(p) : nil }
    override func move(_ p: CGPoint) { if let from { give = remainder(turn(p) - from, 360).clamped(-7, 7) } }
    override func up(_ p: CGPoint) {
        if from != nil {
            tap()
            lean(give < 0 ? -1 : 1)
        }
        from = nil
    }

    private func turn(_ p: CGPoint) -> Double { Double(atan2(p.x - middle.x, middle.y - p.y)) * 180 / .pi }

    private func lean(_ way: Double) {
        leaning = 0
        leaningWay = way
        stillAt = angle
        stillFor = 0
    }

    override func tick(_ dt: Double) {
        let bolt = lock.drawn, tooth = lock.turn(angle, dt)
        if tooth > 0 { feel(tooth) }
        if lock.drawn > bolt {
            clack = 1
            tap(.heavy)
            Sounds.shared.play(.click)
        }

        let turned = (angle - shownAngle) * (1 - exp(-dt * 18))
        shownAngle += turned
        if abs(turned) > 0.02 { side = turned > 0 ? -1 : 1 }
        kick = max(0, kick - dt * 7)
        ring = max(0, ring - dt * 4)
        clack = max(0, clack - dt * 2.2)
        if from == nil { give *= exp(-dt * 14) }
        for index in drawn.indices {
            let goal = index < lock.drawn ? 0 : index == lock.drawn ? 1 - lock.held * 0.7 : 1
            drawn[index] += (CGFloat(goal) - drawn[index]) * CGFloat(1 - exp(-dt * 18))
        }
        leaning = min(1, leaning + dt / 1.5)
        raccoon.live(CGFloat(dt), angle: CGFloat(angle), felt: CGFloat(kick), near: CGFloat(lock.near), isGlad: clack > 0.1 || lock.isOpen, isAfraid: watchman?.isNear == true)
        let loot = CGFloat((opening - 0.5) * 2).clamped(0, 1)
        sack.transform = .init(scaleX: 1 + 0.45 * loot, y: 1 + 0.75 * loot)
        invite(dt)
        if lock.isOpen { opening += dt }
        if let watchman, !lock.isOpen, watchman.sees(angle, dt) { fall(); return }
        lay()
        // The last point is that of the door
        let share = opening >= 1.1 ? 100 : (Double(lock.drawn) + lock.held) * 33
        if share != filled { filled = share }
    }

    private func invite(_ dt: Double) {
        stillFor += dt
        calm += ((abs(angle - stillAt) < 1.5 ? 1 : 0) - calm) * (1 - exp(-dt * 12))
        if abs(angle - stillAt) > 4 || lock.isOn || lock.isOpen || from != nil {
            stillAt = angle
            stillFor = 0
        }
        if stillFor > 4.5 { lean(-leaningWay) }
    }

    private func feel(_ tooth: Double) {
        kick = tooth
        ring = max(ring, tooth)
        if lock.isOn { side = -side }
        teeth.impactOccurred(intensity: CGFloat(tooth))
        teeth.prepare()
        Sounds.shared.play(.press, share: Float(tooth * 0.8), degree: Int(lock.held * 5))
    }

    /// It is still glad while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { raccoon.live(CGFloat(dt), angle: CGFloat(angle), felt: 0, near: 0, isGlad: true, isAfraid: false) }
    }

    private func lay() {
        let lean = leaning < 1 ? leaningWay * 4 * sin(2 * .pi * leaning) * (1 - leaning * 0.5) * calm : 0
        safe.transform = .init(rotationAngle: CGFloat((lean + give * 0.4) * .pi / 180))
        knob.transform = .init(rotationAngle: CGFloat(((shownAngle + lean) * SafeCracking.gear + give) * .pi / 180))
        mark.shape.lineWidth = (9 + clack * 9) * size
        halo.alpha = CGFloat(ring * 0.8)
        halo.shape.strokeColor = (lock.isOn ? paint.fill : paint.ink).cgColor
        halo.shape.lineWidth = CGFloat(3 + 3 * ring) * size
        let grown = CGFloat(1 + lock.near * 0.2 + clack * 0.3)
        pointer.transform = CGAffineTransform(rotationAngle: CGFloat(side * kick * 20 * .pi / 180)).scaledBy(x: grown, y: grown)
        // Seen turning on its hinges
        let swing = CGFloat((opening - 0.12) / 0.6).clamped(0, 1), ajar = swing * swing * (3 - 2 * swing) * 0.86
        treasure.isHidden = ajar == 0
        for (index, bolt) in bolts.enumerated() {
            bolt.center.x = (drawn[index] - 1) * 30 * size
            bolt.isHidden = ajar > 0
        }
        door.transform = CGAffineTransform(translationX: -180 * size * ajar, y: 0).scaledBy(x: 1 - ajar, y: 1)
    }
}
