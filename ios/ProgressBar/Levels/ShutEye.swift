import UIKit

/// Take a thief along the bar, under the only eye of the monster that guards a gem, while it is shut; freeze as soon as it
/// opens: standing still, it is a plant.
///
/// HARDCORE: the monster sleeps less, and it has ears: whoever runs is caught as well.
final class ShutEye: Level {
    enum Eye { case open, shut, warning, caught }
    private let ball = Grip()
    private(set) var state = Eye.open
    private var left = 1.1
    /// How open the eye is, from 0 to 1.
    private(set) var openness = 1.0
    private(set) var x: CGFloat = 0
    private var seen: CGFloat = 0, kept: CGFloat = 0, slack: CGFloat = 10, misses = 0
    private var from: CGFloat { barLeft + 14 }
    private var to: CGFloat { barLeft + barWidth - 14 }
    /// How much noise it makes, from 0 to 1, in the hard version; how far it has walked, and is hidden behind its plant.
    private(set) var noise: CGFloat = 0, walked: CGFloat = 0, cover: CGFloat = 1
    private var before: CGFloat = 0, haste: CGFloat = 0
    /// Points in a second that nobody hears.
    static let quiet: CGFloat = 230
    private(set) var taken = 0.0, life = 0.0
    var eye: Picture!, mouth: Picture!, track: Picture!, gem: Picture!, thief: Picture!

    override var fuse: Double { 40 }
    var share: CGFloat { (x - from) / (to - from) }

    override func build() {
        bar.isHidden = true
        x = from
        seen = x
        kept = x
        before = x
        draw()
        // The monster wears it
        number.at(W / 2, barY + 132)
        bringSubviewToFront(number)
        ball.sized(80, 80).named("ball")
        add(ball, x, barY)
        ball.onMove = { [unowned self] centre, _ in self.push(centre.x.clamped(self.from, self.to)) }
        show()
    }

    /// For the tests, which cannot see the eye.
    var isShut: Bool { state == .shut && left > 0.05 }

    private func push(_ wanted: CGFloat) {
        guard state == .open else {
            if state != .caught { x = max(kept, wanted) }
            return
        }
        guard abs(wanted - seen) > slack, openness > 0.8 else { return }
        misses += 1
        if misses > 1 { slack = 22 }
        x = kept
        shake(thief)
        state = .caught
        left = 0.7
        fall()
    }

    override func tick(_ dt: Double) {
        left -= dt
        if left <= 0 {
            switch state {
            case .open: state = .shut; left = hard(.random(in: 0.9...1.9), .random(in: 0.8...1.5))
            case .shut: state = .warning; left = hard(0.45, 0.35)
            case .warning, .caught: state = .open; left = .random(in: 0.8...1.5); seen = x
            }
        }
        // Where a third was passed, one never goes back before it
        for third in [1, 2] as [CGFloat] { let mark = from + (to - from) * third / 3; if x > mark { kept = max(kept, mark) } }
        live(dt)
        ball.center = CGPoint(x: x, y: barY)
        filled = Double(share) * 101
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { taken += dt; live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        let goal = state == .shut ? 0 : state == .warning ? 0.28 + sin(life * 34) * 0.12 : state == .caught ? 0.66 : 1
        openness += (goal - openness) * min(1, dt * 14)
        let pace = abs(x - before) / CGFloat(max(dt, 0.001))
        walked += x - before
        before = x
        cover = cover.towards(pace > 12 || state == .caught || isWon ? 0 : 1, 14, dt)
        if isHard && dt > 0 { listen(pace, dt) }
        show()
    }

    /// It hears who runs for long: the noise is seen to grow before that.
    private func listen(_ pace: CGFloat, _ dt: Double) {
        // Over a moment, for a phone that draws by fits and starts
        haste = haste.towards(pace, 5, dt)
        noise = (noise + (haste - ShutEye.quiet) / ShutEye.quiet * 3.4 * CGFloat(dt)).clamped(0, 1)
        guard noise == 1, state != .caught else { return }
        state = .caught
        left = 0.7
        fall()
    }
}
