import UIKit

/// The two digits of the number have swapped places: put them back.
final class Level71: Level {
    private var digits: [Grip] = [], homes: [CGPoint] = []
    private var picked: Grip?
    private var rest: Double?

    override func build() {
        number.isHidden = true
        let shown = String(place).reversed().map(String.init), y = barY / 2 + 2, half: CGFloat = 33
        homes = [CGPoint(x: W / 2 - half, y: y), CGPoint(x: W / 2 + half, y: y)]
        for (index, digit) in shown.enumerated() {
            let grip = Grip().sized(66, 116).named("digit\(index)"), label = Text(digit, Fonts.heavy(100), paint.ink).fit()
            grip.addSubview(label)
            label.at(33, 58)
            grip.isAccessibilityElement = true
            grip.accessibilityLabel = digit
            digits.append(grip)
            // The right number is seen for a moment, then its digits cross
            add(grip, homes[1 - index].x, y)
            UIView.animate(withDuration: 0.55, delay: 0.6, options: [.allowUserInteraction, .curveEaseInOut]) { grip.center = self.homes[index] }
            idle(label) { t in
                let breath = CGFloat(max(0, sin((t + Double(index) * 0.85) * 2 * .pi / 1.7))) * 5
                // After a while, they make as if to cross
                let cross = t > 7 ? CGFloat(max(0, sin(t * 2 * .pi / 1.6))) * 14 : 0
                return .init(translationX: index == 0 ? cross : -cross, y: -breath)
            }
            grip.onStart = { [unowned self] _ in self.bringSubviewToFront(grip) }
            grip.onEnd = { [unowned self] centre, _, moved in self.release(index, centre, moved, label) }
        }
    }

    private func release(_ index: Int, _ centre: CGPoint, _ moved: Bool, _ label: Text) {
        guard rest == nil else { return }
        let grip = digits[index], other = digits[1 - index]
        if moved {
            if index == 0 ? centre.x > homes[1].x - 24 : centre.x < homes[0].x + 24 { swap(); return }
            UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) { grip.center = self.homes[index] }
        } else if picked === other {
            swap()
        } else {
            // Touching one then the other swaps them too
            picked = grip
            grip.hop(12, 0.3)
            label.textColor = paint.mid
            after(1.6) { [unowned self] in
                label.textColor = self.paint.ink
                if self.picked === grip { self.picked = nil }
            }
        }
    }

    private func swap() {
        rest = time
        tap(.medium)
        digits.forEach { $0.isUserInteractionEnabled = false }
        UIView.animate(withDuration: 0.2) {
            self.digits[0].center = self.homes[1]
            self.digits[1].center = self.homes[0]
        }
    }

    override func tick(_ dt: Double) { if let rest, time - rest > 0.2 { filled += dt * 400 } }
}

/// Move while the eye is shut, freeze as soon as it opens.
final class Level72: Level {
    private enum Eye { case open, shut, warning, caught }
    private let ball = Grip(), lid = Shape(), white = Shape(), iris = UIView(), eye = UIView()
    private var state = Eye.open, left = 1.1, openness = 1.0
    private var x: CGFloat = 0, seen: CGFloat = 0, kept: CGFloat = 0, slack: CGFloat = 10, misses = 0
    private var from: CGFloat { barLeft + 14 }
    private var to: CGFloat { barLeft + barWidth - 14 }

    override func build() {
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        eye.isUserInteractionEnabled = false
        eye.sized(180, 120)
        add(eye, W / 2, barY / 2 - 4)
        white.shape.fillColor = paint.ink.cgColor
        iris.sized(46, 46)
        iris.backgroundColor = paint.ground
        iris.layer.cornerRadius = 23
        lid.shape.strokeColor = paint.ink.cgColor
        lid.shape.fillColor = nil
        lid.shape.lineWidth = 5
        for part in [white, iris, lid] as [UIView] { eye.addSubview(part) }
        x = from
        seen = x
        kept = x
        ball.sized(80, 80).named("ball")
        let round = UIView(frame: CGRect(x: 18, y: 18, width: 44, height: 44))
        round.backgroundColor = paint.ink
        round.layer.cornerRadius = 22
        round.layer.borderColor = paint.ground.cgColor
        round.layer.borderWidth = 3
        round.isUserInteractionEnabled = false
        ball.addSubview(round)
        add(ball, x, barY)
        ball.onMove = { [unowned self] centre, _ in self.push(centre.x.clamped(self.from, self.to)) }
        look()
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
        shake(ball)
        state = .caught
        left = 0.7
    }

    override func tick(_ dt: Double) {
        left -= dt
        if left <= 0 {
            switch state {
            case .open: state = .shut; left = .random(in: 0.9...1.9)
            case .shut: state = .warning; left = 0.45
            case .warning, .caught: state = .open; left = .random(in: 0.8...1.5); seen = x
            }
        }
        // Where a third was passed, one never goes back before it
        for third in [1, 2] as [CGFloat] { let mark = from + (to - from) * third / 3; if x > mark { kept = max(kept, mark) } }
        let goal = state == .shut ? 0 : state == .warning ? 0.28 + sin(time * 34) * 0.12 : 1
        openness += (goal - openness) * min(1, dt * 14)
        look()
        ball.center = CGPoint(x: x, y: barY)
        filled = Double((x - from) / (to - from)) * 101
    }

    private func look() {
        let open = CGFloat(openness) * 62
        func almond(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -84, y: 0))
            path.addQuadCurve(to: CGPoint(x: 84, y: 0), controlPoint: CGPoint(x: 0, y: -open * 1.6))
            path.addQuadCurve(to: CGPoint(x: -84, y: 0), controlPoint: CGPoint(x: 0, y: open * 1.6))
        }
        white.draw(almond)
        lid.draw(almond)
        for part in [white, lid] { part.at(90, 60) }
        iris.center = CGPoint(x: 90 + ((x - from) / (to - from) - 0.5) * 60, y: 60)
        iris.transform = .init(scaleX: 1, y: max(0.02, min(1, CGFloat(openness) * 1.1)))
        iris.alpha = openness < 0.12 ? 0 : 1
    }
}

/// Every mistake fills the bar: press the same button again and again, on purpose.
final class Level73: Level {
    private var last: Key?

    override func build() {
        filled = 50
        for (name, x) in [("left", barLeft + 52), ("right", barLeft + barWidth - 52)] {
            let key = Key("+", paint).named(name)
            key.onPress = { [unowned self, unowned key] in
                if key === self.last {
                    // The shake of a mistake, for what is none here
                    self.bar.shakeSideways()
                    self.tap(.medium)
                    self.filled += 13
                } else if self.last != nil {
                    self.filled -= 12
                    key.title = "−"
                    self.after(0.5) { key.title = "+" }
                }
                self.last = key
            }
            add(key, x, below)
        }
    }
}

/// A USB plug never goes in the first time, nor the second: turn it once more, and it does.
final class Level81: Level {
    private let plug = Grip(), socket = UIView(), inner = UIView()
    private var turns = 0, failed: [Int: Int] = [:]
    private var home: CGFloat = 0, stop: CGFloat = 0
    override var overflow: CGRect { socket.frame }

    override func build() {
        bar.isHidden = true
        let y = barY + 46, left = W * 0.52
        socket.frame = CGRect(x: left, y: y - 45, width: barLeft + barWidth - left, height: 90)
        socket.backgroundColor = paint.track
        socket.layer.borderColor = paint.mid.cgColor
        socket.layer.borderWidth = 5
        socket.layer.cornerRadius = 22
        socket.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        socket.clipsToBounds = true
        socket.isUserInteractionEnabled = false
        inner.backgroundColor = paint.fill
        inner.frame = CGRect(x: 0, y: 0, width: 0, height: 90)
        socket.addSubview(inner)
        addSubview(socket)
        plug.sized(226, 84).named("plug")
        let body = UIView(frame: CGRect(x: 0, y: 0, width: 150, height: 84))
        body.backgroundColor = paint.fill
        body.layer.cornerRadius = 16
        let metal = UIView(frame: CGRect(x: 150, y: 11, width: 76, height: 62))
        metal.backgroundColor = paint.pale
        metal.layer.borderColor = paint.ground.cgColor
        metal.layer.borderWidth = 2
        // Told apart by its holes and its mark, on one side only
        for hole in [CGRect(x: 24, y: 12, width: 14, height: 14), CGRect(x: 24, y: 36, width: 14, height: 14)] {
            let view = UIView(frame: hole)
            view.backgroundColor = paint.ground
            metal.addSubview(view)
        }
        let mark = symbol("arrow.triangle.branch", 26, paint.onFill)
        body.addSubview(mark)
        mark.at(72, 42)
        for part in [body, metal] { part.isUserInteractionEnabled = false; plug.addSubview(part) }
        var depth = CATransform3DIdentity
        depth.m34 = -1 / 700
        plug.layer.sublayerTransform = depth
        home = barLeft + 113
        stop = left - 113 + 16
        add(plug, home, y)
        plug.isAccessibilityElement = true
        plug.accessibilityLabel = text("plug")
        plug.onMove = { [unowned self] centre, _ in
            self.plug.center.x = centre.x.clamped(self.home - 20, self.stop)
        }
        plug.onEnd = { [unowned self] centre, _, moved in
            if moved { self.push(centre.x) } else { self.turn(body, metal, mark) }
        }
    }

    private func turn(_ parts: UIView...) {
        turns += 1
        tap()
        UIView.animate(withDuration: 0.15, delay: 0, options: .curveEaseIn, animations: {
            self.plug.transform = .init(scaleX: 1, y: 0.05)
        }, completion: { _ in
            parts[2].isHidden = self.turns % 2 == 1
            parts[1].subviews.forEach { $0.isHidden = self.turns % 2 == 1 }
            UIView.animate(withDuration: 0.15) { self.plug.transform = .identity }
        })
    }

    private func push(_ x: CGFloat) {
        guard x > stop - 24 else { back(); return }
        // Both sides have to fail, then one more turn does it
        guard failed.count == 2, turns > failed.values.max()! else {
            failed[turns % 2] = turns
            shake(plug)
            shake(socket)
            after(0.3) { [unowned self] in self.back() }
            return
        }
        plug.isUserInteractionEnabled = false
        tap(.heavy)
        UIView.animate(withDuration: 0.35) {
            self.plug.center.x = self.stop + 62
            self.inner.frame.size.width = self.socket.bounds.width
        }
        after(0.4) { [unowned self] in self.filled = 100 }
    }

    private func back() { UIView.animate(withDuration: 0.2, delay: 0, options: .allowUserInteraction) { self.plug.center.x = self.home } }
}

/// A zero is worth nothing, but two of them on the right side of the 1 make a hundred.
final class Level85: Level {
    private var zeros: [Grip] = [], homes: [CGPoint] = []
    private var left: [Grip] = [], right: [Grip] = []
    private var one: Text!, percent: Text!
    private var line: CGFloat = 0

    override func build() {
        number.font = Fonts.heavy(56)
        number.fit().at(W / 2, barY * 0.21)
        bar.center.y = barY * 0.56
        line = barY + 34
        one = title("1", 92, W / 2, line)
        percent = title("%", 70, W / 2 + 80, line)
        percent.textColor = paint.mid
        homes = [CGPoint(x: W * 0.24, y: H - 76), CGPoint(x: W * 0.76, y: H - 76)]
        for (index, home) in homes.enumerated() {
            let zero = Grip().sized(74, 100).named("zero\(index)"), label = Text("0", Fonts.heavy(92), paint.fill).fit()
            zero.addSubview(label)
            label.at(37, 50)
            zero.isAccessibilityElement = true
            zero.accessibilityLabel = "0"
            zeros.append(add(zero, home.x, home.y))
            zero.onStart = { [unowned self] _ in
                self.left.removeAll { $0 === zero }
                self.right.removeAll { $0 === zero }
                self.bringSubviewToFront(zero)
                self.lay()
            }
            zero.onEnd = { [unowned self] centre, _, _ in self.drop(zero, index, centre) }
        }
        lay()
    }

    private func drop(_ zero: Grip, _ index: Int, _ centre: CGPoint) {
        guard abs(centre.y - line) < 76, abs(centre.x - one.center.x) < 240 else {
            UIView.animate(withDuration: 0.18, delay: 0, options: .allowUserInteraction) { zero.center = self.homes[index] }
            return
        }
        if centre.x < one.center.x {
            left.insert(zero, at: 0)
            after(0.2) { [unowned self] in self.shake(zero) }
        } else {
            right.append(zero)
            tap()
        }
        lay()
    }

    private func lay() {
        let all: [UIView] = left + [one] + right, step: CGFloat = 60, start = W / 2 - CGFloat(all.count - 1) * step / 2
        UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) {
            for (index, digit) in all.enumerated() { digit.center = CGPoint(x: start + CGFloat(index) * step, y: self.line) }
            self.percent.center = CGPoint(x: start + CGFloat(all.count) * step + 12, y: self.line + 4)
        }
        filled = right.count == 2 ? 100 : right.count == 1 ? 10 : 1
    }
}

/// A wall stands on the right: leave by the left, and come back from the other side.
final class Level90: SwipeLevel {
    private let ball = UIView().sized(46, 46), twin = UIView().sized(46, 46)
    private var x: CGFloat = 0, speed: CGFloat = 0, hasBounced = false
    private var home: CGFloat { W * 0.39 }
    private var wall: CGFloat { W * 0.6 }
    private var hole: CGFloat { W * 0.81 }

    override func build() {
        let slide = Shape(stroke: paint.ink, width: 3), block = UIView().sized(26, 76), ring = Shape(stroke: paint.fill, width: 5)
        slide.draw { path in
            for y in [-38, 38] as [CGFloat] {
                path.move(to: CGPoint(x: -20, y: y))
                path.addLine(to: CGPoint(x: self.W + 20, y: y))
            }
        }
        add(slide, 0, below)
        block.backgroundColor = paint.ink
        block.isUserInteractionEnabled = false
        add(block, wall + 13, below)
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -27, y: -27, width: 54, height: 54))) }
        add(ring, hole, below)
        for one in [ball, twin] {
            one.backgroundColor = paint.fill
            one.layer.cornerRadius = 23
            one.isUserInteractionEnabled = false
            add(one, W * 2, below)
        }
        x = home
        tick(0)
    }

    override func swiped(_ toTheRight: Bool) {
        guard abs(speed) < 6 else { return }
        speed = toTheRight ? 1050 : -1050
        hasBounced = false
    }

    override func tick(_ dt: Double) {
        let step = CGFloat(dt)
        x += speed * step
        speed *= exp(-step * (speed > 0 || hasBounced ? 1.4 : 0.5))
        if speed > 0 && x > wall - 23 {
            x = wall - 23
            speed *= -0.62
            hasBounced = true
            shake(ball)
        }
        if abs(speed) < 25 { speed = 0 }
        // Bounced a little past the left edge, it shows at the right one: that is the clue
        if speed == 0 && x < home { x += (home - x) * min(1, step * 3) }
        ball.center.x = x
        twin.center.x = x + W + 46
        if x + W + 46 <= hole + 6 && !hasBounced {
            twin.center.x = hole
            filled = 100
        }
    }
}

/// The bar is a knotted lace: pulling on a loop tightens it, pulling on an end undoes it.
final class Level91: Level {
    private let lace = Shape(), knot = Shape()
    private var tight: CGFloat = 0, free: CGFloat = 0, isOpen = false
    private var from: (point: CGPoint, end: Bool)?
    private var middle: CGFloat { barY + 66 }
    private var low: CGFloat { barY + 150 }
    override var overflow: CGRect { bar.frame }

    override func build() {
        bar.isHidden = true
        lace.shape.strokeColor = paint.fill.cgColor
        lace.shape.fillColor = nil
        knot.shape.fillColor = paint.fill.cgColor
        knot.shape.strokeColor = paint.ground.cgColor
        knot.shape.lineWidth = 3
        add(lace, 0, 0)
        add(knot, 0, 0)
        lay()
    }

    override func down(_ p: CGPoint) {
        let ends = [CGPoint(x: W / 2 - 210, y: low), CGPoint(x: W / 2 + 210, y: low)]
        if ends.contains(where: { $0.distance(to: p) < 84 }) { from = (p, true) } else { from = p.distance(to: CGPoint(x: W / 2, y: middle)) < 190 ? (p, false) : nil }
    }

    override func move(_ p: CGPoint) {
        guard let from, !isOpen else { return }
        let far = p.distance(to: from.point)
        if from.end && far > 60 { isOpen = true; tap(.medium) }
        if !from.end && far > 40 {
            tight = min(1, tight + 0.34)
            self.from = nil
            shake(knot)
            lace.shakeSideways(6)
        }
    }

    override func up(_ p: CGPoint) { from = nil }

    override func tick(_ dt: Double) {
        if isOpen { free = min(1, free + CGFloat(dt) * 2.4) }
        lay()
        if free == 1 { bar.isHidden = false; bar.set(100, animated: false); lace.isHidden = true; knot.isHidden = true; filled = 100 }
    }

    private func lay() {
        let q = 1 - free, wide = 150 * q * (1 - tight * 0.45), high = 95 * q * (1 - tight * 0.3)
        let y = middle + (barY - middle) * free, sway = CGFloat(sin(time * 3)) * 6 * q, c = W / 2
        let reach = 210 + (barWidth / 2 - 8 - 210) * free, end = low + (barY - low) * free, bend = middle + 40 + (barY - middle - 40) * free
        lace.shape.lineWidth = 13 + free * 3
        lace.draw { path in
            path.move(to: CGPoint(x: c - reach, y: end + sway))
            path.addQuadCurve(to: CGPoint(x: c, y: y), controlPoint: CGPoint(x: c - 90 - 60 * self.free, y: bend))
            path.addCurve(to: CGPoint(x: c, y: y), controlPoint1: CGPoint(x: c - wide, y: y - high * 1.6), controlPoint2: CGPoint(x: c - wide * 1.7, y: y + high * 0.5))
            path.addCurve(to: CGPoint(x: c, y: y), controlPoint1: CGPoint(x: c + wide * 1.7, y: y + high * 0.5), controlPoint2: CGPoint(x: c + wide, y: y - high * 1.6))
            path.addQuadCurve(to: CGPoint(x: c + reach, y: end - sway), controlPoint: CGPoint(x: c + 90 + 60 * self.free, y: bend))
        }
        let size = (40 - tight * 12) * q
        knot.draw { path in
            guard size > 2 else { return }
            path.append(UIBezierPath(roundedRect: CGRect(x: c - size / 2, y: y - size / 2, width: size, height: size), cornerRadius: 8))
        }
    }
}

/// A cat sleeps on the bar. One does not move a cat, one makes it want to come: wiggle a finger further away.
final class Level97: Level {
    private let cat = UIView(), light = UIView().sized(16, 16)
    private var parts: [Shape] = []
    private var at = CGPoint.zero, finger: CGPoint?
    private var awake = 0.0, wiggled: CGFloat = 0, face: CGFloat = 1, purr = 0.0
    /// Seconds it was stroked while asleep, and since the finger last moved on it.
    private var stroked = 0.0, stroking = 1.0
    private var line: CGFloat { H - 104 }
    private let shift: CGFloat = 34

    override func build() {
        bar.center.y = line
        at = CGPoint(x: W / 2, y: line - shift)
        cat.isUserInteractionEnabled = false
        cat.isAccessibilityElement = true
        cat.accessibilityLabel = "🐈"
        addSubview(cat)
        for _ in 0..<4 { let part = Shape(); cat.addSubview(part); parts.append(part) }
        light.backgroundColor = paint.fill
        light.layer.cornerRadius = 8
        light.layer.borderColor = paint.ink.cgColor
        light.layer.borderWidth = 2
        light.isUserInteractionEnabled = false
        light.isHidden = true
        addSubview(light)
        lay()
    }

    override func down(_ p: CGPoint) {
        finger = p
        wiggled = 0
        // Pushed, it does not move: it purrs
        if isOnCat(p) { tap(.soft) }
    }

    private func isOnCat(_ p: CGPoint) -> Bool { abs(p.x - at.x) < 86 && abs(p.y - at.y) < 46 }

    override func move(_ p: CGPoint) {
        guard let before = finger else { return }
        finger = p
        wiggled += p.distance(to: before)
        if wiggled > 90 && !isOnCat(p) { awake = 1.4 }
        if isOnCat(p) && awake <= 0 { stroking = 0 }
        if isOnCat(p) && awake <= 0 && time - purr > 0.12 { purr = time; tap(.soft) }
    }

    override func up(_ p: CGPoint) { finger = nil; wiggled = 0 }

    override func tick(_ dt: Double) {
        awake -= dt
        stroking += dt
        if stroking < 0.3 && finger != nil && awake <= 0 && stroked < 5 {
            stroked += dt
            Sounds.shared.play(.purr)
            if stroked >= 5 { game.achievements.earn(.purr) }
        }
        light.isHidden = finger == nil
        if let finger {
            light.center = finger
            let to = CGPoint(x: finger.x - at.x, y: finger.y - 16 - at.y), far = hypot(to.x, to.y)
            // It stops with its nose on the light, not its belly
            if awake > 0 && hypot(to.x / 2.2, to.y) > 44 {
                let speed = min(340, far * 2.6) * CGFloat(dt)
                at = CGPoint(x: (at.x + to.x / far * speed).clamped(84, W - 84), y: (at.y + to.y / far * speed).clamped(60, H - 34))
                if abs(to.x) > 12 { face = to.x > 0 ? 1 : -1 }
            }
        }
        // Heavy as it is, the bar only fills once it is off
        let isOnBar = abs(at.y + shift - line) < 48
        filled += dt * (isOnBar ? -60 : 75)
        lay()
    }

    private func lay() {
        cat.center = at
        cat.transform = .init(scaleX: face, y: 1)
        let breath = CGFloat(sin(time * 2)) * 2, sleeps = awake <= 0
        let tail = CGFloat(sin(time * (sleeps ? 1.5 : 7))) * 12
        let (far, body, head, lines) = (parts[0], parts[1], parts[2], parts[3])
        far.shape.fillColor = nil
        far.shape.strokeColor = paint.mid.cgColor
        far.shape.lineWidth = 12
        body.shape.fillColor = paint.mid.cgColor
        head.shape.fillColor = paint.pale.cgColor
        lines.shape.fillColor = nil
        lines.shape.strokeColor = paint.ground.cgColor
        lines.shape.lineWidth = 3
        func triangle(_ path: UIBezierPath, _ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ c: (CGFloat, CGFloat)) {
            path.move(to: CGPoint(x: a.0, y: a.1))
            path.addLine(to: CGPoint(x: b.0, y: b.1))
            path.addLine(to: CGPoint(x: c.0, y: c.1))
            path.close()
        }
        if sleeps {
            far.draw { path in
                path.move(to: CGPoint(x: -72, y: 16))
                path.addQuadCurve(to: CGPoint(x: 38, y: 27), controlPoint: CGPoint(x: -10, y: 42 + tail / 4))
            }
            body.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -82, y: -28 - breath, width: 164, height: 60 + breath))) }
            head.draw { path in
                path.append(UIBezierPath(ovalIn: CGRect(x: 27, y: -20, width: 52, height: 50)))
                triangle(path, (32, -8), (36, -34), (54, -16))
                triangle(path, (54, -17), (72, -33), (75, -6))
            }
            lines.draw { path in
                for x in [42, 60] as [CGFloat] {
                    path.move(to: CGPoint(x: x - 1, y: 4))
                    path.addQuadCurve(to: CGPoint(x: x + 9, y: 4), controlPoint: CGPoint(x: x + 4, y: 11))
                }
                path.move(to: CGPoint(x: 51, y: 15))
                path.addLine(to: CGPoint(x: 55, y: 15))
            }
        } else {
            far.draw { path in
                path.move(to: CGPoint(x: -54, y: 0))
                path.addQuadCurve(to: CGPoint(x: -84, y: -50 + tail), controlPoint: CGPoint(x: -96, y: -18))
                for (x, y) in [(-40, 14), (-20, 18), (30, 18), (46, 14)] as [(CGFloat, CGFloat)] {
                    path.move(to: CGPoint(x: x, y: y))
                    path.addLine(to: CGPoint(x: x, y: 32))
                }
            }
            body.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -62, y: -20, width: 124, height: 48))) }
            head.draw { path in
                path.append(UIBezierPath(ovalIn: CGRect(x: 36, y: -40, width: 52, height: 50)))
                triangle(path, (42, -26), (44, -56), (62, -37))
                triangle(path, (62, -37), (80, -56), (84, -26))
            }
            lines.draw { path in
                for x in [53, 71] as [CGFloat] {
                    let to = self.finger.map { atan2($0.y - self.at.y + 16, ($0.x - self.at.x) * self.face - x) } ?? 0
                    path.append(UIBezierPath(ovalIn: CGRect(x: x - 6, y: -24, width: 12, height: 12)))
                    path.append(UIBezierPath(ovalIn: CGRect(x: x - 1.5 + cos(to) * 3, y: -19.5 + sin(to) * 3, width: 3, height: 3)))
                }
            }
        }
    }
}
