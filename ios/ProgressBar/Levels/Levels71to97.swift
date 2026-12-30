import UIKit

/// The two digits of the number have swapped places, and the bar is as full as the number says. Put them back: what
/// is still missing is the last digit, to be dropped into the bar. Only the place 95 lacks its own units to reach 100.
final class Level71: Level {
    private struct Digit { let value: Int, grip: Grip, label: Text }
    /// As they are written, from left to right.
    private var digits: [Digit] = []
    private var picked: Grip?, isDrunk = false
    private var y: CGFloat { barY / 2 + 2 }
    private var written: Int { digits[0].value * 10 + digits[1].value }

    private func home(_ index: Int) -> CGPoint { CGPoint(x: W / 2 + (index == 0 ? -33 : 33), y: y) }

    override func build() {
        number.isHidden = true
        for (index, value) in [place % 10, place / 10].enumerated() {
            let grip = Grip().sized(66, 116).named("digit\(index)"), label = Text(String(value), Fonts.heavy(100), paint.ink).fit()
            grip.addSubview(label)
            label.at(33, 58)
            grip.isAccessibilityElement = true
            grip.accessibilityLabel = label.text
            digits.append(Digit(value: value, grip: grip, label: label))
            add(grip, home(index).x, y)
            grip.onStart = { [unowned self] _ in self.bringSubviewToFront(grip) }
            grip.onEnd = { [unowned self] centre, _, moved in self.release(self.digits.firstIndex { $0.grip === grip }!, centre, moved) }
        }
        filled = Double(written)
    }

    private func release(_ index: Int, _ centre: CGPoint, _ moved: Bool) {
        guard !isDrunk, !isWon else { return }
        let digit = digits[index], other = home(1 - index).x
        if moved {
            if isInBar(centre) {
                if written + digit.value == 100 { drink(digit); return }
                shake()
            } else if abs(centre.x - other) < abs(centre.x - home(index).x) {
                swap()
                return
            }
            settle()
        } else if let picked, picked !== digit.grip {
            swap()
        } else {
            // Touching one then the other swaps them too
            picked = digit.grip
            digit.grip.hop(12, 0.3)
            digit.label.textColor = paint.mid
            after(1.6) { [unowned self] in
                digit.label.textColor = self.paint.ink
                if self.picked === digit.grip { self.picked = nil }
            }
        }
    }

    /// Once the digit touches the bar, or a little under it.
    private func isInBar(_ centre: CGPoint) -> Bool {
        centre.y + 36 > barY - 10 && centre.y < barY + 56 && centre.x > barLeft - 28 && centre.x < barLeft + barWidth + 28
    }

    /// Each digit where it is written.
    private func settle() {
        UIView.animate(withDuration: 0.2, delay: 0, options: .allowUserInteraction) {
            for (index, digit) in self.digits.enumerated() { digit.grip.center = self.home(index) }
        }
    }

    private func swap() {
        tap()
        picked = nil
        digits.reverse()
        settle()
        filled = Double(written)
    }

    /// Into what is still empty.
    private func drink(_ digit: Digit) {
        isDrunk = true
        digits.forEach { $0.grip.isUserInteractionEnabled = false }
        digit.label.textColor = paint.fill
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn) {
            digit.grip.center = CGPoint(x: self.barLeft + self.barWidth * CGFloat(100 + self.written) / 200, y: self.barY)
            digit.grip.transform = .init(scaleX: 0.1, y: 0.1)
        }
        after(0.3) { [unowned self] in
            digit.grip.isHidden = true
            self.filled = 100
        }
    }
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
                } else {
                    self.filled -= 13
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
    /// The key is a body 160 long, then its metal; it is held by the middle of both.
    private let plug = Grip(), key = UIView(), socket = UIView(), inner = UIView()
    private var turns = 0, failed: [Int: Int] = [:]
    private var home: CGFloat = 0, stop: CGFloat = 0
    override var overflow: CGRect { socket.frame }

    override func build() {
        bar.isHidden = true
        let y = barY + 46, left = W * 0.52
        plug.sized(226, 84).named("plug")
        key.frame = plug.bounds
        key.isUserInteractionEnabled = false
        plug.addSubview(key)
        let metal = UIView(frame: CGRect(x: 154, y: 19, width: 72, height: 46)), body = UIView(frame: CGRect(x: 0, y: 6, width: 160, height: 72))
        metal.backgroundColor = paint.pale
        metal.layer.cornerRadius = 4
        for hole in [13, 35] as [CGFloat] {
            let view = UIView().sized(11, 10).at(35, hole - 1)
            view.backgroundColor = paint.ground
            metal.addSubview(view)
        }
        body.backgroundColor = paint.fill
        body.layer.cornerRadius = 16
        let ring = Shape(fill: paint.ground)
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: 12, y: 30, width: 12, height: 12))) }
        body.addSubview(ring)
        // Told apart by its sign on one side, by the seam of its metal and its ridges on the other
        let sign = trident(), seam = UIView(frame: CGRect(x: 6, y: 22, width: 64, height: 2)), ridges = Shape(stroke: paint.onFill, width: 4)
        seam.backgroundColor = paint.ground
        ridges.draw { path in
            for ridge in 0...3 {
                path.move(to: CGPoint(x: 4 + ridge * 13, y: -16))
                path.addLine(to: CGPoint(x: 4 + ridge * 13, y: 16))
            }
        }
        metal.addSubview(seam)
        for mark in [sign, ridges] { body.addSubview(mark); mark.at(80, 36) }
        for part in [seam, ridges] { part.isHidden = true }
        key.addSubview(metal)
        key.addSubview(body)
        home = barLeft + 113
        stop = left - 113
        add(plug, home, y)
        // Over the key, which slides into it
        drawSocket(CGRect(x: left + 14, y: y - 46, width: barLeft + barWidth - left - 14, height: 92))
        plug.isAccessibilityElement = true
        plug.accessibilityLabel = text("plug")
        plug.onMove = { [unowned self] centre, _ in
            self.plug.center.x = centre.x.clamped(self.home - 20, self.stop)
        }
        plug.onEnd = { [unowned self] centre, _, moved in
            if moved { self.push(centre.x) } else { self.turn([sign], [seam, ridges]) }
        }
        // After two failures the key fidgets, as if to ask for one more try
        idle(key) { [unowned self] t in
            let isBegging = self.failed.count == 2 && self.turns == self.failed.values.max() && !self.plug.isHeld && self.plug.isUserInteractionEnabled
            return .init(rotationAngle: isBegging ? CGFloat(max(0, sin(t * 2.4) - 0.6) * sin(t * 42)) * 0.157 : 0)
        }
    }

    /// The sign of USB, around the middle of the body.
    private func trident() -> Shape {
        let branches = Shape(stroke: paint.onFill, width: 4), ends = Shape(fill: paint.onFill)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        branches.shape.fillColor = nil
        branches.draw { path in
            for line in [[p(-26, 0), p(48, 0)], [p(-10, 0), p(4, -14), p(20, -14)], [p(4, 0), p(18, 14), p(30, 14)]] {
                path.move(to: line[0])
                line.dropFirst().forEach(path.addLine)
            }
        }
        ends.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -35, y: -7, width: 14, height: 14)))
            path.append(UIBezierPath(ovalIn: CGRect(x: 17, y: -19, width: 10, height: 10)))
            path.append(UIBezierPath(rect: CGRect(x: 28, y: 9, width: 10, height: 10)))
            path.move(to: p(46, -8))
            path.addLine(to: p(60, 0))
            path.addLine(to: p(46, 8))
            path.close()
        }
        branches.addSubview(ends)
        return branches
    }

    /// Round at its far end, with a mouth where the key goes in.
    private func drawSocket(_ frame: CGRect) {
        socket.frame = frame
        socket.isUserInteractionEnabled = false
        let wide = frame.width, high = frame.height, outline = UIBezierPath()
        outline.move(to: CGPoint(x: 10, y: 0))
        outline.addArc(withCenter: CGPoint(x: wide - 24, y: 24), radius: 24, startAngle: -.pi / 2, endAngle: 0, clockwise: true)
        outline.addArc(withCenter: CGPoint(x: wide - 24, y: high - 24), radius: 24, startAngle: 0, endAngle: .pi / 2, clockwise: true)
        outline.addArc(withCenter: CGPoint(x: 10, y: high - 10), radius: 10, startAngle: .pi / 2, endAngle: .pi, clockwise: true)
        outline.addArc(withCenter: CGPoint(x: 10, y: 10), radius: 10, startAngle: .pi, endAngle: .pi * 1.5, clockwise: true)
        outline.close()
        let inside = UIView(frame: socket.bounds), mask = CAShapeLayer(), edge = Shape(stroke: paint.mid, width: 4)
        mask.path = outline.cgPath
        inside.layer.mask = mask
        inside.backgroundColor = paint.track
        inner.backgroundColor = paint.fill
        inner.frame = CGRect(x: 0, y: 0, width: 0, height: high)
        inside.addSubview(inner)
        edge.shape.fillColor = nil
        edge.draw { $0.append(outline) }
        let mouth = UIView(frame: CGRect(x: -18, y: 10, width: 20, height: 72)), slit = UIView(frame: CGRect(x: 0, y: 11, width: 8, height: 50))
        mouth.backgroundColor = paint.mid
        mouth.layer.cornerRadius = 6
        slit.backgroundColor = paint.ground
        slit.layer.cornerRadius = 3
        mouth.addSubview(slit)
        for part in [inside, edge, mouth] { socket.addSubview(part) }
        addSubview(socket)
    }

    private func turn(_ front: [UIView], _ back: [UIView]) {
        turns += 1
        tap()
        UIView.animate(withDuration: 0.15, delay: 0, options: .curveEaseIn, animations: {
            self.plug.transform = .init(scaleX: 1, y: 0.05)
        }, completion: { _ in
            front.forEach { $0.isHidden = self.turns % 2 == 1 }
            back.forEach { $0.isHidden = self.turns % 2 == 0 }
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
            self.plug.center.x = self.stop + 66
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
    private enum Part { case leftEnd, rightEnd, leftLoop, rightLoop }

    private let bow = UIView(), knot = Shape(), folds = Shape(), strain = Shape()
    /// The ends then the loops, from the left: each is edged with the ground, to tell what passes over from what passes under.
    private var laces: [(edge: Shape, inside: Shape)] = [], tips: [Shape] = []
    private var tight: CGFloat = 0, drawnTight: CGFloat = 0, squeeze: CGFloat = 0, free: CGFloat = 0, isOpen = false
    private var held: Part?, from = CGPoint.zero, pull = CGPoint.zero
    private var middle: CGFloat { barY + 92 }
    private var low: CGFloat { barY + 152 }
    /// How far the ends are from the knot, on each side.
    private let far: CGFloat = 205
    override var overflow: CGRect { bar.frame }

    override func build() {
        bar.isHidden = true
        bow.isUserInteractionEnabled = false
        add(bow, 0, 0)
        for index in 0..<4 {
            let edge = Shape(stroke: paint.ground, width: 23), inside = Shape(stroke: paint.fill, width: 16)
            for lace in [edge, inside] { lace.shape.fillColor = nil; bow.addSubview(lace) }
            laces.append((edge, inside))
            guard index < 2 else { continue }
            // The hard tip of a lace
            let tip = Shape(fill: paint.onFill)
            tip.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -5, y: -5, width: 10, height: 10))) }
            tips.append(tip)
            bow.addSubview(tip)
        }
        knot.shape.fillColor = paint.fill.cgColor
        knot.shape.strokeColor = paint.ground.cgColor
        knot.shape.lineWidth = 4
        folds.shape.strokeColor = paint.onFill.cgColor
        folds.shape.lineWidth = 2.5
        strain.shape.strokeColor = paint.ink.cgColor
        strain.shape.lineWidth = 4
        for part in [knot, folds, strain] { bow.addSubview(part) }
        lay()
    }

    override func down(_ p: CGPoint) {
        let isLeft = p.x < W / 2
        from = p
        if p.distance(to: CGPoint(x: W / 2 + (isLeft ? -far : far), y: low)) < 84 {
            held = isLeft ? .leftEnd : .rightEnd
        } else {
            held = p.y > barY - 40 && p.distance(to: CGPoint(x: W / 2, y: middle)) < 225 ? (isLeft ? .leftLoop : .rightLoop) : nil
        }
    }

    override func move(_ p: CGPoint) {
        guard let held, !isOpen else { return }
        let isEnd = held == .leftEnd || held == .rightEnd, length = p.distance(to: from)
        pull = p - from
        if isEnd && length > 60 { isOpen = true; tap(.medium) }
        if !isEnd && length > 40 {
            tight = min(1, tight + 0.34)
            squeeze = 1
            self.held = nil
            shake(bow)
        }
    }

    override func up(_ p: CGPoint) { held = nil }

    override func tick(_ dt: Double) {
        drawnTight += (tight - drawnTight) * CGFloat(1 - exp(-dt * 14))
        squeeze = max(0, squeeze - CGFloat(dt) * 2.5)
        if isOpen { free = min(1, free + CGFloat(dt) * 2.4) }
        // What was pulled springs back
        if held == nil || isOpen { let left = CGFloat(exp(-dt * 16)); pull = CGPoint(x: pull.x * left, y: pull.y * left) }
        lay()
        if free == 1 { bar.isHidden = false; bar.set(100, animated: false); bow.isHidden = true; filled = 100 }
    }

    /// How far this part is drawn after the finger.
    private func pulled(_ part: Part, _ share: CGFloat) -> CGPoint { held == part ? CGPoint(x: pull.x * share, y: pull.y * share) : .zero }

    private func lay() {
        let tied = 1 - free * free * (3 - 2 * free), straight = 1 - tied, reach = barWidth / 2
        let c = W / 2 + sin(squeeze * 25) * squeeze * 4 * tied, y = barY + (middle - barY) * tied
        let long = (1 - drawnTight * 0.42) * tied, high = (1 - drawnTight * 0.3) * tied, breath = CGFloat(sin(time * 1.6)) * 2
        for (index, side) in [-1, 1].enumerated() as EnumeratedSequence<[CGFloat]> {
            func p(_ x: CGFloat, _ below: CGFloat, _ by: CGPoint = .zero) -> CGPoint { CGPoint(x: c + side * x + by.x, y: y + below + by.y) }
            let drawn = pulled(index == 0 ? .leftEnd : .rightEnd, 0.8)
            let wag = CGFloat(sin(time * 3 + Double(side))) * 5 * tied
            let end = CGPoint(x: W / 2 + side * (far * tied + (reach - 8) * straight) + drawn.x, y: barY + (low - barY) * tied + wag + drawn.y)
            draw(index, tied) { path in
                path.move(to: p(0, 0))
                path.addCurve(to: end, controlPoint1: p(30 + 100 * straight, 52 * tied), controlPoint2: p(self.far * 0.55 * tied + reach * 0.6 * straight, 104 * tied))
            }
            tips[index].center = end
            tips[index].alpha = tied
            let by = pulled(index == 0 ? .leftLoop : .rightLoop, 0.7)
            draw(index + 2, tied) { path in
                path.move(to: p(0, 0))
                path.addCurve(to: p(206 * long, -26 * high, by), controlPoint1: p(70 * long, -112 * high), controlPoint2: p(236 * long, -118 * high + breath, by))
                path.addCurve(to: p(0, 0), controlPoint1: p(186 * long, 38 * high, by), controlPoint2: p(80 * long, 26 * high))
            }
        }
        drawKnot(CGPoint(x: c, y: y), tied)
    }

    private func draw(_ index: Int, _ tied: CGFloat, _ build: (UIBezierPath) -> Void) {
        laces[index].edge.draw(build)
        laces[index].edge.isHidden = tied < 0.05
        laces[index].inside.draw(build)
    }

    private func drawKnot(_ at: CGPoint, _ tied: CGFloat) {
        let wide = (24 - drawnTight * 7) * tied, high = (21 - drawnTight * 6) * tied
        for part in [knot, folds, strain] { part.isHidden = tied < 0.05; part.center = at }
        // Its edge is half inside
        knot.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -wide - 2, y: -high - 2, width: wide * 2 + 4, height: high * 2 + 4), cornerRadius: min(14, high * 0.75))) }
        // Closer together when it is tight
        folds.draw { path in
            for fold in [-0.36, 0.36] as [CGFloat] {
                path.move(to: CGPoint(x: fold * wide - 2, y: -high * 0.55))
                path.addLine(to: CGPoint(x: fold * wide + 2, y: high * 0.55))
            }
        }
        strain.alpha = squeeze
        strain.draw { path in
            for side in [-1, 1] as [CGFloat] {
                for line in [-1, 0, 1] as [CGFloat] {
                    let start = wide + 14 + (1 - self.squeeze) * 12
                    path.move(to: CGPoint(x: line * 14, y: side * start))
                    path.addLine(to: CGPoint(x: line * 20, y: side * (start + 10)))
                }
            }
        }
    }
}

/// A cat sleeps on the bar. One does not move a cat, one makes it want to come: wiggle a finger further away.
final class Level97: Level {
    private lazy var cat = Cat(paint)
    private let light = Shape()
    private var at = CGPoint.zero, finger: CGPoint?
    private var awake = 0.0, wiggled: CGFloat = 0, to: CGFloat = 1, leap: CGFloat = 0
    /// Whether the finger began on it, seconds it still purrs, how loud, and when it was last felt in the hand.
    private var isStroked = false, purring = 0.0, loudness = 0.0, felt = 0.0
    /// Seconds it purred, which is all that counts, and since it rolled over, if it does.
    private(set) var stroked = 0.0, rolled: Double?
    private let throb = UIImpactFeedbackGenerator(style: .soft)
    /// Seconds of purring it takes, and those it purrs without a finger.
    private static let enough = 3.0, lingers = 0.35
    private var line: CGFloat { H - 84 }
    /// From its middle to its paws.
    private let shift: CGFloat = 34

    override func build() {
        bar.center.y = line
        at = CGPoint(x: W / 2, y: line - 5 - shift)
        addSubview(cat)
        light.shape.fillColor = paint.fill.cgColor
        light.shape.strokeColor = paint.fill.withAlphaComponent(0.25).cgColor
        light.shape.lineWidth = 16
        light.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -8, y: -8, width: 16, height: 16))) }
        light.isUserInteractionEnabled = false
        light.isHidden = true
        addSubview(light)
        lay()
    }

    override func down(_ p: CGPoint) {
        finger = p
        wiggled = 0
        // Pushed, it does not move: it purrs
        isStroked = isNearCat(p)
    }

    private func isOnCat(_ p: CGPoint, around: CGFloat = 0) -> Bool {
        abs(p.x - at.x) < 116 + around && p.y > at.y - 68 - around && p.y < at.y + shift + 14 + around
    }

    /// A stroke may go a little beyond its body.
    private func isNearCat(_ p: CGPoint) -> Bool { isOnCat(p, around: 30) }

    override func move(_ p: CGPoint) {
        guard let before = finger else { return }
        finger = p
        if isStroked && isNearCat(p) { wiggled = 0; return }
        wiggled += p.distance(to: before)
        if wiggled > 90 && !isOnCat(p) { awake = 1.4; isStroked = false }
    }

    override func up(_ p: CGPoint) { finger = nil; wiggled = 0; isStroked = false }

    override func closed() { super.closed(); Sounds.shared.loop(.purr, share: 0) }

    /// A finger on it is enough, even still; it goes on for an instant without. As long as it purrs, it counts.
    private func purr(_ dt: Double) {
        if awake > 0 || cat.up > 0 { purring = 0 }
        else if isStroked, let finger, isNearCat(finger) { purring = Level97.lingers }
        else { purring = max(0, purring - dt) }
        if let since = rolled { rolled = since + dt < Cat.onItsBack && awake <= 0 ? since + dt : nil }
        if purring > 0 && rolled == nil {
            stroked += dt
            if stroked >= Level97.enough { rollOver() }
        }
        let share = min(1, stroked / Level97.enough), strength = rolled == nil ? share : 1
        cat.pleased += (CGFloat(purring > 0 ? share : 0) - cat.pleased) * CGFloat(1 - exp(-dt * (purring > 0 ? 8 : 2)))
        if purring > 0 { loudness += (0.45 + 0.55 * strength - loudness) * (1 - exp(-dt * 7)) } else { loudness = max(0, loudness - dt / 0.4) }
        Sounds.shared.loop(.purr, share: Float(loudness))
        // In the hand too, it beats faster and stronger
        if purring > 0 && time - felt > 0.13 - 0.06 * strength { felt = time; throb.impactOccurred(intensity: CGFloat(0.4 + 0.6 * strength)) }
    }

    /// It could be stroked again, and would do it again.
    private func rollOver() {
        rolled = 0
        stroked = 0
        tap(.heavy)
        game.achievements.earn(.purr)
        // There and then: the next screen may be far
        game.achievements.send()
    }

    override func tick(_ dt: Double) {
        awake -= dt
        purr(dt)
        light.isHidden = finger == nil || isStroked
        cat.up = (cat.up + CGFloat(awake > 0 ? dt : -dt) / 0.45).clamped(0, 1)
        var speed: CGFloat = 0
        if let finger {
            light.center = finger
            let way = CGPoint(x: finger.x - at.x, y: finger.y - at.y), far = hypot(way.x, way.y)
            // It gets up first, and stops with its nose on the light, not its belly
            if awake > 0 && cat.up == 1 && hypot(way.x / 2.2, way.y) > 44 {
                speed = min(340, 110 + far * 1.6)
                let step = speed * CGFloat(dt)
                at = CGPoint(x: (at.x + way.x / far * step).clamped(100, W - 100), y: (at.y + way.y / far * step).clamped(112, H - 48))
                if abs(way.x) > 24 { to = way.x > 0 ? 1 : -1 }
                // Up and down it leaps rather than walks
                leap += CGFloat(dt) * 2.2 * abs(way.y) / far
            }
        }
        let bound = leap.truncatingRemainder(dividingBy: 1)
        if speed == 0 { leap = bound > 0.06 && bound < 0.94 ? leap + CGFloat(dt) * 3 : 0 }
        let soon = CGFloat(1 - exp(-dt * 12))
        cat.face += (to - cat.face) * soon
        cat.hurry += (speed / 340 - cat.hurry) * soon
        cat.walked += speed * CGFloat(dt)
        // Heavy as it is, the bar only fills once it is off
        filled += dt * (isOnBar ? -60 : 75)
        lay()
    }

    private var isOnBar: Bool { abs(at.y + shift - line) < 48 }

    private func lay() {
        cat.time = CGFloat(time)
        cat.isAwake = awake > 0
        cat.isPurring = purring > 0
        cat.rolled = rolled.map { CGFloat($0) }
        cat.leap = sin(leap.truncatingRemainder(dividingBy: 1) * .pi) * 34
        cat.hasShadow = !isOnBar
        cat.target = finger.map { CGPoint(x: $0.x - at.x, y: $0.y - at.y - shift) }
        cat.stand(at: CGPoint(x: at.x, y: at.y + shift))
    }
}
