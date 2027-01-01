import UIKit

/// The drawing of `AroundTheScreen`: a mouse and its little ones, a cheese, and a fat cat asleep on its back.
final class CatNap {
    /// The mouse: where it is, the side it looks at, how fast it goes, and how much of each thing it is doing, from 0 to 1.
    var x: CGFloat = 0, isFacingRight = true, pace: CGFloat = 0, skid: CGFloat = 0, fright: CGFloat = 0, jump: CGFloat = 0, nibble: CGFloat = 0
    var isCarrying = false
    /// Pieces gone from the cheese, and brought home.
    var taken = 0, stored = 0
    /// Seconds the cat still keeps an eye open.
    var look = 0.0, isSnoring = true

    /// The middle of the bar, which is the floor, and its surface.
    static let floor: CGFloat = 148, top: CGFloat = 140
    /// From an edge of the screen to the other.
    let around: CGFloat
    let home: CGFloat, table: CGFloat
    private let scene: Scenery, paint: Paint, hole: CGFloat, cheese: CGFloat
    private let wedge = UIView(), cut = Shape(), rind = Shape(), family = UIView(), eyes = UIView(), cat: FatCat
    private var gaps: [(view: Shape, right: CGFloat)] = [], children: [UIView] = [], pieces: [UIView] = [], mice: [Mouse] = [], guest: Mouse
    private var crumbs: [(view: UIView, speed: CGPoint)] = [], dust: [(view: UIView, age: Double)] = []
    private var clock = 0.0, wobble = 9.0, blink = 9.0, nextDust = 0.0, steps: CGFloat = 0, cutFor = -1, storedFor = -1
    private let isCalm = UIAccessibility.isReduceMotionEnabled

    init(_ level: Level) {
        paint = level.paint
        scene = Scenery(level, over: true)
        around = scene.right * 2
        hole = 50 - scene.reach
        cheese = scene.reach - 84
        home = hole + 66
        table = scene.reach - 8
        cat = FatCat(paint)
        guest = Mouse(paint)
        room()
        doorway()
        buildCheese()
        scene.addSubview(cat.at(8, CatNap.top))
        cat.transform = .init(scaleX: 0.95, y: 0.95)
        // What leaves by an edge comes in by the other
        mice = (0..<3).map { _ in Mouse(paint) }
        mice.forEach(scene.addSubview)
    }

    /// Where the cat stops it, from either side.
    func barrier(_ isOnTheRight: Bool) -> CGFloat { isOnTheRight ? 206 : -190 }

    // MARK: What does not move

    private func room() {
        let top = CatNap.top, edge = scene.right + 2
        scene.box(-edge, top - 78, edge, top, scene.shade(0.1))
        scene.box(-edge, top - 84, edge, top - 76, scene.shade(0.2))
        scene.line(-edge, top - 66, edge, top - 66, scene.shade(0.16), 2)
        // The floor goes on where the bar stops
        for side in [-1, 1] as [CGFloat] {
            let near = side * (scene.reach + 5), far = side * (edge + 9)
            scene.box(min(near, far), top, max(near, far), top + 16, round: 6, paint.track)
        }
        scene.box(-edge, top + 22, edge, scene.low, scene.shade(0.07))
        for beam in -4...4 { scene.line(CGFloat(beam) * 100 + 50, top + 32, CGFloat(beam) * 100 + 50, scene.low, scene.shade(0.14), 3) }
    }

    /// Its little ones are behind it: that is who the cheese is for.
    private func doorway() {
        let door = scene.group(hole, CatNap.top)
        for (more, colour) in [(6, scene.shade(0.42)), (0, paint.ground)] as [(CGFloat, UIColor)] {
            door.piece(fill: colour) { path in
                path.move(to: CGPoint(x: -37 - more, y: 0))
                path.addLine(to: CGPoint(x: -37 - more, y: -34))
                path.bend(-37 - more, -70 - more * 1.3, 37 + more, -70 - more * 1.3, 37 + more, -34)
                path.addLine(to: CGPoint(x: 37 + more, y: 0))
                path.close()
            }
        }
        door.addSubview(eyes)
        for child in [-15, 11] as [CGFloat] { for side in [-4, 4] as [CGFloat] { eyes.disc(child + side, -15 - child * 0.1, 2.4, paint.ink) } }
        door.addSubview(family)
        family.addSubview(guest)
        for x in [-20, 20] as [CGFloat] {
            let child = family.group(x, -11)
            for side in [-8, 8] as [CGFloat] { child.disc(side, -8, 6, paint.ink); child.disc(side, -8, 3.4, paint.fill) }
            child.oval(-10, -9, 10, 9, paint.ink)
            for side in [-4, 4] as [CGFloat] { child.disc(side, -1, 1.8, paint.ground) }
            child.disc(0, 4, 2, paint.fill)
            children.append(child)
        }
        pieces = [family.group(0, -3), family.group(0, -3)]
        for piece in pieces { CatNap.piece(piece, 0.9, paint) }
    }

    static func piece(_ view: UIView, _ size: CGFloat, _ paint: Paint) {
        for (colour, width) in [(paint.ground, 6), (paint.fill, 2)] as [(UIColor, CGFloat)] {
            view.piece(fill: colour, stroke: colour, width: width) { $0.chain([(-10 * size, 3 * size), (-10 * size, -9 * size), (11 * size, 3 * size)], closed: true) }
        }
        view.disc(-4 * size, -size, 2.3 * size, paint.ground)
    }

    private func buildCheese() {
        scene.addSubview(wedge.at(cheese, CatNap.top))
        cut.shape.fillColor = paint.fill.cgColor
        cut.shape.strokeColor = paint.fill.cgColor
        cut.shape.lineWidth = 5
        rind.shape.strokeColor = paint.onFill.withAlphaComponent(0.3).cgColor
        rind.shape.lineWidth = 3
        wedge.addSubview(cut)
        wedge.addSubview(rind)
        for (x, y, size) in [(-28, -24, 9), (-4, -16, 6), (-16, -42, 5), (18, -20, 7), (-38, -8, 4)] as [(CGFloat, CGFloat, CGFloat)] {
            gaps.append((wedge.oval(x - size, y - size * 0.85, x + size, y + size * 0.85, paint.onFill.withAlphaComponent(0.55)), x + size))
        }
    }

    /// Whole, then bitten once and twice.
    private func bite() {
        guard cutFor != taken else { return }
        cutFor = taken
        let end = [48, 20, -8][min(taken, 2)] as CGFloat, high = -66 + (end + 48) * 0.5, third = -high / 3
        cut.draw { [taken] path in
            path.chain([(-48, 0), (-48, -66), (end, high)])
            if taken == 0 { path.addLine(to: CGPoint(x: end, y: 0)) } else {
                for tooth in 0..<3 { path.addQuadCurve(to: CGPoint(x: end, y: high + CGFloat(tooth + 1) * third), controlPoint: CGPoint(x: end - 11, y: high + (CGFloat(tooth) + 0.5) * third)) }
            }
            path.close()
        }
        rind.draw { $0.line(-46, -50, end - 2, high + 16) }
        for gap in gaps { gap.view.isHidden = gap.right >= end - 6 }
    }

    // MARK: Its life

    func tease(_ finger: CGPoint) {
        let p = scene.toStage(finger)
        if abs(p.x - hole) < 44 && p.y > CatNap.floor - 90 { blink = 0 }
        else if abs(p.x - cheese) < 56 && p.y > CatNap.floor - 90 { wobble = 0; crumb(CGPoint(x: cheese - 30, y: CatNap.top - 40), CGPoint(x: -30, y: -60)) }
        else if abs(p.x) < 180 && p.y > CatNap.floor - 150 { cat.twitch = 0; cat.bubble = 0 }
    }

    private func crumb(_ at: CGPoint, _ speed: CGPoint) {
        let crumb = scene.group(at.x, at.y)
        crumb.disc(0, 0, 3, paint.fill)
        crumbs.append((crumb, speed))
    }

    func live(_ dt: Double) {
        let step = CGFloat(dt)
        clock += dt
        look = max(0, look - dt)
        wobble += dt
        blink += dt
        steps += pace * step * 0.07
        cat.live(dt, isSnoring: isSnoring, isLooking: look > 0, hasMoved: stored > 0, at: x, isCalm: isCalm)
        bite()
        let sway = wobble < 0.6 ? CGFloat(sin(wobble * 32) * 5 * (1 - wobble / 0.6)) : nibble * sin(nibble * 30) * 2
        wedge.transform = .init(rotationAngle: sway * .pi / 180)
        for (index, mouse) in mice.enumerated() {
            mouse.isHidden = stored == 2
            mouse.center = CGPoint(x: x + CGFloat(index - 1) * around, y: CatNap.top)
            mouse.lay(self, clock, steps, isCalm)
        }
        feed()
        scatter(dt)
    }

    /// Only eyes at first, when one knocks or when it is quiet; then they eat what is brought.
    private func feed() {
        let isShut = (0.5...0.62).contains(blink) || (0.85...0.97).contains(blink)
        eyes.isHidden = stored > 0 || isShut || !(blink < 1.6 || clock.truncatingRemainder(dividingBy: 6) < 1.2)
        family.isHidden = stored == 0
        let eats = isCalm ? 0 : CGFloat(sin(clock * 17))
        for (index, child) in children.enumerated() { child.transform = .init(translationX: 0, y: index == 0 ? eats * 1.2 : -eats * 1.2) }
        guest.isHidden = stored < 2
        guest.center = CGPoint(x: -4, y: -24 + eats)
        if stored == 2 {
            guest.lay(self, clock, 0, isCalm)
            guest.transform = .init(scaleX: 0.9, y: 0.9)
        }
        guard storedFor != stored else { return }
        storedFor = stored
        for (piece, place) in zip(pieces, stored == 2 ? [-12, 12] : [0, 0] as [CGFloat]) { piece.center.x = place }
        pieces.last?.isHidden = stored < 2
    }

    private func scatter(_ dt: Double) {
        let step = CGFloat(dt), top = CatNap.top
        nextDust -= dt
        if (skid > 0.3 || pace > 500) && nextDust < 0 {
            nextDust = 0.05
            let puff = UIView()
            puff.disc(0, 0, 9, paint.ink)
            puff.alpha = 0
            scene.insertSubview(puff.at(x, top - 3), belowSubview: cat)
            dust.append((puff, 0))
        }
        for index in dust.indices {
            dust[index].age += dt / 0.45
            let age = CGFloat(dust[index].age)
            dust[index].view.transform = CGAffineTransform(translationX: 0, y: -age * 8).scaledBy(x: (3 + age * 6) / 9, y: (3 + age * 6) / 9)
            dust[index].view.alpha = 0.3 * max(0, 1 - age)
        }
        for one in dust where one.age > 1 { one.view.removeFromSuperview() }
        dust.removeAll { $0.age > 1 }
        if stored == 2 && crumbs.count < 6 { crumb(CGPoint(x: hole + 10, y: top - 20), CGPoint(x: CGFloat(crumbs.count % 3 - 1) * 50, y: -90)) }
        for index in crumbs.indices {
            crumbs[index].speed.y += 500 * step
            crumbs[index].view.center = crumbs[index].view.center + CGPoint(x: crumbs[index].speed.x * step, y: crumbs[index].speed.y * step)
        }
        for one in crumbs where one.view.center.y > top { one.view.removeFromSuperview() }
        crumbs.removeAll { $0.view.center.y > top }
    }
}

/// It looks to the right, its feet at 0.
private final class Mouse: UIView {
    private let inner = UIView(), tilted = UIView(), ears = UIView(), nose = UIView(), eye = UIView(), wide = UIView(), load = UIView()
    private let tail = Shape(), shade = Shape(), legs = Shape()

    init(_ paint: Paint) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        let grey = paint.ink.over(paint.ground, 0.65)
        addSubview(inner)
        inner.addSubview(tilted)
        // It leans on its back feet
        tilted.layer.position = CGPoint(x: -14, y: 0)
        tilted.bounds.origin = CGPoint(x: -14, y: 0)
        for (shape, colour, width) in [(shade, paint.ground, 8), (tail, grey, 4), (legs, grey, 4.5)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            tilted.addSubview(shape)
        }
        tilted.addSubview(ears)
        ears.disc(17, -30, 8, paint.ink.over(paint.ground, 0.6))
        for (fill, stroke) in [(nil, paint.ground), (paint.ink, nil)] as [(UIColor?, UIColor?)] {
            tilted.piece(fill: fill, stroke: stroke, width: 5) { path in
                path.move(to: CGPoint(x: -27, y: -5))
                path.bend(-34, -30, -4, -34, 8, -28)
                path.bend(20, -30, 28, -20, 34, -13)
                path.bend(28, -5, 14, -4, 6, -4)
                path.close()
            }
        }
        let ear = UIView()
        tilted.addSubview(ear)
        ear.disc(7, -30, 12, paint.ground)
        ear.disc(7, -30, 9.5, paint.ink)
        ear.disc(7, -30, 6, paint.fill)
        for view in [eye, wide, nose, load] { tilted.addSubview(view) }
        eye.disc(21, -18, 2.3, paint.ground)
        wide.disc(21, -19, 5, paint.ground)
        wide.disc(22, -19, 1.7, paint.ink)
        for whisker in [-1, 0, 1] as [CGFloat] { nose.line(28, -11, 21, -8 + whisker * 3, paint.mid, 1.3) }
        nose.disc(34, -13, 3, paint.fill)
        CatNap.piece(load.group(37, -5), 1, paint)
    }

    required init?(coder: NSCoder) { nil }

    func lay(_ nap: CatNap, _ clock: Double, _ steps: CGFloat, _ isCalm: Bool) {
        let run = min(1, nap.pace / 500), long = 1 + run * 0.16 - nap.skid * 0.14 - nap.jump * 0.08
        let beat = run > 0.1 ? abs(sin(steps)) * 4 * run : 0, scared = nap.fright
        inner.transform = CGAffineTransform(translationX: 0, y: -nap.jump * 26 - beat).scaledBy(x: (nap.isFacingRight ? 1.15 : -1.15) * long, y: 1.15 / long)
        tilted.transform = .init(rotationAngle: (-nap.skid * 16 - run * 3) * .pi / 180)
        for shape in [shade, tail] {
            shape.draw { path in
                path.move(to: CGPoint(x: -26, y: -9))
                path.bend(-40, -4 - scared * 20, -44, -24 + CGFloat(sin(clock * 3)) * 4 - scared * 12, -58, -12 - scared * 26)
            }
        }
        legs.draw { path in
            for (index, foot) in ([-18, -10, 8, 15] as [CGFloat]).enumerated() {
                let swing = nap.skid > 0.3 ? 9 : sin(steps * 1.6 + CGFloat(index) * 1.7) * 10 * run
                path.line(foot, -7, foot + swing, -1)
            }
        }
        let sniff = run < 0.1 && !isCalm && clock.truncatingRemainder(dividingBy: 2.6) < 1 ? CGFloat(sin(clock * 9)) * 1.3 : 0
        nose.transform = .init(translationX: 0, y: sniff)
        eye.transform = nose.transform
        ears.transform = .init(translationX: 0, y: -scared * 3)
        wide.isHidden = scared <= 0.4
        eye.isHidden = !wide.isHidden || clock.truncatingRemainder(dividingBy: 3.3) < 0.12
        load.isHidden = !nap.isCarrying
    }
}

/// On its back, its belly up, which goes up and down as it snores.
private final class FatCat: UIView {
    /// Seconds since it was touched, and how large the bubble at its nose is, from 0 to 1.
    var twitch = 9.0, bubble: CGFloat = 0
    private typealias Limb = (outline: Shape, fur: Shape, paw: UIView)
    private let paint: Paint, coat: UIColor, white: UIColor
    private let tail = Shape(), tip = Shape(), trunk = UIView(), head = UIView(), snore = UIView(), shut = Shape(), open = Shape(), pupil = Shape()
    private var behind: [Limb] = [], front: [Limb] = [], flicking: UIView?
    private var clock = 0.0, eye: CGFloat = 0
    /// How far it has moved in its sleep.
    private var turned: CGFloat = 0

    init(_ paint: Paint) {
        self.paint = paint
        coat = paint.ink.over(paint.ground, 0.36)
        white = paint.ink.over(paint.ground, 0.88)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        for (shape, colour, width) in [(tail, coat, 17), (tip, white, 16)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            addSubview(shape)
        }
        behind = [limb(), limb()]
        addSubview(trunk)
        func outline(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -112, y: 0))
            path.bend(-128, -84, -66, -122, 2, -124)
            path.bend(74, -126, 146, -92, 138, -30)
            path.bend(136, -8, 126, 0, 112, 0)
            path.close()
        }
        trunk.piece(stroke: paint.ground, width: 7, outline)
        trunk.piece(fill: coat, outline)
        // The white of its belly
        trunk.piece(fill: white) { path in
            path.move(to: CGPoint(x: -78, y: -88))
            path.bend(-52, -132, 58, -134, 82, -88)
            path.bend(50, -62, -40, -58, -78, -88)
        }
        trunk.line(12, -86, 20, -82, coat, 3)
        front = [limb(), limb(), limb()]
        addSubview(head.at(-112, -44))
        buildHead()
    }

    required init?(coder: NSCoder) { nil }

    private func limb() -> Limb {
        let limb = (outline: Shape(stroke: paint.ground, width: 30), fur: Shape(stroke: coat, width: 23), paw: UIView())
        limb.paw.disc(0, 0, 12.5, white)
        for view in [limb.outline, limb.fur, limb.paw] { addSubview(view) }
        return limb
    }

    private func bend(_ limb: Limb, _ from: (CGFloat, CGFloat), _ knee: (CGFloat, CGFloat), _ to: (CGFloat, CGFloat)) {
        let end = CGPoint(x: to.0, y: to.1)
        for shape in [limb.outline, limb.fur] { shape.draw { $0.move(to: CGPoint(x: from.0, y: from.1)); $0.addQuadCurve(to: end, controlPoint: CGPoint(x: knee.0, y: knee.1)) } }
        limb.paw.center = end
    }

    /// Upside down, its ears on the floor.
    private func buildHead() {
        head.transform = .init(rotationAngle: 168 * .pi / 180)
        for side in [-1, 1] as [CGFloat] {
            let ear = head.group(side * 26, -22), tips: [(CGFloat, CGFloat)] = [(side * -18, -6), (side * 11, -19), (side * 12, 12)]
            ear.piece(stroke: paint.ground, width: 7) { $0.chain(tips, closed: true) }
            ear.piece(fill: coat, stroke: coat, width: 3) { $0.chain(tips, closed: true) }
            ear.piece(fill: paint.fill) { $0.chain([(side * -7, -5), (side * 7, -13), (side * 7, 4)], closed: true) }
            if side < 0 { flicking = ear }
        }
        head.oval(-47, -37, 47, 37, paint.ground)
        head.oval(-43, -33, 43, 33, coat)
        head.oval(-24, 2, 24, 31, white)
        head.oval(-7, 1, 7, 10, paint.fill)
        for side in [-1, 1] as [CGFloat] {
            head.piece(stroke: paint.ground, width: 2.6) { $0.arc(side * 7, 14.5, 6.8, 10, 160) }
            for whisker in [0, 1] as [CGFloat] { head.line(side * 24, 12 + whisker * 7, side * 48, 9 + whisker * 11, paint.mid, 2) }
        }
        // One eye only: the other goes on sleeping
        head.piece(stroke: white, width: 3.5) { $0.arc(17, -10, 8.5, 20, 140) }
        shut.shape.fillColor = nil
        shut.shape.strokeColor = white.cgColor
        shut.shape.lineWidth = 3.5
        shut.draw { $0.arc(-17, -10, 8.5, 20, 140) }
        open.shape.fillColor = paint.fill.cgColor
        pupil.shape.fillColor = paint.ground.cgColor
        for shape in [shut, open, pupil] { head.addSubview(shape) }
        head.addSubview(snore)
        snore.disc(0, 0, 25, paint.ink.withAlphaComponent(0.25), stroke: paint.ink, width: 3)
    }

    func live(_ dt: Double, isSnoring: Bool, isLooking: Bool, hasMoved: Bool, at mouse: CGFloat, isCalm: Bool) {
        clock += dt
        twitch += dt
        eye = eye.towards(isLooking ? 1 : 0, 18, dt)
        turned = turned.towards(hasMoved ? 1 : 0, 3, dt)
        let breathes = CGFloat(1 - cos(clock * 2 * .pi / 3.2)) / 2
        // A bubble at its nose, as large as it breathes; none when it holds its breath
        bubble = isSnoring && !isLooking ? bubble.towards(0.3 + 0.7 * breathes, 5, dt) : bubble.towards(0, 30, dt)
        let up = 1 + (isSnoring && !isCalm ? breathes : 0.3) * (0.05 + 0.03 * turned), sway = isCalm ? 0 : CGFloat(sin(clock * 1.1)) * 3
        tail.draw { $0.move(to: CGPoint(x: 112, y: -14)); $0.bend(150, -4, 168, -10, 166, -36 - sway) }
        tip.draw { $0.line(167, -25 - sway * 0.6, 166, -37 - sway) }
        bend(behind[0], (112, -50 * up), (150, -76 * up), (148 + sway, -112 * up))
        bend(behind[1], (-22, -96 * up), (-34, -128 * up), (-14 + sway, -138 * up))
        trunk.transform = .init(scaleX: 1, y: up)
        bend(front[0], (70, -74 * up), (92, -116 * up), (74 - sway, -140 * up))
        bend(front[1], (-64, -84 * up), (-74, -118 * up), (-52 - sway, -126 * up))
        // Later in its sleep, a paw hangs over the edge
        bend(front[2], (34, -34), (40, -14 + 10 * turned), (36 + sway * 0.6, -16 + 46 * turned))
        for view in [front[2].outline, front[2].fur, front[2].paw] { view.isHidden = turned < 0.02 }
        flicking?.transform = .init(rotationAngle: twitch < 0.7 ? CGFloat(sin(twitch * 26) * 0.28 * (1 - twitch / 0.7)) : 0)
        shut.isHidden = eye > 0.15
        open.isHidden = !shut.isHidden
        pupil.isHidden = open.isHidden
        let to: CGFloat = mouse < 0 ? 5 : -5
        open.draw { $0.disc(-18, -8, 12, 12 * eye) }
        pupil.draw { $0.disc(-18 + to, -8, 3.5, 9.5 * eye) }
        let size = bubble * (17 + 8 * turned)
        snore.isHidden = bubble < 0.03
        snore.center = CGPoint(x: -8 - size * 0.8, y: 8 + size * 0.8)
        snore.transform = .init(scaleX: max(0.01, size / 25), y: max(0.01, size / 25))
    }
}
