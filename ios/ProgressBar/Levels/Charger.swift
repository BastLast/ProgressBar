import UIKit

/// Plug the phone in, then unplug it. The bar is a battery, at the end of the cable of a plug that is looking for its
/// socket. Once in, it only fills a half: the plug pulls to get out, and the other half waits.
final class Charger: Level {
    override var whenLeft: WhenLeft { .burns }
    /// A charger, with its cable.
    override var needsAnObject: Bool { true }
    /// Nothing harder there: a charger is told late, and is no toy. Only the time to fetch one.
    override var fuse: Double { 120 }

    private struct Spark { let view: Shape; var at: CGPoint, speed: CGPoint, age: CGFloat = 0 }

    /// From the socket to the plug that looks for it, and from the front of the plug to its cable.
    private static let apart: CGFloat = 92, long: CGFloat = 66, holes: [CGFloat] = [-17, 17]
    private var scene: Scenery!, cable: Shape!, call: Shape!, plug: UIView!, prongs: UIView!
    private var drops: [Shape] = [], sparks: [Spark] = []
    private var isIn = false
    /// From 0, out of the socket, to 1, in it; and how far a finger pulls the plug.
    private var inside: CGFloat = 0, pulled: CGFloat = 0, held: CGFloat?, current: CGFloat = 0, age: CGFloat = 0
    private var middle: CGFloat { scene.low / 2 + 4 }
    private var face: CGFloat { scene.reach * 0.42 }
    private var start: CGPoint { CGPoint(x: -scene.reach * 0.78, y: 17) }

    override func build() {
        scene = Scenery(self)
        cable = scene.piece(stroke: scene.shade(0.42), width: 9) { _ in }
        scene.box(start.x - 11, start.y - 2, start.x + 11, start.y + 16, round: 4, scene.shade(0.55))
        for _ in 0..<5 { drops.append(scene.disc(0, 0, 5.5, paint.fill)) }
        drawBattery()
        drawSocket()
        drawPlug()
        game.sensors.watchBattery(true)
        live(0)
    }

    /// Around the bar; its empty half calls once the other one is full.
    private func drawBattery() {
        let far = scene.reach + 9
        scene.box(far, -9, far + 13, 9, round: 5, scene.shade(0.55))
        scene.box(-far, -17, far, 17, round: 15, paint.ground, stroke: scene.shade(0.55), width: 4)
        call = scene.piece(stroke: paint.fill, width: 4.5) { path in
            path.move(to: CGPoint(x: 4, y: -17))
            path.addLine(to: CGPoint(x: far - 15, y: -17))
            path.addQuadCurve(to: CGPoint(x: far, y: 0), controlPoint: CGPoint(x: far, y: -17))
            path.addQuadCurve(to: CGPoint(x: far - 15, y: 17), controlPoint: CGPoint(x: far, y: 17))
            path.addLine(to: CGPoint(x: 4, y: 17))
        }
    }

    /// On the corner of a wall, seen from its side and a little in front.
    private func drawSocket() {
        let box = scene.group(face, middle), high = 34 - middle
        box.box(-6, high, 74, scene.low - middle, scene.shade(0.17))
        box.box(74, high, scene.right - face + 4, scene.low - middle, scene.shade(0.1))
        // A round plate: its edge, then its face
        func plate(_ x: CGFloat, _ deep: CGFloat, _ wide: CGFloat, _ high: CGFloat, _ edge: CGFloat, _ front: CGFloat) {
            box.oval(x + deep - wide, -high, x + deep + wide, high, scene.shade(edge))
            box.box(x, -high, x + deep, high, scene.shade(edge))
            box.oval(x - wide, -high, x + wide, high, scene.shade(front))
        }
        plate(30, 8, 27, 84, 0.36, 0.5)
        plate(0, 24, 22, 62, 0.62, 0.85)
        box.oval(-17, -50, 17, 50, scene.shade(0.3))
        box.oval(-11, -44, 17, 44, scene.shade(0.18))
        for hole in Charger.holes { box.oval(-2, hole - 7, 8, hole + 7, paint.ground) }
    }

    private func drawPlug() {
        prongs = scene.window(-scene.right, 0, face + 3, scene.low).group()
        for hole in Charger.holes {
            prongs.line(0, hole, 44, hole, scene.shade(0.8), 9)
            prongs.line(0, hole, 20, hole, scene.shade(0.3), 9)
        }
        plug = scene.group()
        let long = Charger.long
        // What keeps the cable from breaking
        for ring in 0..<4 {
            let x = -long - 4 - CGFloat(ring) * 6, high = 11 - CGFloat(ring) * 1.5
            plug.line(x, -high, x, high, scene.shade(0.6), 4)
        }
        func outline(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: 0, y: -40))
            path.addCurve(to: CGPoint(x: -long, y: -16), controlPoint1: CGPoint(x: -34, y: -40), controlPoint2: CGPoint(x: -44, y: -20))
            path.addLine(to: CGPoint(x: -long, y: 16))
            path.addCurve(to: CGPoint(x: 0, y: 40), controlPoint1: CGPoint(x: -44, y: 20), controlPoint2: CGPoint(x: -34, y: 40))
            path.close()
        }
        plug.piece(stroke: paint.ground, width: 7, outline)
        plug.oval(-14, -40, 14, 40, stroke: paint.ground, width: 7)
        plug.piece(fill: paint.fill, outline)
        plug.oval(-14, -40, 14, 40, paint.fill)
        plug.oval(-9, -33, 11, 33, stroke: paint.onFill.withAlphaComponent(0.3), width: 3)
        let bolt = plug.group(-32, 0)
        bolt.facet(paint.onFill, (4, -17), (-9, 3), (-1, 3), (-5, 17), (9, -4), (1, -4))
        bolt.transform = CGAffineTransform(rotationAngle: 0.14)
    }

    /// Where the front of the plug is.
    private var front: CGFloat {
        let search = 9 - 9 * cos(age * 4.5)
        // Two tugs, then a rest
        let tug = age.truncatingRemainder(dividingBy: 2.7) < 1.8 ? max(0, sin(age * 7)) * 9 : 0
        return face - (Charger.apart - search) * (1 - inside) - tug * inside + pulled * (1 - 0.7 * inside)
    }

    override func down(_ p: CGPoint) {
        let at = scene.toStage(p)
        if (front - 130...front + 50).contains(at.x) && abs(at.y - middle) < 60 { held = at.x - pulled }
    }

    /// It follows the finger less and less: this is not the one to plug in.
    override func move(_ p: CGPoint) {
        guard let held else { return }
        let far = scene.toStage(p).x - held
        pulled = far > 0 ? 26 * (1 - exp(-far / 40)) : -60 * (1 - exp(far / 90))
    }

    override func up(_ p: CGPoint) { held = nil }

    override func tick(_ dt: Double) {
        if game.sensors.isPlugged { filled = 50 } else if filled == 50 { filled = 100 }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    override func closed() { super.closed(); game.sensors.watchBattery(false) }

    private func live(_ dt: CGFloat) {
        age += dt
        if isIn != (filled == 50) { isIn.toggle(); spark() }
        inside = inside.towards(isIn ? 1 : 0, 16, dt)
        if held == nil { pulled = pulled.towards(0, 9, dt) }
        current = (current + dt * 0.55).truncatingRemainder(dividingBy: 1)
        let front = front, a = start, d = CGPoint(x: front - Charger.long - 22, y: middle)
        let b = CGPoint(x: a.x - 30, y: scene.low + 60), c = CGPoint(x: d.x - 130, y: middle + 24)
        plug.at(front, middle)
        prongs.at(front, middle)
        cable.draw { $0.move(to: a); $0.addCurve(to: d, controlPoint1: b, controlPoint2: c) }
        // What the socket gives
        for (index, drop) in drops.enumerated() {
            let t = 1 - (current + CGFloat(index) / 5).truncatingRemainder(dividingBy: 1), s = 1 - t
            func bend(_ part: KeyPath<CGPoint, CGFloat>) -> CGFloat {
                let near = s * s * s * a[keyPath: part] + 3 * s * s * t * b[keyPath: part]
                return near + 3 * s * t * t * c[keyPath: part] + t * t * t * d[keyPath: part]
            }
            drop.isHidden = inside < 0.5
            drop.at(bend(\.x), bend(\.y))
        }
        call.alpha = isIn ? 0.5 - 0.5 * cos(age * 7) : 0
        for index in sparks.indices {
            sparks[index].age += dt
            sparks[index].speed.y += 620 * dt
            sparks[index].at = sparks[index].at + CGPoint(x: sparks[index].speed.x * dt, y: sparks[index].speed.y * dt)
            let one = sparks[index], left = max(0, 1 - one.age / 0.45)
            one.view.shape.lineWidth = 1 + 3 * left
            one.view.draw { $0.move(to: one.at); $0.addLine(to: CGPoint(x: one.at.x - one.speed.x * 0.05 * left, y: one.at.y - one.speed.y * 0.05 * left)) }
            if left == 0 { one.view.removeFromSuperview() }
        }
        sparks.removeAll { $0.age >= 0.45 }
    }

    private func spark() {
        for _ in 0..<12 {
            let turn = CGFloat.random(in: -1...1)
            sparks.append(Spark(view: scene.piece(stroke: paint.fill, width: 4) { _ in }, at: CGPoint(x: face - 4, y: middle + turn * 30), speed: CGPoint(x: -.random(in: 60...300), y: turn * 260 - 60)))
        }
    }
}
