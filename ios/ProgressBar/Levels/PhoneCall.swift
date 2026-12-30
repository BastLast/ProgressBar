import UIKit

/// The phone rings, and one forgets that it is a phone: hold it to your ear.
///
/// The sensor above the screen says when an ear is there, but an iPhone may keep it asleep while a game lies on
/// its side, and an iPad has none: holding it still, upright and turned, as one does at the ear, counts too.
final class PhoneCall: Level {
    /// The end is only murmured: an ear is there.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .win ? 0.25 : 0 }

    private let handset = Shape()
    private var waves: [Shape] = []
    /// How long the handset still has to fall back, from 1 to 0.
    private var lifted = 0.0
    private var first: SIMD3<Double>?, up = SIMD3<Double>(0, 0.5, 0.87)
    private var standing: Standing?, raised = 0.0
    private var near = 0.0, upright = 0.0, ring = 0.6
    /// Where the telephone stands.
    private var ground: CGFloat { below + 46 }
    override var usesMotion: Bool { true }

    override func build() {
        waves = (0..<4).map { _ in add(Shape(stroke: paint.ink, width: 5), W / 2, ground - 58) }
        waves.forEach { $0.shape.fillColor = nil }
        add(telephone(), W / 2, ground)
        // Edged with the ground, to stand out from the telephone where both have one colour
        handset.shape.strokeColor = paint.ground.cgColor
        handset.shape.lineWidth = 10
        handset.draw(outline)
        let inside = Shape(fill: paint.fill)
        inside.draw(outline)
        handset.addSubview(inside)
        add(handset, W / 2, ground - 78)
        game.sensors.watchProximity(true)
    }

    /// An old one, with its dial. Its origin is the middle of its foot.
    private func telephone() -> UIView {
        let body = Shape(fill: paint.ink), hooks = Shape(stroke: paint.ink, width: 9), dial = Shape(fill: paint.ground), holes = Shape(fill: paint.ink)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func dot(_ path: UIBezierPath, _ centre: CGPoint, _ radius: CGFloat) {
            path.append(UIBezierPath(ovalIn: CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2)))
        }
        body.draw { path in
            path.move(to: p(-34, -66))
            path.addLine(to: p(34, -66))
            path.addCurve(to: p(72, -16), controlPoint1: p(48, -66), controlPoint2: p(50, -46))
            path.addCurve(to: p(62, 0), controlPoint1: p(80, -4), controlPoint2: p(74, 0))
            path.addLine(to: p(-62, 0))
            path.addCurve(to: p(-72, -16), controlPoint1: p(-74, 0), controlPoint2: p(-80, -4))
            path.addCurve(to: p(-34, -66), controlPoint1: p(-50, -46), controlPoint2: p(-48, -66))
            path.close()
        }
        hooks.draw { path in
            for side in [-1, 1] as [CGFloat] {
                path.move(to: p(side * 26, -66))
                path.addLine(to: p(side * 32, -76))
            }
        }
        dial.draw { dot($0, p(0, -31), 25) }
        holes.draw { path in
            dot(path, p(0, -31), 8)
            for hole in 0...8 {
                let angle = (CGFloat(hole) * 34 + 40) * .pi / 180
                dot(path, p(cos(angle) * 17, -31 + sin(angle) * 17), 3.4)
            }
        }
        for part in [hooks, dial, holes] { body.addSubview(part) }
        return body
    }

    /// The handset, around the middle of its handle.
    private func outline(_ path: UIBezierPath) {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        path.move(to: p(-88, 14))
        path.addCurve(to: p(0, -36), controlPoint1: p(-94, -34), controlPoint2: p(-46, -36))
        path.addCurve(to: p(88, 14), controlPoint1: p(46, -36), controlPoint2: p(94, -34))
        path.addQuadCurve(to: p(80, 21), controlPoint: p(87, 21))
        path.addLine(to: p(54, 21))
        path.addQuadCurve(to: p(46, 14), controlPoint: p(47, 21))
        path.addCurve(to: p(0, -8), controlPoint1: p(44, -6), controlPoint2: p(30, -8))
        path.addCurve(to: p(-46, 14), controlPoint1: p(-30, -8), controlPoint2: p(-44, -6))
        path.addQuadCurve(to: p(-54, 21), controlPoint: p(-47, 21))
        path.addLine(to: p(-80, 21))
        path.addQuadCurve(to: p(-88, 14), controlPoint: p(-87, 21))
        path.close()
    }

    /// Twice, then a silence.
    private var isRinging: Bool { let beat = time.truncatingRemainder(dividingBy: 3); return lifted == 0 && (beat < 0.6 || (beat > 0.9 && beat < 1.5)) }

    /// The handset jumps on its hooks, and the noise spreads on both sides.
    private func drawRinging() {
        let high = CGFloat(sin(lifted * .pi)), jump = isRinging ? CGFloat(abs(sin(time * 40))) * 4 : 0
        handset.transform = CGAffineTransform(translationX: high * 14, y: -high * 34 - jump).rotated(by: isRinging ? CGFloat(sin(time * 47)) * 0.087 : high * -0.24)
        for (index, wave) in waves.enumerated() {
            wave.isHidden = !isRinging
            guard isRinging else { continue }
            let away = 104 + CGFloat(index / 2) * 20 + CGFloat((time * 60).truncatingRemainder(dividingBy: 20)), start: CGFloat = index % 2 == 0 ? -0.45 : .pi - 0.45
            wave.alpha = 1 - (away - 104) / 40
            wave.draw { $0.addArc(withCenter: .zero, radius: away, startAngle: start, endAngle: start + 0.9, clockwise: true) }
        }
    }

    override func closed() { super.closed(); game.sensors.watchProximity(false) }

    override func down(_ p: CGPoint) {
        // Picked up with a finger, the handset falls back
        if lifted == 0 && abs(p.x - W / 2) < 104 && p.y > ground - 128 && p.y < ground + 14 { lifted = 1 }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        up = motion.held
        if first == nil && time > 0.5 { first = up; standing = Standing(motion) }
        raised = standing?.share(motion) ?? 0
    }

    override func tick(_ dt: Double) {
        lifted = max(0, lifted - dt / 0.7)
        drawRinging()
        ring -= dt
        if ring <= 0 && isRinging && !game.sensors.isNear { ring = 0.12; tap(.heavy) }
        guard let first else {
            if isRinging { Sounds.shared.play(.ring) }
            return
        }
        let turned = acos((first * up).sum().clamped(-1, 1)) * 180 / .pi
        // Near something and turned since it arrived: a hand on the sensor is not an ear
        near = game.sensors.isNear && turned > 35 && abs(up.z) < 0.9 ? near + dt : 0
        upright = raised > 0.6 && abs(up.z) < 0.75 && turned > 35 ? upright + dt : 0
        // Silent as soon as it is picked up
        if isRinging && turned < 20 && !game.sensors.isNear { Sounds.shared.play(.ring) }
        filled = max(near / 1.5, upright / 2.5) * 100
        if isWon { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }
}
