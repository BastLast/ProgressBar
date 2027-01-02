import UIKit

/// The bar is a hammock, and its sloth cannot sleep: rock it slowly, from one side to the other, as the lantern, and
/// never shake it. In the hard version it takes longer, and whoever wakes it falls.
final class Lullaby: Level {
    private lazy var sloth = Sloth(self)
    private var side = 0, turnedAt = 0.0, awake = 0.0
    private var tilt = 0.0
    /// For how long it has been shaken, in the hard version: a single jolt does not wake it.
    private var shaken = 0.0
    override var usesMotion: Bool { true }
    override var fuse: Double { 45 }

    override func build() {
        bar.isHidden = true
        live(0)
    }

    override func tick(_ dt: Double) {
        awake = max(0, awake - dt)
        live(dt)
    }

    /// It sleeps on once the level is won, and is startled once it is lost.
    override func advance(_ dt: Double) { super.advance(dt); if isEnded { live(dt) } }

    private func live(_ dt: Double) {
        sloth.sleep = CGFloat(filled) / 100
        sloth.lean = CGFloat((tilt * -1.9).clamped(-1, 1))
        sloth.isStartled = awake > 0 || shaken > 0 || isFallen
        sloth.isDone = isWon
        sloth.step(dt)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let strength = (motion.force * motion.force).sum().squareRoot()
        let isRough = strength > hard(1.6, 1.4) || strength < 0.4
        if isHard {
            shaken = isRough ? shaken + dt : max(0, shaken - dt)
            if shaken > 0.05 { fall(); return }
        } else if isRough {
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
        if side != 0 && awake <= 0 && lasted > 0.45 && lasted < 3.5 { filled += hard(17, 7.2); tap() }
        side = now
        turnedAt = time
    }
}
