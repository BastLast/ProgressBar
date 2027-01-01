import UIKit

/// The zero of the number is a basket: throw the ball into it, three times. The level is to think of it, not to aim: a
/// throw that goes roughly that way goes in, however a hand throws, straight at the hoop or over it.
final class ZeroBasket: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.net) }

    private let ball = Grip()
    private var speed: CGPoint?
    private var home = CGPoint.zero, hoop = CGPoint.zero
    /// How many degrees beside the hoop a throw may go and still be meant for it, more and more after each miss.
    private var forgiven: CGFloat = 32
    private var from = CGPoint.zero

    override func build() {
        // The net hangs from the last digit, a zero
        let zero = Text("0", Fonts.heavy(100), paint.ink).fit().bounds.width
        hoop = CGPoint(x: number.frame.maxX - zero / 2, y: number.center.y)
        let net = Shape(stroke: paint.ink, width: 2)
        net.draw { path in
            for (top, low) in [(-30, -18), (-12, -7), (12, 7), (30, 18)] as [(CGFloat, CGFloat)] {
                path.move(to: CGPoint(x: top, y: 34))
                path.addLine(to: CGPoint(x: low, y: 66))
            }
            path.move(to: CGPoint(x: -24, y: 48))
            path.addLine(to: CGPoint(x: 24, y: 48))
            path.move(to: CGPoint(x: -18, y: 66))
            path.addLine(to: CGPoint(x: 18, y: 66))
        }
        add(net, hoop.x, hoop.y)
        home = CGPoint(x: W * 0.3, y: below + 40)
        ball.sized(76, 76).named("ball")
        let round = UIView(frame: CGRect(x: 19, y: 19, width: 38, height: 38))
        round.isUserInteractionEnabled = false
        round.backgroundColor = paint.fill
        round.layer.cornerRadius = 19
        ball.addSubview(round)
        let seams = Shape(stroke: paint.ground, width: 2)
        seams.draw { path in
            path.move(to: CGPoint(x: -19, y: 0))
            path.addLine(to: CGPoint(x: 19, y: 0))
            path.move(to: CGPoint(x: 0, y: -19))
            path.addLine(to: CGPoint(x: 0, y: 19))
        }
        round.addSubview(seams)
        seams.at(19, 19)
        add(ball, home.x, home.y)
        ball.onStart = { [unowned self] in self.from = $0 }
        ball.onMove = { [unowned self] centre, _ in
            guard self.speed == nil else { return }
            self.ball.center = CGPoint(x: centre.x.clamped(self.home.x - 80, self.home.x + 80), y: centre.y.clamped(self.home.y - 80, self.H - 24))
        }
        ball.onEnd = { [unowned self] _, speed, _ in
            guard self.speed == nil else { return }
            guard speed.y < -200 else { self.reset(); return }
            self.throwBall(speed)
        }
    }

    /// The strength is only asked to be enough. Thrown towards the hoop, the ball goes through it, although it curves
    /// on its way; elsewhere, it goes as it is thrown.
    private func throwBall(_ hand: CGPoint) {
        let rise = ball.center.y - hoop.y, across = hoop.x - ball.center.x, needed = sqrt(2 * 900 * (rise + 46))
        let up = (-hand.y * 0.8).clamped(needed, needed * 1.2)
        let flight = (up + sqrt(up * up - 2 * 900 * rise)) / 900
        let askew = abs(atan2(hand.x, -hand.y) - atan2(across, rise)) * 180 / .pi
        let aim = askew < forgiven ? across : hand.x / -hand.y * rise
        speed = CGPoint(x: aim.clamped(-3 * abs(across), 3 * abs(across)) / flight, y: -up)
        ball.isUserInteractionEnabled = false
    }

    private func reset() {
        speed = nil
        ball.isUserInteractionEnabled = true
        UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) { self.ball.center = self.home }
    }

    override func down(_ p: CGPoint) { if p.distance(to: hoop) < 60 { number.beat(1.05) } }

    override func tick(_ dt: Double) {
        guard var speed else { return }
        for _ in 0..<4 {
            let step = CGFloat(dt / 4)
            speed.y += 900 * step
            ball.center = ball.center + CGPoint(x: speed.x * step, y: speed.y * step)
            if ball.center.x < 20 || ball.center.x > W - 20 { speed.x *= -0.7 }
            if ball.center.distance(to: hoop) < 32 {
                self.speed = nil
                score()
                return
            }
        }
        self.speed = speed
        if ball.center.y > H + 40 {
            forgiven += 14
            ball.center = CGPoint(x: home.x, y: H + 40)
            reset()
        }
    }

    private func score() {
        tap(.medium)
        ball.center = hoop
        UIView.animate(withDuration: 0.28) { self.ball.center.y += 60 }
        filled += 34
        after(0.32) { [unowned self] in self.reset() }
    }
}
