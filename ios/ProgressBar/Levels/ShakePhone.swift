import UIKit

/// Shake the phone, as the trembling number suggests: the bar is a fizzy drink, and its cork will not hold for long.
///
/// In the hard version it trembles for a while, calms down, and starts again: the phone must do as it does.
final class ShakePhone: Level {
    private var lastShake = 0.0
    override var usesMotion: Bool { true }
    override var hasFuse: Bool { popped == nil }
    override var clueFloor: CGFloat { barY - 36 }

    /// In the hard version: whether it trembles, how long still, and for how long it has not.
    private(set) var isTrembling = true
    private var turn = 2.2, stillFor = 0.0
    /// How long a hand may take to stop, and how long the number takes to calm down.
    private static let late = 0.7, calming = 0.5

    private var picture: Picture!
    private var age: CGFloat = 0, full: CGFloat = 0
    /// How much the drink is stirred, how far its bubbles have gone, and what is left of the last jolt.
    private var fizz: CGFloat = 0.1, clock: CGFloat = 0, jolt: CGFloat = 0
    private var fear: CGFloat = 0, joy: CGFloat = 0, hops: [CGFloat] = [0, 0, 0]
    /// Seconds since the cork has gone.
    private var popped: CGFloat?

    /// Where the cork ends, clear of a camera in the screen.
    private var end: CGFloat { min(barWidth / 2, W / 2 - margin - 4) }
    private var lip: CGFloat { end - 28 }

    override func build() {
        bar.isHidden = true
        picture = Picture(self, CGRect(x: -W / 2 - 8, y: -150, width: W + 16, height: H - barY + 150), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
    }

    override func down(_ p: CGPoint) {
        let x = p.x - W / 2, y = p.y - barY
        if y > 50 { hops[x < -102 ? 0 : x < 102 ? 1 : 2] = 1 } else if abs(y) < 50 { jolt = max(jolt, 0.5) }
    }

    override func tick(_ dt: Double) {
        if popped == nil {
            if isHard { change(dt) }
            filled -= dt * 5
        }
        let wide: CGFloat = isHard ? isTrembling ? 6 * CGFloat((turn / ShakePhone.calming).clamped(0, 1)) : 0 : 6
        number.transform = .init(translationX: Int(time / 0.06) % 2 == 0 ? wide : -wide, y: 0)
        live(CGFloat(dt))
    }

    private func change(_ dt: Double) {
        turn -= dt
        stillFor = isTrembling ? 0 : stillFor + dt
        if turn < 0 {
            isTrembling.toggle()
            // Felt and heard as well: nobody reads a phone that is being shaken
            if !isTrembling { tap(.heavy); Sounds.shared.play(.press) }
            turn = isTrembling ? .random(in: 1.5...2.6) : .random(in: 1.1...2)
        }
        // It is paler too
        number.alpha = number.alpha.towards(isTrembling ? 1 : 0.4, 14, dt)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard popped == nil, (motion.force * motion.force).sum() > hard(1.8 * 1.8, 1.5 * 1.5), time - lastShake > 0.12 else { return }
        lastShake = time
        jolt = 1
        if isTrembling { stir(hard(8, 4)) } else if stillFor > ShakePhone.late { fall() }
    }

    private func stir(_ more: Double) {
        fizz = min(1, fizz + 0.3)
        guard filled + more >= 100 else { filled += more; return }
        popped = 0
        Sounds.shared.play(.pop)
        tap(.heavy)
        after(0.7) { [unowned self] in self.filled = 100 }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        popped = popped.map { $0 + dt }
        let isOut = popped != nil
        full = full.towards(isOut ? 1 : CGFloat(filled) / 100, 11, dt)
        // In the hard version, its bubbles tell as well when to stop
        let rest: CGFloat = hard(0.1, isTrembling ? 0.45 : -0.16)
        fizz = fizz.towards(rest, isTrembling && fizz > rest ? 0.9 : 7, dt)
        clock += dt * (0.35 + 1.6 * max(0, fizz))
        jolt = max(0, jolt - dt * 4)
        fear = fear.towards(isOut ? 0 : min(1, max(0, full * 1.8 - 0.5)), 8, dt)
        joy = joy.towards(isOut ? 1 : 0, 12, dt)
        hops = hops.map { max(0, $0 - dt * 2.4) }
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let front = lip - (lip + end) * (1 - full), edge = W / 2 - 16, out = popped ?? 0
        crayon.table(W / 2)
        crayon.guests(H - barY, popped == nil ? front : lip, fear, joy, hops)
        crayon.at(0, -2 * jolt * abs(sin(age * 31)), turn: jolt * sin(age * 47) * 0.9) {
            // It holds less and less
            let loose = full * full
            if popped == nil { crayon.cork(lip + loose * 5 + sin(age * 53) * loose * 1.5, 0, sin(age * 61) * loose * 7) }
            crayon.bottle(-end, lip, full, fizz, clock)
        }
        guard popped != nil else { return }
        crayon.spray(lip, edge, out)
        // Against the edge of the screen, then over the table
        let back = max(0, out - 0.06)
        crayon.cork(back == 0 ? lip + out * 800 : edge - 30 - back * 700, 420 * back * back - 230 * back, out * 1300)
    }
}
