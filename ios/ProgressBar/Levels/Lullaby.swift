import UIKit

/// The bar has to fall asleep: rock it slowly, from one side to the other, and never shake it.
final class Lullaby: Level {
    private var side = 0, turnedAt = 0.0, awake = 0.0
    private let cradle = UIView()
    private var eyes: [(pupil: Shape, lid: Shape, lashes: [Shape])] = []
    /// How open the eyes are, from 0 to 1.
    private var open: CGFloat = 0.5
    private var tilt = 0.0
    override var usesMotion: Bool { true }

    override func build() {
        for side in [-1, 1] as [CGFloat] { addEye(number.bounds.midX + side * 27, number.bounds.midY - 28) }
        look()
        drawCradle()
        cradle.transform = .init(scaleX: 1.2, y: 1.2)
        add(cradle, W / 2, below + 66)
        // It rolls on its curved foot, which is part of a circle
        idle(cradle) {
            let lean = CGFloat(sin($0 * 2 * .pi / 2.6)) * 0.19, radius: CGFloat = 150 * 1.2
            return .init(translationX: lean * radius, y: -radius).rotated(by: lean).translatedBy(x: 0, y: radius).scaledBy(x: 1.2, y: 1.2)
        }
    }

    /// The eyes belong to the number, over the top of its digits.
    private func addEye(_ x: CGFloat, _ y: CGFloat) {
        let white = Shape(fill: paint.ground), pupil = Shape(fill: paint.ink), lid = Shape(stroke: paint.ink, width: 3)
        white.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -22, y: -22, width: 44, height: 44))) }
        // Edged with the ground, to stand out from the digits
        let lashes = [Shape(stroke: paint.ground, width: 8), Shape(stroke: paint.ink, width: 2.5)]
        for lash in lashes {
            lash.draw { path in
                for side in [-1, 0, 1] as [CGFloat] {
                    path.move(to: CGPoint(x: side * 7, y: side == 0 ? 18 : 16.5))
                    path.addLine(to: CGPoint(x: side * 11, y: side == 0 ? 26 : 24))
                }
            }
        }
        for view in lashes + [pupil, lid] { white.addSubview(view) }
        number.addSubview(white.at(x, y))
        eyes.append((pupil, lid, lashes))
    }

    /// Its origin is where its foot touches the floor.
    private func drawCradle() {
        let foot = Shape(stroke: paint.ink, width: 4), hood = Shape(fill: paint.ground, stroke: paint.ink, width: 4)
        let basket = Shape(fill: paint.fill), hem = Shape(stroke: paint.ground, width: 3)
        foot.draw { path in
            path.append(UIBezierPath(arcCenter: CGPoint(x: 0, y: -150), radius: 150, startAngle: 64 * .pi / 180, endAngle: 116 * .pi / 180, clockwise: true))
            for side in [-1, 1] as [CGFloat] {
                path.move(to: CGPoint(x: side * 34, y: -34))
                path.addLine(to: CGPoint(x: side * 42, y: -7))
            }
        }
        hood.draw { path in
            path.move(to: CGPoint(x: -60, y: -66))
            path.addCurve(to: CGPoint(x: -8, y: -66), controlPoint1: CGPoint(x: -66, y: -112), controlPoint2: CGPoint(x: -18, y: -116))
            path.close()
        }
        basket.draw { path in
            path.move(to: CGPoint(x: -62, y: -66))
            path.addLine(to: CGPoint(x: 62, y: -66))
            path.addCurve(to: CGPoint(x: 0, y: -18), controlPoint1: CGPoint(x: 58, y: -18), controlPoint2: CGPoint(x: 34, y: -18))
            path.addCurve(to: CGPoint(x: -62, y: -66), controlPoint1: CGPoint(x: -34, y: -18), controlPoint2: CGPoint(x: -58, y: -18))
            path.close()
        }
        hem.draw { path in
            path.move(to: CGPoint(x: -40, y: -52))
            path.addLine(to: CGPoint(x: 40, y: -52))
        }
        for view in [foot, hood, basket, hem] { cradle.addSubview(view) }
    }

    /// The lids are as low as it is sleepy; shut, they show their lashes.
    private func look() {
        let radius: CGFloat = 18, height = radius * (1 - 2 * open), half = max(0, radius * radius - height * height).squareRoot()
        for eye in eyes {
            // What the lid leaves of the pupil
            let cut = asin(((height - 3) / 8).clamped(-1, 1))
            eye.pupil.draw { path in
                path.append(UIBezierPath(arcCenter: CGPoint(x: 0, y: 3), radius: 8, startAngle: cut, endAngle: .pi - cut, clockwise: true))
                path.close()
            }
            eye.pupil.isHidden = height >= 11
            eye.lid.draw { path in
                path.append(UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)))
                if self.open < 0.95 {
                    path.move(to: CGPoint(x: -half, y: height))
                    path.addLine(to: CGPoint(x: half, y: height))
                }
            }
            for lash in eye.lashes { lash.isHidden = open >= 0.12 }
        }
    }

    /// Half shut at first, lower at each swing, wide open once shaken.
    override func tick(_ dt: Double) {
        awake = max(0, awake - dt)
        let goal = awake > 0 ? 1 : 0.5 * CGFloat(1 - filled / 100)
        open += (goal - open) * min(1, CGFloat(dt) * (goal > open ? 20 : 4))
        look()
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let strength = (motion.force * motion.force).sum().squareRoot()
        if strength > 1.6 || strength < 0.4 {
            if awake <= 0 { filled -= 33; shake() }
            awake = 1.5
            side = 0
            return
        }
        tilt += (motion.up.x - tilt) * min(1, dt * 10)
        // At least ten degrees each way
        let now = tilt > 0.16 ? 1 : tilt < -0.16 ? -1 : side
        guard now != side else { return }
        let lasted = time - turnedAt
        if side != 0 && awake <= 0 && lasted > 0.45 && lasted < 3.5 { filled += 17; tap() }
        side = now
        turnedAt = time
    }
}
