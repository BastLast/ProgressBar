import UIKit

/// A cat sleeps on the bar. One does not move a cat, one makes it want to come: wiggle a finger further away.
final class SleepingCat: Level {
    private lazy var cat = Cat(paint)
    private let light = Shape()
    private var at = CGPoint.zero, finger: CGPoint?
    private var awake = 0.0, wiggled: CGFloat = 0, purr = 0.0, to: CGFloat = 1, leap: CGFloat = 0
    /// Seconds it was stroked while asleep, and since the finger last moved on it.
    private var stroked = 0.0, stroking = 1.0
    private var line: CGFloat { H - 84 }
    /// From its middle to its paws.
    private let shift: CGFloat = 34

    override func build() {
        bar.center.y = line
        at = CGPoint(x: W / 2, y: line - 5 - shift)
        addSubview(cat)
        light.shape.fillColor = paint.fill.cgColor
        light.shape.strokeColor = paint.fill.withAlphaComponent(0.25).cgColor
        light.shape.lineWidth = 16
        light.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -8, y: -8, width: 16, height: 16))) }
        light.isUserInteractionEnabled = false
        light.isHidden = true
        addSubview(light)
        lay()
    }

    override func down(_ p: CGPoint) {
        finger = p
        wiggled = 0
        // Pushed, it does not move: it purrs
        if isOnCat(p) { tap(.soft) }
    }

    private func isOnCat(_ p: CGPoint) -> Bool { abs(p.x - at.x) < 116 && p.y > at.y - 68 && p.y < at.y + shift + 14 }

    override func move(_ p: CGPoint) {
        guard let before = finger else { return }
        finger = p
        wiggled += p.distance(to: before)
        if wiggled > 90 && !isOnCat(p) { awake = 1.4 }
        if isOnCat(p) && awake <= 0 { stroking = 0 }
        if isOnCat(p) && awake <= 0 && time - purr > 0.12 { purr = time; tap(.soft) }
    }

    override func up(_ p: CGPoint) { finger = nil; wiggled = 0 }

    override func tick(_ dt: Double) {
        awake -= dt
        stroking += dt
        if stroking < 0.3 && finger != nil && awake <= 0 && stroked < 5 {
            stroked += dt
            Sounds.shared.play(.purr)
            if stroked >= 5 { game.achievements.earn(.purr) }
        }
        light.isHidden = finger == nil
        cat.up = (cat.up + CGFloat(awake > 0 ? dt : -dt) / 0.45).clamped(0, 1)
        var speed: CGFloat = 0
        if let finger {
            light.center = finger
            let way = CGPoint(x: finger.x - at.x, y: finger.y - at.y), far = hypot(way.x, way.y)
            // It gets up first, and stops with its nose on the light, not its belly
            if awake > 0 && cat.up == 1 && hypot(way.x / 2.2, way.y) > 44 {
                speed = min(340, 110 + far * 1.6)
                let step = speed * CGFloat(dt)
                at = CGPoint(x: (at.x + way.x / far * step).clamped(100, W - 100), y: (at.y + way.y / far * step).clamped(112, H - 48))
                if abs(way.x) > 24 { to = way.x > 0 ? 1 : -1 }
                // Up and down it leaps rather than walks
                leap += CGFloat(dt) * 2.2 * abs(way.y) / far
            }
        }
        let bound = leap.truncatingRemainder(dividingBy: 1)
        if speed == 0 { leap = bound > 0.06 && bound < 0.94 ? leap + CGFloat(dt) * 3 : 0 }
        let soon = CGFloat(1 - exp(-dt * 12))
        cat.face += (to - cat.face) * soon
        cat.hurry += (speed / 340 - cat.hurry) * soon
        cat.walked += speed * CGFloat(dt)
        // Heavy as it is, the bar only fills once it is off
        filled += dt * (isOnBar ? -60 : 75)
        lay()
    }

    private var isOnBar: Bool { abs(at.y + shift - line) < 48 }

    private func lay() {
        cat.time = CGFloat(time)
        cat.isAwake = awake > 0
        cat.isPurring = awake <= 0 && stroking < 0.6 && time > 0.6
        cat.leap = sin(leap.truncatingRemainder(dividingBy: 1) * .pi) * 34
        cat.hasShadow = !isOnBar
        cat.target = finger.map { CGPoint(x: $0.x - at.x, y: $0.y - at.y - shift) }
        cat.stand(at: CGPoint(x: at.x, y: at.y + shift))
    }
}
