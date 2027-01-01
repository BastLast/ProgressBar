import UIKit

/// Hold both buttons at once: each pulls one end of a cradle up, see `WindowCradle`.
///
/// In the hard version one winch is faster than the other, now this one, now that one: let go of it for a moment before
/// the cradle leans too far.
final class BothButtons: Level {
    private lazy var left = key("+", "left") {}
    private lazy var right = key("+", "right") {}
    private lazy var cradle = WindowCradle(self, behind: true)
    override var fuse: Double { 25 }

    private static let fast = 24.0, slow = 14.0, sinking = 5.0
    /// How much higher an end may be, and what that is in degrees.
    private static let tooFar = 17.0, degrees = 0.8
    /// How high each end is, from 0 to 100, in the hard version.
    private var ends = [0.0, 0.0]
    private var faster = Int.random(in: 0...1), spell = Double.random(in: 1.9...2.9)
    /// How much higher the left end is.
    var leaning: Double { ends[0] - ends[1] }

    override func build() {
        add(left, barLeft + 52, below)
        add(right, barLeft + barWidth - 52, below)
        cradle.keyX = W / 2 - left.center.x
        cradle.keyY = below - barY
        cradle.step(0)
    }

    override func tick(_ dt: Double) {
        if isHard { pull(dt) } else { filled += dt * (left.isHighlighted && right.isHighlighted ? 66 : -130) }
        live(dt)
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { live(dt) } }

    private func live(_ dt: Double) {
        cradle.isLeft = left.isHighlighted
        cradle.isRight = right.isHighlighted
        cradle.high = CGFloat(filled) / 100
        let side: Double = left.isHighlighted == right.isHighlighted ? 0 : left.isHighlighted ? 8 : -8
        cradle.lean = CGFloat(isHard ? leaning * BothButtons.degrees : side)
        cradle.step(dt)
        bar.transform = .init(rotationAngle: cradle.leaning * .pi / 180)
    }

    private func pull(_ dt: Double) {
        // Not before it is pulled: who never lets go always leans too far
        if left.isHighlighted || right.isHighlighted { spell -= dt }
        if spell < 0 {
            spell = .random(in: 1.9...2.9)
            faster = 1 - faster
        }
        let held = [left.isHighlighted, right.isHighlighted]
        for end in 0...1 {
            let speed = held[end] ? (end == faster ? BothButtons.fast : BothButtons.slow) : held[1 - end] ? 0 : -BothButtons.sinking
            ends[end] = max(0, ends[end] + speed * dt)
        }
        filled = ends.min()!
        if abs(leaning) > BothButtons.tooFar { fall() }
    }
}
