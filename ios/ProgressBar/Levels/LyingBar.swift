import UIKit

/// The bar lies: it is already full. It is the nose of a wooden puppet: push its end back to the start, without letting go.
///
/// HARDCORE: on the way he tells other lies. He breathes in, and the nose is stuck; then he speaks, and whoever pushes him
/// meanwhile breaks the bar. Held still, the finger goes on afterwards.
final class LyingBar: Level {
    /// Seconds he takes to breathe in, and to speak.
    static let breath = 0.5
    private static let speech = 0.8...1.2
    /// In hundredths of the nose: how far it goes before the first lie, and from one to the next.
    private static let first = 16.0...30, apart = 20.0...34
    /// How far a finger that holds still may slip, and how far it has to move to be pushing again.
    private static let slack: CGFloat = 16, push: CGFloat = 6
    override var fuse: Double { 15 }
    override var hasFuse: Bool { !isHonest }
    override var clueFloor: CGFloat { barY - 16 }

    private var left = 100.0
    private var isPushing = false
    private(set) var isHonest = false
    /// Since when he tells another lie, breath included, and how long it is; what is left of the nose at the next one.
    private var telling: Double?, long = 0.0
    private lazy var stop = isHard ? 100 - .random(in: LyingBar.first) : 0
    /// Where the finger was when he began to speak.
    private var held: CGFloat?
    var isBreathing: Bool { telling.map { $0 < LyingBar.breath } ?? false }
    var isSpeaking: Bool { telling != nil && !isBreathing }

    private var picture: Picture!
    private var age: CGFloat = 0, clack = 0.0
    /// The nose as it is drawn, in hundredths, and how fast it grows back.
    private var nose: CGFloat = 100, speed: CGFloat = 0
    private var glee: CGFloat = 0, open: CGFloat = 0, strain: CGFloat = 0, bubble: CGFloat = 0, look = CGPoint(x: -0.8, y: -0.5)
    private var bird: CGFloat = 0, lift: CGFloat = 0, side: CGFloat = -1, started: CGFloat = 0, poked: CGFloat = 0

    /// Where the nose starts and ends: the puppet is clear of a camera in the screen.
    private var end: CGFloat { min(barWidth / 2, W / 2 - margin - 4) }
    private var face: CGFloat { 88 - end }
    private func tip(_ share: CGFloat) -> CGFloat { face + (end - face) * share / 100 }

    override func build() {
        bar.isHidden = true
        bar.set(100, animated: false)
        bird = tip(74)
        picture = Picture(self, CGRect(x: -W / 2 - 8, y: -150, width: W + 16, height: H - barY + 150), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
    }

    /// Followed for the whole screen: the nose is much thinner than a finger.
    override func down(_ p: CGPoint) {
        let x = p.x - W / 2, y = p.y - barY
        isPushing = !isHonest && abs(x - tip(CGFloat(left))) < 56 && abs(y) < 56
        guard !isPushing else { return }
        if abs(x - bird) < 34 && y < 10 && y > -50 { started = 1 } else if x < face + 10 && y > -110 { poked = 1 }
    }

    override func move(_ p: CGPoint) {
        guard isPushing else { return }
        if let telling {
            // The time for a hand to stop
            if telling < LyingBar.breath + 0.1 { held = p.x } else if let held, held - p.x > LyingBar.slack { fall() }
            return
        }
        if let held, held - p.x < LyingBar.push { return }
        held = nil
        left = min(left, max(stop, Double((p.x - W / 2 - face) / (end - face)) * 100))
        bar.set(left, animated: false)
        if left <= 2 {
            isHonest = true
            isPushing = false
            tap()
            after(0.6) { [unowned self] in self.filled = 100 }
        } else if left == stop {
            telling = 0
            long = .random(in: LyingBar.speech)
            held = p.x
        }
    }

    override func up(_ p: CGPoint) {
        guard isPushing else { return }
        isPushing = false
        guard left < 100 else { return }
        if isHard { fall(); return }
        left = 100
        started = 1
        bar.set(100)
        shake()
    }

    override func tick(_ dt: Double) {
        if let now = telling {
            telling = now + dt
            if isSpeaking { clack -= dt }
            if isSpeaking && clack < 0 {
                clack = 0.16
                Sounds.shared.play(.click, degree: .random(in: 0...3))
            }
            if now + dt > LyingBar.breath + long {
                telling = nil
                stop = left - .random(in: LyingBar.apart)
                if stop < 10 { stop = 0 }
            }
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        let goal = isHonest ? 2 : CGFloat(left)
        if goal > nose || nose > 100 {
            // It shoots out again, a little too far
            speed += ((goal - nose) * 420 - speed * 22) * dt
            nose += speed * dt
        } else {
            speed = 0
            nose = nose.towards(goal, 40, dt)
        }
        glee = glee.towards(isHonest ? 1 : 0, 9, dt)
        strain = strain.towards(isPushing && left < 99 ? 1 : 0, 8, dt)
        open = open.towards(isSpeaking ? 0.35 + 0.65 * abs(sin(age * 19)) : isBreathing ? 0.3 : 0, 24, dt)
        bubble = bubble.towards(telling == nil ? 0 : isSpeaking ? 1 : 0.8, 16, dt)
        poked = max(0, poked - dt * 1.6)
        // Anywhere but at who pushes; until the lie is a small one
        let away = CGPoint(x: -0.85 + 0.3 * sin(age * 0.9), y: -0.55), back = CGPoint(x: 0.7, y: 0.15)
        let isSeeing = isBreathing || poked > 0 || nose < 45
        look = CGPoint(x: look.x.towards(isSeeing ? back.x : away.x, 10, dt), y: look.y.towards(isSeeing ? back.y : away.y, 10, dt))
        // The bird backs away from the end; then there is a hand
        let perch = isHonest ? face + 36 : min(tip(74), tip(nose) - 30), far = perch - bird
        bird = perch < bird && !isHonest ? perch : bird.towards(perch, 14, dt)
        started = max(0, started - dt * 1.5)
        lift = lift.towards(min(1, max(abs(far) / 40 - 0.15, 0) + sin(started * .pi)), 12, dt)
        if abs(far) > 8 { side = far > 0 ? 1 : -1 } else if isHonest { side = -1 }
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let lie = nose / 100
        crayon.workbench(W / 2, H - barY, tip(nose), min(1, lie), isSpeaking ? 1 : 0, glee)
        crayon.puppet(face, open, glee)
        crayon.nose(face, max(6, tip(nose) - face), end, 1 - glee)
        crayon.twig(tip(52), min(1, max(0, (tip(nose) - tip(52) - 12) / 40)))
        crayon.liar(face, strain * 2 + poked * 5 * sin(poked * 20), min(1, lie), look, open, glee)
        crayon.sweat(face, strain * (1 - glee))
        crayon.bird(bird, mixed(-10, 33, glee) - lift * 26, side, lift)
        crayon.boast(face + 26, -82, bubble, isSpeaking)
    }

    private func mixed(_ from: CGFloat, _ to: CGFloat, _ share: CGFloat) -> CGFloat { from + (to - from) * share }
}
