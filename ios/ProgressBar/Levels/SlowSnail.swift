import UIKit

/// A snail goes to the end of the bar, if it is not hurried. In the hard version it is slower still, and must never have
/// to hide: a bird comes now and then, and nothing may move then.
final class SlowSnail: Level {
    private lazy var snail = Snail(paint)
    private var x: CGFloat = 0, finger: CGFloat = 0, before: CGFloat = 0, owed: CGFloat = 0
    private var speed: CGFloat = 0, shy = 0.0
    /// Whether the finger has just taken the snail: its first move is a jump, which counts for nothing.
    private var isFresh = false
    override var fuse: Double { 50 }
    /// The bird: how often, for how long it stays, comes and leaves.
    private static let cycle = 4.6, stays = 1.4, comes = 1.0, leaves = 0.35
    private let bird = UIView(), wings = [Shape(), Shape()], shadow = Shape()
    /// Seconds before it is over the snail again; less than 0, it is.
    var safeFor: Double { SlowSnail.cycle - SlowSnail.stays - time.truncatingRemainder(dividingBy: SlowSnail.cycle) }
    /// The whole snail stays over the bar, from one end to the other.
    private var first: CGFloat { barLeft + 62 }
    private var last: CGFloat { barLeft + barWidth - 62 }

    override func build() {
        x = first
        // Lower than usual: the snail passes under the number
        bar.center.y = barY + 90
        add(snail.named("snail"), x, bar.center.y + snail.bounds.midY - Snail.line)
        if isHard { buildBird() }
        snail.onStart = { [unowned self] p in
            self.finger = p.x
            self.before = p.x
            self.owed = 0
            self.speed = 0
            self.isFresh = true
        }
        snail.onMove = { [unowned self] _, p in self.finger = p.x }
    }

    private func buildBird() {
        func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }
        shadow.shape.fillColor = paint.ink.cgColor
        shadow.draw { $0.disc(0, 0, 62, 6.5) }
        add(shadow, 0, 0)
        bird.isUserInteractionEnabled = false
        addSubview(bird)
        for wing in wings {
            wing.shape.fillColor = shade(0.4).cgColor
            bird.addSubview(wing)
        }
        bird.piece(fill: shade(0.55), stroke: paint.ground, width: 3) { $0.disc(0, 4, 13, 16) }
        for side in [-6, 6] as [CGFloat] {
            bird.piece(fill: paint.ink) { $0.disc(side, 6, 5) }
            bird.piece(fill: paint.ground) { $0.disc(side, 8, 2.4) }
        }
        bird.piece(fill: paint.fill) { $0.chain([(-5, 13), (5, 13), (0, 24)], closed: true) }
        layBird()
    }

    /// It comes from the right, stays over the snail, and goes on.
    private func layBird() {
        let near = CGFloat((1 - safeFor / SlowSnail.comes).clamped(0, 1)), gone = CGFloat(((-safeFor - SlowSnail.stays + SlowSnail.leaves) / SlowSnail.leaves).clamped(0, 1))
        let far = (1 - near) * 420 - gone * 420, line = bar.center.y - 6
        bird.isHidden = near == 0 || gone == 1
        shadow.isHidden = bird.isHidden
        bird.center = CGPoint(x: x + far, y: barY - 22 - abs(far) * 0.16)
        shadow.center = CGPoint(x: x + far, y: line)
        shadow.alpha = 0.3 * (1 - abs(far) / 420)
        let flap = CGFloat(sin(time * (safeFor < 0 ? 7 : 13))) * 16
        for (wing, side) in zip(wings, [-1, 1] as [CGFloat]) {
            wing.draw { path in
                path.move(to: CGPoint(x: side * 6, y: -4))
                path.addQuadCurve(to: CGPoint(x: side * 74, y: -6 + flap), controlPoint: CGPoint(x: side * 34, y: -26 + flap))
                path.addQuadCurve(to: CGPoint(x: side * 8, y: 9), controlPoint: CGPoint(x: side * 40, y: flap * 0.5))
                path.close()
            }
        }
    }

    /// Pushing the bar does nothing: the snail is there.
    override func down(_ p: CGPoint) { if abs(p.y - bar.center.y) < 60 { snail.hop(8, 0.3) } }

    override func tick(_ dt: Double) {
        guard dt > 0 else { return }
        // Shares of the bar, so that it is as slow on every screen
        let fastest = barWidth * hard(0.43, 0.235), crawl = barWidth * hard(0.29, 0.16),
            moved = snail.isHeld ? finger - before : 0, went = isFresh ? 0 : moved
        if moved != 0 { isFresh = false }
        before = finger
        speed += (went / CGFloat(dt) - speed) * CGFloat(1 - exp(-dt * 14))
        if snail.isHeld && speed > fastest {
            if isHard { fall() }
            if shy <= 0 {
                shake(snail)
                owed = 0
            }
            shy = 0.7
        }
        if isHard {
            layBird()
            if safeFor < 0 && speed > barWidth * 0.05 { shy = 0.7; fall() }
        }
        shy -= dt
        var walk: CGFloat = 0
        if shy > 0 || !snail.isHeld {
            // What the finger does meanwhile is lost: it does not catch up on its own
            owed = 0
        } else {
            owed = max(0, owed + went)
            walk = min(owed, crawl * CGFloat(dt))
            owed -= walk
            x = min(x + walk, last)
        }
        /// Goes towards a goal, faster when it is far.
        func near(_ value: CGFloat, _ goal: CGFloat, _ rate: Double) -> CGFloat { value + (goal - value) * CGFloat(1 - exp(-dt * rate)) }
        snail.center.x = x
        snail.time = CGFloat(time)
        snail.way = (x - first) / (last - first)
        snail.pace = near(snail.pace, walk / CGFloat(dt) / crawl, 8)
        snail.isAfraid = shy > 0
        snail.out = near(snail.out, shy > 0 ? 0 : 1, shy > 0 ? 30 : 7)
        // It stretches its horns towards who goes gently with it
        snail.horns = near(snail.horns, snail.isHeld ? 1.15 - abs(speed) / fastest : 0.6, 10)
        snail.refresh()
        filled = Double(snail.way) * 100
    }
}
