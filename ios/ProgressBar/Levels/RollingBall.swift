import UIKit

/// Swipe to the right: the ball rolls along the bar, which is a bowling lane, into the first skittle, and comes back for
/// the next one.
///
/// HARDCORE: only one skittle at a time, at either end of the lane. The wrong way is a fall.
final class RollingBall: SwipeLevel {
    /// How far under its usual place the bar is, how many skittles there are and how far apart, and the ball.
    private static let lane: CGFloat = 54, skittles = 5, apart: CGFloat = 34, radius: CGFloat = 23
    /// Seconds to go, to come back, and for a skittle to stand up.
    private static let out: CGFloat = 0.17, back: CGFloat = 0.26, rising: CGFloat = 1.25
    override var fuse: Double { 25 }

    private var picture: Picture!
    private var age: CGFloat = 0
    /// Which end the ball waits at, and where it will after this roll.
    private(set) var side: CGFloat = -1
    private var nextSide: CGFloat = -1, x: CGFloat = 0, turn: CGFloat = 0
    /// Seconds since it was sent, and how far along it hits.
    private var rolling: CGFloat?, goal: CGFloat = 0, hasHit = true
    /// Seconds since each skittle was hit, or since it stands again, below 0.
    private var hit = [CGFloat](repeating: -1, count: RollingBall.skittles)
    private var knocked = 0, shocked: CGFloat = 9, shockX: CGFloat = 0
    /// Whether the ball waits for a finger.
    var isReady: Bool { rolling == nil }
    private var reach: CGFloat { barWidth / 2 }
    private var start: CGFloat { reach - 34 }

    override func build() {
        bar.center.y = barY + RollingBall.lane
        x = side * start
        picture = Picture(self, CGRect(x: -W / 2, y: -90, width: W, height: 220), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        picture.isAccessibilityElement = false
    }

    override func swiped(_ toTheRight: Bool) {
        if isHard && !isReady { return }
        guard toTheRight == (side < 0) else { fail(); return }
        // In a hurry, the one before is down already
        if !hasHit { strike() }
        filled += hard(20, 13)
        goal = isHard ? -side * (start - 22) : place(knocked) - 40
        rolling = 0
        hasHit = false
        if isHard { nextSide = Bool.random() ? -1 : 1 }
    }

    private func place(_ skittle: Int) -> CGFloat { start - CGFloat(RollingBall.skittles - 1 - skittle) * RollingBall.apart }

    private func strike() {
        hasHit = true
        if isHard { hit[0] = 0 } else if knocked < hit.count { hit[knocked] = 0; knocked += 1 }
        shocked = 0
        shockX = goal - 24 * side
        Sounds.shared.play(.knock)
        tap()
    }

    override func tick(_ dt: Double) { live(CGFloat(dt)) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        shocked += dt
        let before = x, out = RollingBall.out, back = RollingBall.back
        if let since = rolling.map({ $0 + dt }) {
            rolling = since
            if since >= out && !hasHit { strike() }
            if since < out {
                x = side * start + (goal - side * start) * since / out
            } else {
                // Back where it came from, or on to where the skittle was
                let left = 1 - min(1, (since - out) / back)
                x = goal + (nextSide * start - goal) * (1 - left * left)
            }
            if since > out + back {
                rolling = nil
                side = nextSide
                if isHard { hit[0] = -RollingBall.rising }
            }
        } else {
            // It rocks, eager to go, and follows the finger a little
            x = x.towards(side * start - side * max(0, sin(age * 3)) * 5 + (pull * 0.12).clamped(-14, 22), 14, dt)
        }
        turn += (x - before) / RollingBall.radius * 180 / .pi
        for one in hit.indices {
            if hit[one] >= 0 { hit[one] += dt } else { hit[one] = min(-1, hit[one] + dt) }
        }
        // After a mistake they all stand up again
        if !isHard && filled == 0 && knocked > 0 && hasHit {
            knocked = 0
            hit = hit.map { _ in -RollingBall.rising }
        }
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let lane = RollingBall.lane, top = lane - 9, radius = RollingBall.radius
        crayon.lane(reach, lane, -side)
        for one in 0..<hard(hit.count, 1) {
            let since = hit[one], stands = isHard ? -side * start : place(one)
            if since < 0 {
                let rise = 1 - (-1 - since) / (RollingBall.rising - 1), fear: CGFloat = rolling != nil && !hasHit ? 1 : 0
                crayon.at(stands, top, high: max(0.01, rise)) { crayon.skittle(0, 0, 1, sin(self.age * 2 + CGFloat(one)) * 2, self.x > stands ? 1 : -1, fear, 1) }
            } else if since < 0.7 {
                // Up in the air, turning over and over
                crayon.skittle(stands - side * since * 190, top - since * 330 + since * since * 560, 1, -side * since * 620, 0, 1, 1 - max(0, since - 0.35) * 2.9)
            }
        }
        crayon.bowl(x, top - radius, radius, turn)
        if shocked < 0.25 { crayon.shock(shockX, top - 26, shocked) }
    }
}
