import UIKit

/// The zero of the number is a basket: throw the ball into it, three times. The level is to think of it, not to aim: a
/// throw that goes roughly that way goes in, however a hand throws, straight at the hoop or over it. The crowd leans on
/// the bar, follows the ball with its eyes, and has feelings.
///
/// HARDCORE: the basket goes from side to side. A throw meant for where it is, or for where it will be, goes in; another one
/// is a fall.
final class ZeroBasket: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.net) }

    /// What the ball does when no hand holds it.
    private enum State { case waiting, flying, inTheNet, loose }

    private struct Fan { let view: UIView, arms: [UIView], eyes: UIView, mouth: UIView, x: CGFloat, up: CGFloat, seed: CGFloat; var duck: CGFloat = 0 }
    private struct Confetti { let view: UIView; var at: CGPoint, speed: CGPoint }

    private static let radius: CGFloat = 24, netLength: CGFloat = 48, deep: CGFloat = 34, seat: CGFloat = 28
    private let ball = Grip()
    private var state = State.waiting
    private var speed = CGPoint.zero
    private var home = CGPoint.zero, still = CGPoint.zero
    /// The hoop, which goes as far as that in the hard version, and as fast.
    private var hoop: CGPoint { CGPoint(x: still.x + drift(age), y: still.y) }
    private static let goes: CGFloat = 105, pace: CGFloat = 0.55
    private func drift(_ age: CGFloat) -> CGFloat { isHard ? sin(age * ZeroBasket.pace) * ZeroBasket.goes : 0 }
    override var fuse: Double { 40 }
    /// How many degrees beside the hoop a throw may go and still be meant for it, more and more after each miss.
    private var forgiven: CGFloat = 32
    private var from = CGPoint.zero

    private var back: Scenery!, front: Scenery!, board: UIView!, shadow: Shape!, body: UIView!, seams: UIView!, net: Shape!, rim: Shape!
    private var crowd: [Fan] = [], confetti: [Confetti] = []
    private var age: CGFloat = 0, idle: CGFloat = 0, turned: CGFloat = 0, squash: CGFloat = 0
    /// How hard the net and the board swing, and how the crowd takes it, from 0 to 1.
    private var sway: CGFloat = 0, joy: CGFloat = 0, gloom: CGFloat = 0
    private var floor: CGFloat { H - 22 }
    /// The size of the zero, and where its net hangs from.
    private let zero = CGSize(width: 64, height: 74)
    private var netTop: CGFloat { zero.height / 2 + 9 }

    override func build() {
        let wide = Text("0", Fonts.heavy(100), paint.ink).fit().bounds.width
        still = CGPoint(x: number.frame.maxX - wide / 2, y: number.center.y)
        home = CGPoint(x: W * 0.265, y: floor - ZeroBasket.radius)
        back = Scenery(self)
        drawCrowd()
        drawCourt()
        drawBoard()
        front = Scenery(self, over: true)
        net = front.piece(stroke: back.shade(0.8), width: 2) { _ in }
        let edge = back.toStage(hoop)
        rim = front.line(edge.x - zero.width * 0.42 - 3, edge.y + netTop, edge.x + zero.width * 0.42 + 3, edge.y + netTop, paint.fill, 6)
        drawBall()
        ball.onStart = { [unowned self] in self.from = $0 }
        ball.onMove = { [unowned self] centre, _ in
            guard self.state != .flying else { return }
            self.ball.center = CGPoint(x: centre.x.clamped(self.home.x - 80, self.home.x + 80), y: centre.y.clamped(self.home.y - 80, self.H - 29))
        }
        ball.onEnd = { [unowned self] _, speed, _ in
            guard self.state != .flying else { return }
            guard speed.y < -200 else { self.drop(); return }
            self.throwBall(speed)
        }
        live(0)
    }

    // MARK: The drawing

    private func drawCourt() {
        let far = back.reach, edge = back.right + 4, ground = back.toStage(CGPoint(x: 0, y: floor)).y, deep = ZeroBasket.deep
        // The boards, from the bar down
        back.box(-far + 8, 0, far - 8, ground - deep, back.shade(0.065))
        for post in -4...4 {
            let x = CGFloat(post) * (far - 12) / 4
            back.line(x, 10, x, ground - deep - 2, back.shade(0.15), 4)
        }
        back.box(-edge, ground - deep, edge, back.low + 2, back.shade(0.13))
        for plank in -9...9 { back.line(CGFloat(plank) * 52, ground - deep, CGFloat(plank) * 76, back.low + 2, paint.ground.withAlphaComponent(0.55), 2) }
        back.piece(stroke: back.shade(0.34), width: 3) { path in
            path.append(UIBezierPath(arcCenter: .zero, radius: 250, startAngle: 0, endAngle: .pi, clockwise: true))
            path.apply(.init(scaleX: 1, y: (deep - 4) / 250))
            path.apply(.init(translationX: 0, y: ground - deep))
        }
        let size = ZeroBasket.radius
        shadow = back.oval(-size, -size * 0.22, size, size * 0.22, back.isInkDark ? paint.ink.withAlphaComponent(0.35) : paint.ground.withAlphaComponent(0.8))
    }

    /// Hung from the ceiling, the number painted on it.
    private func drawBoard() {
        board = back.group()
        let middle = back.toStage(hoop), left = back.toStage(CGPoint(x: number.frame.minX, y: 0)).x - 16, right = middle.x + zero.width / 2 + 20
        let top = middle.y - zero.height / 2 - 15, bottom = middle.y + netTop
        for side in [left + 26, right - 26] { board.line(side, top, side, back.top - 4, back.shade(0.3), 6) }
        board.box(left, top, right, bottom, round: 9, back.shade(0.13), stroke: back.shade(0.5), width: 3.5)
    }

    /// Two rows of them, their elbows on the bar.
    private func drawCrowd() {
        let seat = ZeroBasket.seat, first: CGFloat = 116, seats = Int((back.reach - 26 - first) / seat)
        for row in [1, 0] {
            for index in 0...(seats - row) {
                for side in [-1, 1] as [CGFloat] {
                    let x = side * (first + (CGFloat(index) + CGFloat(row) / 2) * seat + .random(in: 0...7)), size = CGFloat.random(in: 9...11.5)
                    let colour = back.shade(row == 1 ? .random(in: 0.2...0.3) : .random(in: 0.45...0.8)), fan = back.group(x, 0)
                    let arms = [-1, 1].map { arm in fan.line(arm * size, 12, arm * (size + 6), -20, colour, 5) as UIView }
                    fan.box(-size - 3, 9, size + 3, 70, round: 9, row == 0 && Int.random(in: 0..<4) == 0 ? paint.fill : colour)
                    fan.disc(0, 0, size + 2.5, paint.ground)
                    fan.disc(0, 0, size, colour)
                    let eyes = fan.group()
                    for eye in [-3.2, 3.2] as [CGFloat] { eyes.disc(eye, -1, 1.6, paint.ground) }
                    crowd.append(Fan(view: fan, arms: arms, eyes: eyes, mouth: eyes.disc(0, 4, 2.4, paint.ground), x: x, up: CGFloat(row) * 21, seed: .random(in: 0...6)))
                }
            }
        }
    }

    private func drawBall() {
        ball.sized(108, 108).named("ball")
        add(ball, home.x, home.y)
        body = ball.group(54, 54)
        let size = ZeroBasket.radius, width = size / 9
        body.disc(0, 0, size + 3, paint.ground)
        body.disc(0, 0, size, paint.fill)
        seams = body.group()
        let inside = seams.window(-size, -size, size, size, round: size)
        inside.line(-size, 0, size, 0, paint.onFill, width)
        inside.line(0, -size, 0, size, paint.onFill, width)
        for side in [-1, 1] as [CGFloat] { inside.disc(side * size * 1.35, 0, size, stroke: paint.onFill, width: width) }
    }

    // MARK: The ball

    /// The strength is only asked to be enough. Thrown towards the hoop, the ball goes through it, although it curves
    /// on its way; elsewhere, it goes as it is thrown.
    private func throwBall(_ hand: CGPoint) {
        let rise = ball.center.y - hoop.y, across = hoop.x - ball.center.x, needed = sqrt(2 * 900 * (rise + 46))
        let up = (-hand.y * 0.8).clamped(needed, needed * 1.2)
        let flight = (up + sqrt(up * up - 2 * 900 * rise)) / 900
        // Where it will be by then
        let meets = across + drift(age + flight) - drift(age)
        let askew = [across, meets].map { abs(atan2(hand.x, -hand.y) - atan2($0, rise)) * 180 / .pi }.min() ?? 0
        let aim = askew < forgiven ? meets : hand.x / -hand.y * rise
        speed = CGPoint(x: aim.clamped(-3 * abs(across), 3 * abs(across)) / flight, y: -up)
        state = .flying
        ball.isUserInteractionEnabled = false
    }

    private func drop(_ speed: CGPoint = .zero) {
        self.speed = speed
        state = .loose
        ball.isUserInteractionEnabled = true
    }

    override func down(_ p: CGPoint) {
        if p.distance(to: hoop) < 60 { sway = 1; return }
        let at = back.toStage(p)
        guard -70 < at.y, at.y < 12, let near = crowd.indices.filter({ crowd[$0].up == 0 }).min(by: { abs(crowd[$0].x - at.x) < abs(crowd[$1].x - at.x) }) else { return }
        if abs(crowd[near].x - at.x) < ZeroBasket.seat { crowd[near].duck = 1 }
    }

    private func fall(_ dt: CGFloat) {
        for _ in 0..<4 {
            let step = dt / 4
            speed.y += 900 * step
            ball.center = ball.center + CGPoint(x: speed.x * step, y: speed.y * step)
            if ball.center.x < 20 || ball.center.x > W - 20 { ball.center.x = ball.center.x.clamped(20, W - 20); speed.x *= -0.7 }
            if ball.center.distance(to: hoop) < 32 { score(); return }
        }
        if speed.y > 0 && ball.center.y > home.y {
            forgiven += 14
            gloom = 1
            drop(speed)
            fall()
        }
    }

    /// Bounces lower and lower, and rolls back to its place.
    private func roll(_ dt: CGFloat) {
        speed.y += 1_350 * dt
        var at = ball.center
        at.y += speed.y * dt
        if at.y >= home.y && speed.y > 0 {
            at.y = home.y
            squash = max(squash, min(0.34, speed.y / 1_700))
            speed.y = speed.y > 110 ? -speed.y * 0.52 : 0
        }
        speed.x = speed.x.towards((home.x - at.x) * 4.5, 5, dt)
        at.x += speed.x * dt
        ball.center = at
        if speed.y == 0 && at.y == home.y && abs(home.x - at.x) < 0.5 { state = .waiting }
    }

    private func score() {
        tap(.medium)
        ball.center = hoop
        speed = CGPoint(x: 0, y: 130)
        state = .inTheNet
        (sway, joy, gloom) = (1, 1, 0)
        for index in 0..<26 {
            let side: CGFloat = index % 2 == 0 ? 1 : -1
            let bit = front.box(-3, -2, 3, 2, index % 3 == 0 ? paint.ink : paint.fill)
            confetti.append(Confetti(view: bit, at: CGPoint(x: side * back.reach * .random(in: 0.45...0.95), y: -30), speed: CGPoint(x: -side * .random(in: 0...130), y: -.random(in: 170...360))))
        }
        filled += 34
    }

    /// Thrown away from the player, it looks smaller and smaller, down to the hole of the zero; out of the net, it comes nearer again.
    private var far: CGFloat {
        switch state {
        case .flying: return 1 - ((ball.center.distance(to: hoop) - 20) / 170).clamped(0, 1)
        case .inTheNet: return 1
        case .loose: return 1 - ((ball.center.y - hoop.y - netTop) / (home.y - hoop.y - netTop)).clamped(0, 1)
        case .waiting: return 0
        }
    }

    // MARK: Time

    override func tick(_ dt: Double) { live(CGFloat(dt)) }

    /// The last basket is seen too.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        let before = ball.center.x
        if ball.isHeld && state != .flying {
            squash = squash.towards(0.06, 12, dt)
            (state, idle) = (.waiting, 0)
        } else {
            switch state {
            case .waiting:
                // Left in the air by a finger that was taken away, it falls; else, it would like to play
                idle += dt
                if ball.center != home { drop() } else if idle > 2.4 { idle = 0; drop(CGPoint(x: 0, y: -170)) }
            case .flying: fall(dt)
            case .inTheNet:
                speed.y += 900 * dt
                ball.center.y += speed.y * dt
                ball.center.x = hoop.x
                if ball.center.y > hoop.y + netTop + ZeroBasket.netLength { drop(speed) }
            case .loose: roll(dt)
            }
            squash *= exp(-dt * 11)
        }
        turned += (ball.center.x - before) / ZeroBasket.radius
        sway *= exp(-dt * 2.5)
        joy = max(0, joy - dt / 1.3)
        gloom = max(0, gloom - dt / 1.5)
        show(dt)
    }

    private func show(_ dt: CGFloat) {
        let far = far, size = 1 - far * 0.5, radius = ZeroBasket.radius, at = back.toStage(ball.center)
        // Flattened on its lowest point
        body.transform = CGAffineTransform(translationX: 0, y: radius * size * squash).scaledBy(x: size * (1 + squash), y: size * (1 - squash))
        seams.transform = CGAffineTransform(rotationAngle: turned)
        // Smaller when the ball is high, and farther when it is thrown
        let low = 1.05 - 0.6 * ((home.y - ball.center.y) / 300).clamped(0, 1)
        shadow.at(at.x, back.toStage(home).y + radius - far * ZeroBasket.deep * 0.7).transform = CGAffineTransform(scaleX: low, y: low)
        let shaken = CGAffineTransform(translationX: drift(age) + sin(age * 30) * sway * sway * 3, y: 0)
        board.transform = shaken
        number.transform = shaken
        rim.transform = CGAffineTransform(translationX: drift(age), y: 0)
        // Through the net, the ball is behind it
        if state == .inTheNet { bringSubviewToFront(front) } else if state == .flying || state == .loose { bringSubviewToFront(ball) }
        showNet(at.y)
        for index in crowd.indices {
            crowd[index].duck = max(0, crowd[index].duck - dt * 1.6)
            let fan = crowd[index], wave = abs(sin(age * 9 + fan.seed)), down = max(gloom * 0.55, sin(fan.duck * .pi / 2)) * 26
            fan.view.center.y = -28 - fan.up + down - joy * wave * 20 - sin(age * 2 + fan.seed) * 1.5
            let far = max(1, hypot(at.x - fan.x, at.y + 28))
            fan.eyes.center = CGPoint(x: (at.x - fan.x) / far * 3.2, y: (at.y + 28) / far * 3.2)
            fan.mouth.isHidden = joy < 0.3
            for arm in fan.arms {
                arm.isHidden = joy < 0.05
                arm.center.y = 32 * (1 - min(1, joy * 3))
            }
        }
        for index in confetti.indices {
            confetti[index].speed.y += 420 * dt
            confetti[index].speed.x *= exp(-dt)
            confetti[index].at = confetti[index].at + CGPoint(x: confetti[index].speed.x * dt, y: confetti[index].speed.y * dt)
            confetti[index].view.center = confetti[index].at
            confetti[index].view.transform = CGAffineTransform(scaleX: 1, y: 1 + sin(confetti[index].at.y / 9) * 0.6)
            if confetti[index].at.y > back.toStage(home).y { confetti[index].view.removeFromSuperview() }
        }
        confetti.removeAll { $0.view.superview == nil }
    }

    /// Three rows of stitches under the zero; they swing, and let the ball push them aside.
    private func showNet(_ ballY: CGFloat) {
        let middle = back.toStage(hoop), top = middle.y + netTop, long = ZeroBasket.netLength, half = zero.width * 0.42, swing = sin(age * 16) * sway * 9
        func spot(_ row: Int, _ knot: CGFloat) -> CGPoint {
            let low = CGFloat(row) / 3, push = state == .inTheNet ? max(0, 1 - abs(ballY - top - long * low) / 22) * 6 : 0
            return CGPoint(x: middle.x + knot / 2 * (half * (1 - 0.38 * low) + push) + swing * low * low, y: top + long * low)
        }
        net.draw { path in
            for row in 0..<3 {
                for knot in -2...2 {
                    for lean in [-0.5, 0.5] as [CGFloat] where abs(CGFloat(knot) + lean) <= 2 {
                        let straight = CGFloat(knot), askew = straight + lean
                        path.move(to: spot(row, row % 2 == 0 ? straight : askew))
                        path.addLine(to: spot(row + 1, row % 2 == 0 ? askew : straight))
                    }
                }
            }
        }
    }
}
