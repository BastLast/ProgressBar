import UIKit

/// A padlock whose code has been on the screen all along: the number of the level.
final class Level52: Level {
    private var digits: [Key] = []
    private var values = [0, 0]
    private var changed = 0.0, isWaiting = false
    private var frames: [UIView] = []
    private let lock = UIView(), shackle = Shape()

    override func build() {
        number.isHidden = true
        for (index, digit) in String(place).enumerated() {
            let box = framed(String(digit))
            frames.append(box)
            add(box, W / 2 + (CGFloat(index) - 0.5) * 96, barY / 2 + 2)
        }
        add(lock.sized(184, 158), W / 2, below)
        shackle.shape.fillColor = nil
        shackle.shape.strokeColor = paint.ink.cgColor
        shackle.shape.lineWidth = 12
        shackle.draw { path in
            path.move(to: CGPoint(x: -32, y: 40))
            path.addLine(to: CGPoint(x: -32, y: 0))
            path.addArc(withCenter: .zero, radius: 32, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addLine(to: CGPoint(x: 32, y: 40))
        }
        lock.addSubview(shackle)
        shackle.at(92, 38)
        let body = UIView(frame: CGRect(x: 0, y: 58, width: 184, height: 100))
        body.backgroundColor = paint.fill
        body.layer.cornerRadius = 28
        lock.addSubview(body)
        digits = values.indices.map { index in
            let digit = Key("0", paint, size: 42).named("digit\(index)")
            digit.sized(74, 76)
            digit.backgroundColor = paint.ground
            digit.label.textColor = paint.ink
            digit.layer.borderColor = paint.ink.cgColor
            digit.layer.borderWidth = 3
            digit.layer.cornerRadius = 16
            digit.onPress = { [unowned self, unowned digit] in
                self.values[index] = (self.values[index] + 1) % 10
                digit.title = String(self.values[index])
                self.roll(digit.label)
                self.changed = self.time
                self.isWaiting = true
            }
            body.addSubview(digit)
            return digit.at(92 + (CGFloat(index) - 0.5) * 86, 50)
        }
    }

    /// Framed as the digits of the padlock.
    private func framed(_ digit: String) -> UIView {
        let box = UIView().sized(86, 98)
        box.isUserInteractionEnabled = false
        box.layer.borderColor = paint.ink.cgColor
        box.layer.borderWidth = 3
        box.layer.cornerRadius = 16
        let label = Text(digit, Fonts.heavy(100), paint.ink).fit()
        box.addSubview(label)
        label.at(43, 49)
        return box
    }

    /// The new digit settles from below.
    private func roll(_ label: Text) {
        let roll = CABasicAnimation(keyPath: "transform.translation.y")
        roll.fromValue = 14
        roll.duration = 0.12
        label.layer.add(roll, forKey: "roll")
    }

    override func tick(_ dt: Double) {
        guard isWaiting else { return }
        let isRight = values.map(String.init).joined() == String(place)
        if isRight && time - changed > 0.2 {
            UIView.animate(withDuration: 0.18) { self.shackle.center.y -= 18 }
            filled = 100
        }
        if !isRight && time - changed > 1.5 {
            isWaiting = false
            // The shackle holds, and the number moves with the padlock: they go together
            shackle.hop(8)
            ([lock] + frames).forEach { shake($0) }
        }
    }
}

/// It rains on an umbrella that keeps the bar dry: turned inside out, it pours the rain into the bar.
final class Level53: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.drop, degree: degree) }

    private struct Drop { let view: UIView; var x: CGFloat, y: CGFloat, speed: CGFloat, isCaught = false }
    private static let wide: CGFloat = 150
    private var drops: [Drop] = []
    private var flip = 0.0, isFlipped = false, x: CGFloat = 0, from: CGFloat = 0
    private let canvas = Shape(), handle = Shape(), grip = Grip()
    private var roof: CGFloat { H * 0.5 }
    private var barAt: CGFloat { H - 56 }

    override func build() {
        bar.center.y = barAt
        number.font = Fonts.heavy(80)
        number.fit().at(barLeft + number.bounds.width / 2, 60)
        x = W / 2
        for _ in 0..<Int(W / 14) {
            let view = UIView().sized(3, 14)
            view.backgroundColor = paint.fill
            view.layer.cornerRadius = 1.5
            view.isUserInteractionEnabled = false
            addSubview(view)
            drops.append(Drop(view: view, x: .random(in: 20...W - 20), y: .random(in: -20...barAt), speed: .random(in: 420...560)))
        }
        handle.shape.strokeColor = paint.ink.cgColor
        handle.shape.fillColor = nil
        handle.shape.lineWidth = 6
        canvas.shape.fillColor = paint.mid.cgColor
        canvas.shape.strokeColor = paint.ink.cgColor
        canvas.shape.lineWidth = 4
        addSubview(handle)
        addSubview(canvas)
        grip.sized(320, 200).named("umbrella")
        add(grip, x, roof + 20)
        grip.onStart = { [unowned self] in self.from = $0.y }
        grip.onMove = { [unowned self] centre, finger in
            self.x = centre.x.clamped(self.barLeft + 90, self.barLeft + self.barWidth - 90)
            if self.from - finger.y > 55 && !self.isFlipped { self.isFlipped = true; self.tap(.medium) }
            if finger.y - self.from > 70 { self.isFlipped = false }
        }
        grip.onEnd = { [unowned self] _, _, _ in self.grip.at(self.x, self.roof + 20) }
        tick(0)
    }

    override func tick(_ dt: Double) {
        flip += ((isFlipped ? 1 : 0) - flip) * min(1, dt * 9)
        let f = CGFloat(flip), wide = Level53.wide, sway = CGFloat(sin(time * 3)) * 3 * (1 - f)
        let edge = roof - f * 40
        canvas.draw { path in
            path.move(to: CGPoint(x: self.x - wide, y: edge + sway))
            path.addQuadCurve(to: CGPoint(x: self.x + wide, y: edge - sway), controlPoint: CGPoint(x: self.x, y: edge - 140 + f * 250))
            path.addQuadCurve(to: CGPoint(x: self.x - wide, y: edge + sway), controlPoint: CGPoint(x: self.x, y: edge - 14 + f * 60))
        }
        handle.draw { path in
            if self.isFlipped {
                path.move(to: CGPoint(x: self.x, y: self.roof + 20))
                path.addLine(to: CGPoint(x: self.x, y: self.barAt - 18))
            } else {
                path.move(to: CGPoint(x: self.x, y: edge - 60))
                path.addLine(to: CGPoint(x: self.x, y: edge + 88))
                path.addArc(withCenter: CGPoint(x: self.x + 14, y: edge + 88), radius: 14, startAngle: .pi, endAngle: 0, clockwise: false)
            }
        }
        var caught = 0.0
        for index in drops.indices {
            drops[index].y += drops[index].speed * CGFloat(dt)
            var drop = drops[index]
            let isUnder = abs(drop.x - x) < wide, dome = pow((drop.x - x) / wide, 2)
            if isUnder && !drop.isCaught && drop.y < barAt - 20 {
                if isFlipped {
                    if drop.y > roof + 20 { drop.isCaught = true; drop.x = x + .random(in: -6...6) }
                } else if drop.y > edge - 68 * (1 - dome) {
                    drop.y = .random(in: -80...0)
                    drop.x = .random(in: 20...W - 20)
                }
            }
            if drop.y > barAt - 8 {
                if abs(drop.x - W / 2) < barWidth / 2 { caught += 0.2 }
                drop.isCaught = false
                drop.y = .random(in: -80...0)
                drop.x = .random(in: 20...W - 20)
            }
            drop.view.center = CGPoint(x: drop.x, y: drop.y)
            drops[index] = drop
        }
        // Turned over, it pours steadily; until then only what falls beside it reaches the bar
        if isFlipped && flip > 0.95 { filled += dt * 28 } else if filled < 24 { filled = min(24, filled + caught) }
    }
}

/// The hole the marble has to fall into is a real one: that of the camera. Twice.
final class Level54: Level {
    private let ball = UIView().sized(38, 38), halo = Shape()
    private var speed = SIMD2<Double>(), at = SIMD2<Double>()
    private var hole = CGPoint.zero, radius: CGFloat = 24
    private var isFalling = false, bumped = 0.0
    override var usesMotion: Bool { true }

    override func build() {
        ball.backgroundColor = paint.fill
        ball.layer.cornerRadius = 19
        ball.layer.borderWidth = 3
        ball.layer.borderColor = paint.ink.cgColor
        ball.isUserInteractionEnabled = false
        findCamera()
        add(ball, W / 2, below)
        at = [Double(W / 2), Double(below)]
    }

    /// The cut-out of the screen, where there is one; a lens is drawn at the same place elsewhere.
    private func findCamera() {
        let insets = window?.safeAreaInsets ?? .zero, inset = max(insets.left, insets.right)
        let onTheLeft = window?.windowScene?.interfaceOrientation != .landscapeLeft
        // Only when the canvas goes as far as the screen does, or nearly: some iPhones have a few points more
        let isWide = abs(whole.width - W) < 12, isIsland = isWide && inset >= 51, isNotch = isWide && inset >= 40 && !isIsland
        let deep = isIsland ? inset - 29 : isNotch ? 16 : 0
        let long: CGFloat = isIsland ? 126 : isNotch ? 160 : 0, thick: CGFloat = isIsland ? 37 : isNotch ? 32 : 44
        let isReal = isIsland || isNotch, x = isReal ? deep / zoom : 46, size = isReal ? zoom : 1
        hole = CGPoint(x: !isReal ? (onTheLeft ? x : W - x) : onTheLeft ? whole.minX + x : whole.maxX - x, y: H / 2)
        let half = CGSize(width: (thick / 2 + 7) / size, height: (max(long, thick) / 2 + 7) / size)
        radius = half.width
        halo.shape.strokeColor = paint.fill.cgColor
        halo.shape.fillColor = nil
        halo.shape.lineWidth = 4
        halo.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -half.width, y: -half.height, width: half.width * 2, height: half.height * 2), cornerRadius: half.width)) }
        add(halo, hole.x, hole.y)
        if !isReal {
            let lens = Shape(fill: paint.ink), glass = Shape(fill: paint.ground), glint = Shape(fill: paint.ink)
            lens.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -22, y: -22, width: 44, height: 44))) }
            glass.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -14, y: -14, width: 28, height: 28))) }
            glint.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -8, y: -8, width: 8, height: 8))) }
            for part in [lens, glass, glint] { add(part, hole.x, hole.y) }
        }
        idle(halo) { let s = 1 + CGFloat(1 - cos($0 * 2 * .pi / 1.4)) * 0.06; return .init(scaleX: s, y: s) }
    }

    /// Pushed with a finger, it only trembles.
    override func down(_ p: CGPoint) { if p.distance(to: ball.center) < 60 { ball.shakeSideways(5) } }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard !isFalling, dt > 0 else { return }
        #if DEBUG
        let to = SIMD2(Double(hole.x), Double(hole.y)) - at
        FakeSensors.wanted = (to / 120 - speed / 160).clamped(lowerBound: [-1, -1], upperBound: [1, 1])
        #endif
        speed += SIMD2(-motion.up.x, motion.up.y) * 1500 * dt
        speed *= exp(-dt * 0.9)
        at += speed * dt
        let edge = 19.0, right = Double(W) - edge, bottom = Double(H) - edge
        // It bounces on the sides, so it is never lost
        if at.x < edge || at.x > right { bump(speed.x); speed.x *= -0.45; at.x = at.x.clamped(edge, right) }
        if at.y < edge || at.y > bottom { bump(speed.y); speed.y *= -0.45; at.y = at.y.clamped(edge, bottom) }
        ball.center = CGPoint(x: at.x, y: at.y)
        if ball.center.distance(to: hole) < max(26, radius) { fall() }
    }

    private func bump(_ speed: Double) {
        guard abs(speed) > 120, time - bumped > 0.15 else { return }
        bumped = time
        tap()
    }

    private func fall() {
        isFalling = true
        tap(.medium)
        UIView.animate(withDuration: 0.25) {
            self.ball.center = self.hole
            self.ball.transform = .init(scaleX: 0.05, y: 0.05)
        }
        after(0.3) { [unowned self] in
            self.filled += 50
            guard !self.isWon else { self.ball.isHidden = true; return }
            self.at = [Double(self.hole.x < self.W / 2 ? self.W * 0.75 : self.W * 0.25), Double(self.below)]
            self.speed = .zero
            self.ball.center = CGPoint(x: self.at.x, y: self.at.y)
            UIView.animate(withDuration: 0.2) { self.ball.transform = .identity }
            self.isFalling = false
        }
    }
}

/// The clock of the game is wrong: set it to the time it is.
final class Level58: Level {
    private enum Hand { case hours, minutes }
    /// Read here so that a test may choose the time.
    var now: () -> Date = Date.init
    private var minutes = 0.0, right = 0.0
    private var held: Hand?, last = 0.0
    private(set) var middle = CGPoint.zero
    private var radius: CGFloat = 0
    private let hours = Shape(), long = Shape(), seconds = Shape()
    private var reading: Text!

    /// Minutes since noon or midnight.
    private var wanted: Double {
        let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: now())
        return Double(parts.hour! % 12 * 60 + parts.minute!) + Double(parts.second!) / 60
    }

    private var off: Double {
        let away = abs(minutes - wanted)
        return min(away, 720 - away)
    }

    override func build() {
        bar.center.y = H - 30
        number.font = Fonts.heavy(76)
        number.fit().at(barLeft + number.bounds.width / 2, 58)
        radius = min(150, (H - 118) / 2)
        // Leaves the clues their corner
        middle = CGPoint(x: min(W / 2, barLeft + barWidth - 242 - radius), y: (H - 118) / 2 + 16)
        minutes = (wanted + .random(in: 185...535)).truncatingRemainder(dividingBy: 720)
        let dial = Shape(stroke: paint.ink, width: 5), marks = Shape(stroke: paint.ink, width: 4)
        dial.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -self.radius, y: -self.radius, width: self.radius * 2, height: self.radius * 2))) }
        marks.draw { path in
            for hour in 0..<12 {
                let turn = CGFloat(hour) * .pi / 6, from = self.radius - 12, to = from - (hour % 3 == 0 ? 18 : 9)
                path.move(to: CGPoint(x: sin(turn) * from, y: -cos(turn) * from))
                path.addLine(to: CGPoint(x: sin(turn) * to, y: -cos(turn) * to))
            }
        }
        let hands: [(Shape, UIColor, CGFloat, CGFloat, CGFloat)] = [
            (hours, paint.ink, 13, 0, radius * 0.5), (long, paint.fill, 7, 0, radius * 0.8), (seconds, paint.ink, 2, -18, radius * 0.85)
        ]
        add(dial, middle.x, middle.y)
        add(marks, middle.x, middle.y)
        for (hand, color, width, from, to) in hands {
            hand.shape.strokeColor = color.cgColor
            hand.shape.lineWidth = width
            hand.draw { $0.move(to: CGPoint(x: 0, y: -from)); $0.addLine(to: CGPoint(x: 0, y: -to)) }
            add(hand, middle.x, middle.y)
        }
        reading = Text("00:00", .monospacedDigitSystemFont(ofSize: 30, weight: .bold), paint.ink).fit()
        reading.sized(130, 40)
        reading.named("reading")
        add(reading, middle.x, middle.y + radius + 28)
        tick(0)
    }

    private func angle(_ p: CGPoint) -> Double { atan2(Double(p.x - middle.x), Double(middle.y - p.y)) }

    override func down(_ p: CGPoint) {
        let away = p.distance(to: middle)
        guard away < radius + 34 else { return }
        last = angle(p)
        func gap(_ turn: Double) -> Double { let d = last - turn; return abs(atan2(sin(d), cos(d))) }
        let isHours = away < radius * 0.62 && gap(minutes / 720 * 2 * .pi) < gap(minutes / 60 * 2 * .pi)
        held = isHours ? .hours : .minutes
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        let now = angle(p), turned = atan2(sin(now - last), cos(now - last))
        last = now
        minutes = (minutes + turned / (2 * .pi) * (held == .hours ? 720 : 60) + 720).truncatingRemainder(dividingBy: 720)
    }

    override func up(_ p: CGPoint) {
        if held != nil && off > 4 { seconds.shakeSideways(6); tap() }
        held = nil
    }

    override func tick(_ dt: Double) {
        func turn(_ share: Double) -> CGAffineTransform { .init(rotationAngle: CGFloat(share * 2 * .pi)) }
        hours.transform = turn(minutes / 720)
        long.transform = turn(minutes / 60)
        seconds.transform = turn(Double(Calendar.current.component(.second, from: now())) / 60)
        reading.set(String(format: "%d:%02d", minutes < 60 ? 12 : Int(minutes) / 60, Int(minutes) % 60))
        right = off <= 4 ? right + dt : 0
        filled = right * 100
    }
}

/// The zero of the number is a basket: throw the ball into it, three times.
final class Level60: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.net) }

    private let ball = Grip()
    private var speed: CGPoint?
    private var home = CGPoint.zero, hoop = CGPoint.zero
    /// How far from the middle still counts, more and more after each miss.
    private var help: CGFloat = 32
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

    /// The hand gives the direction, the strength is only asked to be enough. Thrown straight at the hoop, the
    /// ball goes through it, although it curves on its way: nobody aims beside what they look at.
    private func throwBall(_ hand: CGPoint) {
        let rise = ball.center.y - hoop.y, across = hoop.x - ball.center.x, needed = sqrt(2 * 900 * (rise + 46))
        let up = (-hand.y * 0.8).clamped(needed, needed * 1.2)
        let flight = (up + sqrt(up * up - 2 * 900 * rise)) / 900
        let aim = (hand.x / -hand.y) / (across / rise)
        speed = CGPoint(x: across / flight * aim.clamped(-3, 3), y: -up)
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
            if ball.center.distance(to: hoop) < help {
                self.speed = nil
                score()
                return
            }
        }
        self.speed = speed
        if ball.center.y > H + 40 {
            help += 10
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

/// The phone rings, and one forgets that it is a phone: hold it to your ear.
///
/// The sensor above the screen says when an ear is there, but an iPhone may keep it asleep while a game lies on
/// its side, and an iPad has none: holding it still, upright and turned, as one does at the ear, counts too.
final class Level61: Level {
    /// The end is only murmured: an ear is there.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .win ? 0.25 : 0 }

    private let handset = Shape()
    private var waves: [Shape] = []
    /// How long the handset still has to fall back, from 1 to 0.
    private var lifted = 0.0
    private var first: SIMD3<Double>?, up = SIMD3<Double>(0, 0.5, 0.87)
    private var standing: Standing?, raised = 0.0
    private var near = 0.0, upright = 0.0, ring = 0.6
    /// Where the telephone stands.
    private var ground: CGFloat { below + 46 }
    override var usesMotion: Bool { true }

    override func build() {
        waves = (0..<4).map { _ in add(Shape(stroke: paint.ink, width: 5), W / 2, ground - 58) }
        waves.forEach { $0.shape.fillColor = nil }
        add(telephone(), W / 2, ground)
        // Edged with the ground, to stand out from the telephone where both have one colour
        handset.shape.strokeColor = paint.ground.cgColor
        handset.shape.lineWidth = 10
        handset.draw(outline)
        let inside = Shape(fill: paint.fill)
        inside.draw(outline)
        handset.addSubview(inside)
        add(handset, W / 2, ground - 78)
        game.sensors.watchProximity(true)
    }

    /// An old one, with its dial. Its origin is the middle of its foot.
    private func telephone() -> UIView {
        let body = Shape(fill: paint.ink), hooks = Shape(stroke: paint.ink, width: 9), dial = Shape(fill: paint.ground), holes = Shape(fill: paint.ink)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func dot(_ path: UIBezierPath, _ centre: CGPoint, _ radius: CGFloat) {
            path.append(UIBezierPath(ovalIn: CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2)))
        }
        body.draw { path in
            path.move(to: p(-34, -66))
            path.addLine(to: p(34, -66))
            path.addCurve(to: p(72, -16), controlPoint1: p(48, -66), controlPoint2: p(50, -46))
            path.addCurve(to: p(62, 0), controlPoint1: p(80, -4), controlPoint2: p(74, 0))
            path.addLine(to: p(-62, 0))
            path.addCurve(to: p(-72, -16), controlPoint1: p(-74, 0), controlPoint2: p(-80, -4))
            path.addCurve(to: p(-34, -66), controlPoint1: p(-50, -46), controlPoint2: p(-48, -66))
            path.close()
        }
        hooks.draw { path in
            for side in [-1, 1] as [CGFloat] {
                path.move(to: p(side * 26, -66))
                path.addLine(to: p(side * 32, -76))
            }
        }
        dial.draw { dot($0, p(0, -31), 25) }
        holes.draw { path in
            dot(path, p(0, -31), 8)
            for hole in 0...8 {
                let angle = (CGFloat(hole) * 34 + 40) * .pi / 180
                dot(path, p(cos(angle) * 17, -31 + sin(angle) * 17), 3.4)
            }
        }
        for part in [hooks, dial, holes] { body.addSubview(part) }
        return body
    }

    /// The handset, around the middle of its handle.
    private func outline(_ path: UIBezierPath) {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        path.move(to: p(-88, 14))
        path.addCurve(to: p(0, -36), controlPoint1: p(-94, -34), controlPoint2: p(-46, -36))
        path.addCurve(to: p(88, 14), controlPoint1: p(46, -36), controlPoint2: p(94, -34))
        path.addQuadCurve(to: p(80, 21), controlPoint: p(87, 21))
        path.addLine(to: p(54, 21))
        path.addQuadCurve(to: p(46, 14), controlPoint: p(47, 21))
        path.addCurve(to: p(0, -8), controlPoint1: p(44, -6), controlPoint2: p(30, -8))
        path.addCurve(to: p(-46, 14), controlPoint1: p(-30, -8), controlPoint2: p(-44, -6))
        path.addQuadCurve(to: p(-54, 21), controlPoint: p(-47, 21))
        path.addLine(to: p(-80, 21))
        path.addQuadCurve(to: p(-88, 14), controlPoint: p(-87, 21))
        path.close()
    }

    /// Twice, then a silence.
    private var isRinging: Bool { let beat = time.truncatingRemainder(dividingBy: 3); return lifted == 0 && (beat < 0.6 || (beat > 0.9 && beat < 1.5)) }

    /// The handset jumps on its hooks, and the noise spreads on both sides.
    private func drawRinging() {
        let high = CGFloat(sin(lifted * .pi)), jump = isRinging ? CGFloat(abs(sin(time * 40))) * 4 : 0
        handset.transform = CGAffineTransform(translationX: high * 14, y: -high * 34 - jump).rotated(by: isRinging ? CGFloat(sin(time * 47)) * 0.087 : high * -0.24)
        for (index, wave) in waves.enumerated() {
            wave.isHidden = !isRinging
            guard isRinging else { continue }
            let away = 104 + CGFloat(index / 2) * 20 + CGFloat((time * 60).truncatingRemainder(dividingBy: 20)), start: CGFloat = index % 2 == 0 ? -0.45 : .pi - 0.45
            wave.alpha = 1 - (away - 104) / 40
            wave.draw { $0.addArc(withCenter: .zero, radius: away, startAngle: start, endAngle: start + 0.9, clockwise: true) }
        }
    }

    override func closed() { super.closed(); game.sensors.watchProximity(false) }

    override func down(_ p: CGPoint) {
        // Picked up with a finger, the handset falls back
        if lifted == 0 && abs(p.x - W / 2) < 104 && p.y > ground - 128 && p.y < ground + 14 { lifted = 1 }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        up = motion.held
        if first == nil && time > 0.5 { first = up; standing = Standing(motion) }
        raised = standing?.share(motion) ?? 0
    }

    override func tick(_ dt: Double) {
        lifted = max(0, lifted - dt / 0.7)
        drawRinging()
        ring -= dt
        if ring <= 0 && isRinging && !game.sensors.isNear { ring = 0.12; tap(.heavy) }
        guard let first else {
            if isRinging { Sounds.shared.play(.ring) }
            return
        }
        let turned = acos((first * up).sum().clamped(-1, 1)) * 180 / .pi
        // Near something and turned since it arrived: a hand on the sensor is not an ear
        near = game.sensors.isNear && turned > 35 && abs(up.z) < 0.9 ? near + dt : 0
        upright = raised > 0.6 && abs(up.z) < 0.75 && turned > 35 ? upright + dt : 0
        // Silent as soon as it is picked up
        if isRinging && turned < 20 && !game.sensors.isNear { Sounds.shared.play(.ring) }
        filled = max(near / 1.5, upright / 2.5) * 100
        if isWon { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }
}

/// The button is only a reflection in the water: press above, where it should be. Three times.
final class Level62: Level {
    private let wide: CGFloat = 104, high: CGFloat = 56
    private var spots: [CGPoint] = [], spot = 0
    private let pool = UIView(), twin = UIView(), button = UIView()
    private var wave = 0.0, push = 0.0

    override func build() {
        // On the left, where neither the number nor the clues are
        spots = [CGPoint(x: W * 0.24, y: barY - 54), CGPoint(x: W * 0.14, y: barY - 100), CGPoint(x: W * 0.33, y: barY - 76)]
        pool.frame = CGRect(x: 0, y: barY, width: W, height: H - barY)
        pool.clipsToBounds = true
        pool.isUserInteractionEnabled = false
        let water = CAGradientLayer()
        water.frame = pool.bounds
        water.colors = [paint.ink.over(paint.ground, 0.2).cgColor, paint.ground.cgColor]
        pool.layer.addSublayer(water)
        insertSubview(pool, belowSubview: bar)
        let copy = Text(String(place), Fonts.heavy(100), paint.ink, kern: -4).fit()
        copy.isAccessibilityElement = false
        twin.sized(copy.bounds.width, copy.bounds.height)
        twin.addSubview(copy)
        copy.at(twin.bounds.midX, twin.bounds.midY)
        twin.alpha = 0.45
        pool.addSubview(twin)
        twin.center = CGPoint(x: W / 2, y: barY - number.center.y)
        button.sized(wide, high)
        button.backgroundColor = paint.fill
        button.layer.cornerRadius = 20
        let plus = Text("+", Fonts.heavy(22), paint.onFill).fit()
        button.addSubview(plus)
        plus.at(wide / 2, high / 2)
        button.alpha = 0.6
        pool.addSubview(button)
        tick(0)
    }

    override func down(_ p: CGPoint) {
        guard spot < 3 else { return }
        let to = spots[spot]
        if abs(p.x - to.x) < wide / 2 + 16 && abs(p.y - to.y) < high / 2 + 14 {
            // The reflection sinks under the finger: that is the proof
            push = 1
            tap()
            filled += 34
            after(0.28) { [unowned self] in self.spot = min(2, self.spot + 1) }
        } else if p.y > barY {
            wave = 1
        }
    }

    override func tick(_ dt: Double) {
        wave *= exp(-dt * 2)
        push *= exp(-dt * 9)
        let sway = CGFloat(sin(time * 1.7) * 0.03 + sin(time * 19) * wave * 0.28), to = spots[spot]
        button.center = CGPoint(x: to.x + CGFloat(sin(time * 1.3)) * 2, y: barY - to.y)
        let size = 1 - CGFloat(push) * 0.16
        button.transform = CGAffineTransform(a: size, b: 0, c: sway, d: -size, tx: 0, ty: 0)
        twin.transform = CGAffineTransform(a: 1, b: 0, c: sway / 2, d: -1, tx: 0, ty: 0)
    }
}

/// The screen is only a sticker laid on the real level: peel it off by the corner that curls up.
final class Level63: Level {
    private let sheet = UIView(), flap = Shape(), shade = Shape(), grip = Grip()
    private let mask63 = CAShapeLayer()
    private var pulled: CGFloat = 40, isPeeling = false, sheetFrame = CGRect.zero

    override func build() {
        // What lies under it is already won
        bar.set(100, animated: false)
        // Clear of the way back to the menu
        sheetFrame = CGRect(x: 48, y: 14, width: W - 96, height: H - 28)
        sheet.frame = sheetFrame
        sheet.backgroundColor = paint.ground
        sheet.layer.borderColor = paint.line.cgColor
        sheet.layer.borderWidth = 2
        sheet.isUserInteractionEnabled = false
        let copy = Text(String(place), Fonts.heavy(100), paint.ink, kern: -4).fit(), track = Bar(paint).sized(barWidth, 16)
        let button = Key("+", paint)
        for (view, y) in [(copy, number.center.y), (track, barY), (button, below)] as [(UIView, CGFloat)] {
            sheet.addSubview(view)
            view.at(W / 2 - 48, y - 14)
            view.isAccessibilityElement = false
        }
        addSubview(sheet)
        sheet.layer.mask = mask63
        shade.shape.fillColor = paint.ink.withAlphaComponent(0.25).cgColor
        flap.shape.fillColor = paint.pale.cgColor
        flap.shape.strokeColor = paint.ground.cgColor
        flap.shape.lineWidth = 2
        addSubview(shade)
        addSubview(flap)
        grip.sized(150, 150).named("corner")
        add(grip, sheetFrame.maxX - 45, sheetFrame.maxY - 45)
        grip.onMove = { [unowned self] _, finger in
            self.pulled = ((self.sheetFrame.maxX - finger.x) + max(0, self.sheetFrame.maxY - finger.y)).clamped(40, self.far)
            self.lay()
        }
        grip.onEnd = { [unowned self] _, _, _ in
            if self.pulled > self.W * 0.55 { self.isPeeling = true; Sounds.shared.play(.peel); self.grip.isUserInteractionEnabled = false; self.tap(.medium) }
        }
        lay()
    }

    /// Pulled that far, nothing of the sheet is left.
    private var far: CGFloat { sheetFrame.width + sheetFrame.height + 20 }

    /// The button is printed: pressing it only makes the sheet buckle.
    override func down(_ p: CGPoint) { pulled = max(pulled, 110); sheet.hop(4, 0.2) }

    override func tick(_ dt: Double) {
        if isPeeling {
            pulled += CGFloat(dt) * 2600
            if pulled >= far { sheet.isHidden = true; flap.isHidden = true; shade.isHidden = true; filled = 100 }
        } else if !grip.isHeld {
            let rest = 44 + CGFloat(max(0, sin(time * 2.4))) * 22
            pulled += (rest - pulled) * CGFloat(min(1, dt * 5))
        }
        lay()
    }

    /// The sheet is folded along a line at 45 degrees: x + y = the far corner less what was pulled.
    private func lay() {
        let box = CGRect(origin: .zero, size: sheetFrame.size), sum = box.width + box.height - pulled
        let corners = [CGPoint.zero, CGPoint(x: box.maxX, y: 0), CGPoint(x: box.maxX, y: box.maxY), CGPoint(x: 0, y: box.maxY)]
        var kept: [CGPoint] = [], folded: [CGPoint] = []
        for (index, a) in corners.enumerated() {
            let b = corners[(index + 1) % 4], da = a.x + a.y - sum, db = b.x + b.y - sum
            if da <= 0 { kept.append(a) } else { folded.append(a) }
            if (da <= 0) != (db <= 0) {
                let share = da / (da - db), cross = CGPoint(x: a.x + (b.x - a.x) * share, y: a.y + (b.y - a.y) * share)
                kept.append(cross)
                folded.append(cross)
            }
        }
        func outline(_ points: [CGPoint], _ move: (CGPoint) -> CGPoint) -> CGPath {
            let path = UIBezierPath()
            for (index, point) in points.map(move).enumerated() { if index == 0 { path.move(to: point) } else { path.addLine(to: point) } }
            if !points.isEmpty { path.close() }
            return path.cgPath
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mask63.path = outline(kept) { $0 }
        CATransaction.commit()
        // Mirrored across the fold, in the coordinates of the screen
        let shift = sheetFrame.origin
        flap.shape.path = outline(folded) { CGPoint(x: sum - $0.y, y: sum - $0.x) + shift }
        shade.shape.path = outline(folded) { CGPoint(x: sum - $0.y, y: sum - $0.x) + shift + CGPoint(x: -7, y: -5) }
    }
}

/// The arrow of a computer is what clicks, not the finger: slide to move it, touch to click. Three buttons.
final class Level65: Level {
    private lazy var button = Key("+", paint)
    private let arrow = Shape()
    private var tip = CGPoint.zero, from: (finger: CGPoint, tip: CGPoint)?
    private var travelled: CGFloat = 0
    private var spots: [CGPoint] = []

    override func build() {
        spots = [CGPoint(x: W * 0.27, y: below + 20), CGPoint(x: W * 0.55, y: below - 20)]
        button.isUserInteractionEnabled = false
        button.layer.borderColor = paint.ink.cgColor
        add(button, W * 0.76, below)
        arrow.shape.fillColor = paint.ink.cgColor
        arrow.shape.strokeColor = paint.ground.cgColor
        arrow.shape.lineWidth = 2.5
        arrow.draw { path in
            for (index, point) in [(0, 0), (0, 32), (8, 25), (13, 37), (20, 34), (14, 23), (25, 23)].enumerated() {
                let to = CGPoint(x: point.0, y: point.1)
                if index == 0 { path.move(to: to) } else { path.addLine(to: to) }
            }
            path.close()
        }
        tip = CGPoint(x: W * 0.2, y: below - 50)
        add(arrow, tip.x, tip.y)
        arrow.layer.zPosition = 5
    }

    private var isOver: Bool { button.frame.contains(tip) }

    override func down(_ p: CGPoint) {
        from = (p, tip)
        travelled = 0
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        travelled = max(travelled, p.distance(to: from.finger))
        guard travelled > 6 else { return }
        tip = CGPoint(x: (from.tip.x + (p.x - from.finger.x) * 1.3).clamped(4, W - 12), y: (from.tip.y + (p.y - from.finger.y) * 1.3).clamped(4, H - 12))
        arrow.center = tip
        button.layer.borderWidth = isOver ? 4 : 0
    }

    override func up(_ p: CGPoint) {
        defer { from = nil }
        guard from != nil, travelled <= 8 else { return }
        // The click is over there, at the tip
        arrow.beat(0.8, 0.2)
        Sounds.shared.play(.click)
        let ripple = Shape(stroke: paint.ink, width: 3)
        ripple.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -34, y: -34, width: 68, height: 68))) }
        add(ripple, tip.x, tip.y)
        ripple.transform = .init(scaleX: 0.2, y: 0.2)
        UIView.animate(withDuration: 0.7, animations: { ripple.transform = .init(scaleX: 1.3, y: 1.3); ripple.alpha = 0 },
                       completion: { _ in ripple.removeFromSuperview() })
        guard isOver else { return }
        tap()
        button.beat(0.9, 0.15)
        filled += 34
        if !isWon, !spots.isEmpty {
            let to = spots.removeFirst()
            UIView.animate(withDuration: 0.15) { self.button.center = to }
            button.layer.borderWidth = 0
        }
    }
}
