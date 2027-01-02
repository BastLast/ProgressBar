import UIKit

/// Keep the phone perfectly flat: the bubble of a spirit level has to stay in its ring. It goes every way the phone leans,
/// and the two small vials tell one way each.
///
/// HARDCORE: the ring does not stay in the middle either: it wanders, and the phone has to lean along.
final class SpiritLevel: Level {
    /// How far the phone has to lean for the bubble to be in the ring, in g: not at all, but in the hard version.
    var aim: CGPoint {
        guard isHard else { return .zero }
        // Some five degrees
        let far = 0.085 * min(1, age / 2)
        return CGPoint(x: cos(age * 0.5) * far, y: sin(age * 0.8) * far)
    }
    override var fuse: Double { 40 }

    private static let glass: CGFloat = 80, bubble: CGFloat = 20, ring: CGFloat = 28
    private var isFlat = false
    override var usesMotion: Bool { true }

    private var scene: Scenery!, inside: UIView!, bubble: UIView!, ring: Shape!
    private var ripples: [Shape] = [], small: [Shape] = [], vials: [UIView] = []
    /// Where the bubble is in its glass, how fast it goes, and how it was last disturbed.
    private var spot = CGPoint.zero, speed = CGPoint.zero, rippled = CGPoint.zero
    private var stir: CGFloat = 0, calm: CGFloat = 0, ripple: CGFloat = 1, age: CGFloat = 0
    private var low: CGFloat { scene.low - 14 }
    private var middle: CGFloat { (low + 18) / 2 }
    /// The liquid, whatever is behind it.
    private var liquid: UIColor { paint.fill.over(paint.ground, 0.34) }

    override func build() {
        scene = Scenery(self)
        drawBody()
        vials = [drawVial(-scene.reach * 0.6, long: 62), drawVial(scene.reach * 0.6, long: 50, isUpright: true)]
        drawGlass()
        live(0)
    }

    private func drawBody() {
        let far = scene.reach + 26
        // Its ends are of brass
        scene.box(-far, -28, far, low, round: 16, paint.fill)
        scene.box(-far + 15, -28, far - 15, low, paint.ground)
        scene.box(-far + 19, -28, far - 19, low, scene.shade(0.2))
        scene.box(-far + 19, low - 20, far - 19, low - 17, paint.ground.withAlphaComponent(0.5))
        for mark in 0...40 {
            let x = (CGFloat(mark) - 20) / 20 * (scene.reach - 14)
            scene.line(x, low - 2, x, low - (mark % 5 == 0 ? 13 : 8), scene.shade(0.5), 2)
        }
        scene.box(-scene.reach - 5, -13, scene.reach + 5, 13, round: 13, paint.ground)
    }

    /// A window cut in the metal, and a tube across it, lying or upright.
    private func drawVial(_ x: CGFloat, long: CGFloat, isUpright: Bool = false) -> UIView {
        let box = scene.group(x, middle - 4)
        box.box(-76, -50, 76, 50, round: 50, paint.ground, stroke: scene.shade(0.34), width: 3)
        let tube = box.group()
        tube.box(-long, -14, long, 14, round: 8, scene.shade(0.6))
        tube.box(-long + 7, -14, long - 7, 14, round: 4, liquid)
        let bubble = tube.oval(-14, -8, 14, 9, paint.fill)
        for side in [-18, 18] as [CGFloat] { tube.line(side, -12, side, 12, paint.ink, 2.5) }
        tube.line(-long + 14, -9, long - 14, -9, paint.ink.withAlphaComponent(0.25), 2.5)
        if isUpright { tube.transform = CGAffineTransform(rotationAngle: .pi / 2) }
        return bubble
    }

    private func drawGlass() {
        let size = SpiritLevel.glass, box = scene.group(0, middle), shine = paint.ink.withAlphaComponent(0.45)
        box.disc(0, 0, size + 17, paint.ground)
        box.disc(0, 0, size + 13, paint.fill)
        box.disc(0, 0, size + 4, paint.onFill)
        for screw in [60, 180, 300] as [CGFloat] { box.disc((size + 8.5) * sin(screw * .pi / 180), -(size + 8.5) * cos(screw * .pi / 180), 2.6, paint.onFill) }
        inside = box.window(-size, -size, size, size, round: size)
        inside.backgroundColor = liquid
        for _ in 0..<2 { ripples.append(inside.disc(0, 0, 100, stroke: paint.ink, width: 3)) }
        for index in 1...3 { small.append(inside.disc(0, 0, 5 - CGFloat(index), paint.fill.withAlphaComponent(0.7))) }
        bubble = inside.group()
        bubble.disc(0, 0, SpiritLevel.bubble, paint.fill)
        bubble.arc(SpiritLevel.bubble - 5, from: 190, over: 70, paint.onFill.withAlphaComponent(0.55), 3.5)
        // The ring it has to stay in, and the cross of the workshop
        ring = box.disc(0, 0, SpiritLevel.ring, stroke: paint.ink, width: 3)
        for (x, y) in [(0, -1), (1, 0), (0, 1), (-1, 0)] as [(CGFloat, CGFloat)] {
            let from = SpiritLevel.ring + 9, to = size - 6
            box.line(x * from, y * from, x * to, y * to, paint.ink.withAlphaComponent(0.3), 2)
        }
        box.arc(size - 8, from: 200, over: 48, shine, 5)
        box.arc(size - 8, from: 257, over: 7, shine, 5)
    }

    override func down(_ p: CGPoint) {
        let at = scene.toStage(p) - CGPoint(x: 0, y: middle)
        guard hypot(at.x, at.y) < SpiritLevel.glass + 14 else { return }
        stir = 1
        (ripple, rippled) = (0, at)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        // Some three degrees, which bring the bubble to the edge of its ring. Beyond, it goes away faster, as far as its glass lets it
        let flat = 0.05, edge = 8.0, room = Double(SpiritLevel.glass - SpiritLevel.bubble - 3), aim = aim
        // In the hard version, where the ring is never flat, all its glass goes by the same scale
        func place(_ x: Double, _ y: Double) -> CGPoint {
            let lean = hypot(x, y), far = lean > 0 ? min(room, isHard ? lean * 400 : lean < flat ? lean / flat * edge : edge + (lean - flat) * 600) / lean : 0
            return CGPoint(x: x * far, y: -y * far)
        }
        if isHard { ring.center = place(aim.x, aim.y) }
        let wasFlat = isFlat
        isFlat = motion.up.z > 0 && hypot(motion.up.x - aim.x, motion.up.y - aim.y) < flat
        if isFlat && !wasFlat { (ripple, rippled) = (0, .zero) }
        // A bubble goes up
        let to = place(motion.up.x, motion.up.y)
        speed = CGPoint(x: speed.x.towards((to.x - spot.x) / CGFloat(max(dt, 0.005)), 12, CGFloat(dt)), y: speed.y.towards((to.y - spot.y) / CGFloat(max(dt, 0.005)), 12, CGFloat(dt)))
        spot = to
        for (vial, lean) in zip(vials, [motion.up.x, -motion.up.y]) { vial.center.x = (CGFloat(lean) * SpiritLevel.glass / 0.18).clamped(-26, 26) }
    }

    override func tick(_ dt: Double) {
        filled += dt * (isFlat ? hard(40, 20) : hard(-100, -25))
        live(CGFloat(dt))
        // Won: a last wave, wider than the others
        if isWon { (ripple, rippled, calm) = (0, .zero, 2) }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        stir *= exp(-3.5 * dt)
        calm = calm.towards(isWon ? 3 : isFlat ? 1 : 0, 9, dt)
        ripple = min(1, ripple + dt * 1.7)
        // Longer the faster it goes
        let way = atan2(speed.y, speed.x), breath = 0.02 * sin(age * 2.6)
        let pace = min(0.3, hypot(speed.x, speed.y) / 900) + sin(age * 22) * stir * 0.14
        bubble.center = spot
        bubble.transform = CGAffineTransform(rotationAngle: way).scaledBy(x: 1 + pace + breath, y: 1 - pace * 0.7 - breath).rotated(by: -way)
        for (index, one) in small.enumerated() {
            let index = CGFloat(index + 1), late = (1 + index * 1.6) * 0.03
            one.at(spot.x - speed.x * late + sin(age * 3 + index * 2) * 3, spot.y - speed.y * late + sin(index * 4) * 9)
        }
        for (index, one) in ripples.enumerated() {
            let wide = max(0.001, (ripple - CGFloat(index) * 0.22) * 1.1)
            one.at(rippled.x, rippled.y).transform = CGAffineTransform(scaleX: wide, y: wide)
            one.shape.lineWidth = 3 / max(0.1, wide)
            one.alpha = 0.5 * (1 - ripple)
        }
        let beat = 1 + calm * 0.05 * sin(age * 9)
        ring.transform = CGAffineTransform(scaleX: beat, y: beat)
        ring.alpha = 0.75 + 0.25 * calm
        ring.shape.lineWidth = 3 + calm * 1.5
    }
}
