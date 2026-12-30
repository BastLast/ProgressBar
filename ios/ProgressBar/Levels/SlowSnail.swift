import UIKit

/// A snail goes to the end of the bar, if it is not hurried.
final class SlowSnail: Level {
    private lazy var snail = Snail(paint)
    private var x: CGFloat = 0, finger: CGFloat = 0, before: CGFloat = 0, owed: CGFloat = 0
    private var speed: CGFloat = 0, shy = 0.0
    /// The whole snail stays over the bar, from one end to the other.
    private var first: CGFloat { barLeft + 62 }
    private var last: CGFloat { barLeft + barWidth - 62 }

    override func build() {
        x = first
        // Lower than usual: the snail passes under the number
        bar.center.y = barY + 90
        add(snail.named("snail"), x, bar.center.y + snail.bounds.midY - Snail.line)
        snail.onStart = { [unowned self] p in
            self.finger = p.x
            self.before = p.x
            self.owed = 0
            self.speed = 0
        }
        snail.onMove = { [unowned self] _, p in self.finger = p.x }
    }

    /// Pushing the bar does nothing: the snail is there.
    override func down(_ p: CGPoint) { if abs(p.y - bar.center.y) < 60 { snail.hop(8, 0.3) } }

    override func tick(_ dt: Double) {
        guard dt > 0 else { return }
        // Shares of the bar, so that it is as slow on every screen
        let fastest = barWidth * 0.3, went = snail.isHeld ? finger - before : 0
        before = finger
        speed += (went / CGFloat(dt) - speed) * CGFloat(1 - exp(-dt * 17))
        if snail.isHeld && speed > fastest {
            if shy <= 0 {
                shake(snail)
                owed = 0
            }
            shy = 0.7
        }
        shy -= dt
        var walk: CGFloat = 0
        if shy > 0 || !snail.isHeld {
            // What the finger does meanwhile is lost: it does not catch up on its own
            owed = 0
        } else {
            owed = max(0, owed + went)
            walk = min(owed, barWidth * 0.29 * CGFloat(dt))
            owed -= walk
            x = min(x + walk, last)
        }
        /// Goes towards a goal, faster when it is far.
        func near(_ value: CGFloat, _ goal: CGFloat, _ rate: Double) -> CGFloat { value + (goal - value) * CGFloat(1 - exp(-dt * rate)) }
        snail.center.x = x
        snail.time = CGFloat(time)
        snail.way = (x - first) / (last - first)
        snail.pace = near(snail.pace, walk / CGFloat(dt) / (barWidth * 0.29), 8)
        snail.isAfraid = shy > 0
        snail.out = near(snail.out, shy > 0 ? 0 : 1, shy > 0 ? 30 : 7)
        // It stretches its horns towards who goes gently with it
        snail.horns = near(snail.horns, snail.isHeld ? 1.15 - abs(speed) / fastest : 0.6, 10)
        snail.refresh()
        filled = Double(snail.way) * 100
    }
}
