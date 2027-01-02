import UIKit

/// A cat sleeps on the bar. One does not move a cat, one makes it want to come: wiggle a finger further away.
///
/// HARDCORE: it is soon bored, and then goes back to its bar, which takes its time: keep it busy.
final class SleepingCat: Level {
    private lazy var cat = Cat(paint)
    private let light = Shape()
    private var at = CGPoint.zero, finger: CGPoint?
    private var awake = 0.0, wiggled: CGFloat = 0, to: CGFloat = 1, leap: CGFloat = 0
    /// Whether the finger began on it, seconds it still purrs, how loud, and when it was last felt in the hand.
    private var isStroked = false, purring = 0.0, loudness = 0.0, felt = 0.0
    /// From the purr of a sleepy cat, 0, to that of one about to roll over, 1.
    private var stirred = 0.0
    /// Seconds it purred, which is all that counts, and since it rolled over, if it does.
    private(set) var stroked = 0.0, rolled: Double?
    private let throb = UIImpactFeedbackGenerator(style: .soft)
    /// Seconds of purring it takes, and those it purrs without a finger.
    private static let enough = 3.0, lingers = 0.35
    override var fuse: Double { 45 }
    private var bed: CGPoint { CGPoint(x: W / 2, y: line - 5 - shift) }
    /// In the hard version, nothing is as good as its bar.
    private var isGoingHome: Bool { isHard && awake <= 0 && at.distance(to: bed) > 6 }
    private var line: CGFloat { H - 84 }
    /// From its middle to its paws.
    private let shift: CGFloat = 34

    override func build() {
        bar.center.y = line
        at = bed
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
        isStroked = isNearCat(p)
    }

    private func isOnCat(_ p: CGPoint, around: CGFloat = 0) -> Bool {
        abs(p.x - at.x) < 116 + around && p.y > at.y - 68 - around && p.y < at.y + shift + 14 + around
    }

    /// A stroke may go a little beyond its body.
    private func isNearCat(_ p: CGPoint) -> Bool { isOnCat(p, around: 30) }

    override func move(_ p: CGPoint) {
        guard let before = finger else { return }
        finger = p
        if isStroked && isNearCat(p) { wiggled = 0; return }
        wiggled += p.distance(to: before)
        if wiggled > 90 && !isOnCat(p) { awake = hard(1.4, 0.7); isStroked = false }
    }

    override func up(_ p: CGPoint) { finger = nil; wiggled = 0; isStroked = false }

    override func closed() { super.closed(); for noise in [.purr, .purrActive] as [Sounds.Noise] { Sounds.shared.loop(noise, share: 0) } }

    /// A finger on it is enough, even still; it goes on for an instant without. As long as it purrs, it counts.
    private func purr(_ dt: Double) {
        if awake > 0 || cat.up > 0 { purring = 0 }
        else if isStroked, let finger, isNearCat(finger) { purring = SleepingCat.lingers }
        else { purring = max(0, purring - dt) }
        if let since = rolled { rolled = since + dt < Cat.onItsBack && awake <= 0 ? since + dt : nil }
        if purring > 0 && rolled == nil {
            stroked += dt
            if stroked >= SleepingCat.enough { rollOver() }
        }
        let share = min(1, stroked / SleepingCat.enough), strength = rolled == nil ? share : 1
        cat.pleased += (CGFloat(purring > 0 ? share : 0) - cat.pleased) * CGFloat(1 - exp(-dt * (purring > 0 ? 8 : 2)))
        if purring > 0 { loudness += (0.7 + 0.3 * strength - loudness) * (1 - exp(-dt * 7)) } else { loudness = max(0, loudness - dt / 0.4) }
        let along = ((share - 0.6) / 0.3).clamped(0, 1), stirs = rolled == nil ? along * along * (3 - 2 * along) : 1
        stirred += (stirs - stirred) * (1 - exp(-dt * 8))
        // As strong in the middle as at either end
        for (noise, part) in [(.purr, cos(stirred * .pi / 2)), (.purrActive, sin(stirred * .pi / 2))] as [(Sounds.Noise, Double)] {
            Sounds.shared.loop(noise, share: part > 0.02 ? Float(loudness * part) : 0)
        }
        // In the hand too, it beats faster and stronger
        if purring > 0 && time - felt > 0.13 - 0.06 * strength { felt = time; throb.impactOccurred(intensity: CGFloat(0.4 + 0.6 * strength)) }
    }

    /// It could be stroked again, and would do it again.
    private func rollOver() {
        rolled = 0
        stroked = 0
        tap(.heavy)
        earn(.purr)
        // There and then: the next screen may be far
        game.achievements.send()
    }

    override func tick(_ dt: Double) {
        awake -= dt
        purr(dt)
        light.isHidden = finger == nil || isStroked
        cat.up = (cat.up + CGFloat(awake > 0 || isGoingHome ? dt : -dt) / 0.45).clamped(0, 1)
        var speed: CGFloat = 0
        if let finger { light.center = finger }
        if let goal = isGoingHome ? bed : finger {
            let way = CGPoint(x: goal.x - at.x, y: goal.y - at.y), far = hypot(way.x, way.y)
            // It gets up first, and stops with its nose on the light, not its belly
            if (awake > 0 && hypot(way.x / 2.2, way.y) > 44 || isGoingHome) && cat.up == 1 {
                speed = min(340, 110 + far * 1.6)
                let step = min(far, speed * CGFloat(dt))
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
        filled += dt * (isOnBar ? -60 : hard(75, 17))
        lay()
    }

    private var isOnBar: Bool { abs(at.y + shift - line) < 48 }

    private func lay() {
        cat.time = CGFloat(time)
        cat.isAwake = awake > 0 || isGoingHome
        cat.isPurring = purring > 0
        cat.rolled = rolled.map { CGFloat($0) }
        cat.leap = sin(leap.truncatingRemainder(dividingBy: 1) * .pi) * 34
        cat.hasShadow = !isOnBar
        cat.target = finger.map { CGPoint(x: $0.x - at.x, y: $0.y - at.y - shift) }
        cat.stand(at: CGPoint(x: at.x, y: at.y + shift))
    }
}
