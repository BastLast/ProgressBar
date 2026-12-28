import simd
import UIKit

private func length(_ vector: SIMD3<Double>) -> Double { (vector * vector).sum().squareRoot() }

/// The phone is a die: show each of its six faces to the sky, and its pips stamp themselves.
final class Level66: Level {
    private struct Side {
        let up, across: SIMD3<Double>
        let pips: Int
        let cell = UIView(), marks = Shape(), body = Shape(), light = Shape(), dots = Shape()
        var stamped: Double?, lit = 0.0
        var along: SIMD3<Double> { cross(up, across) }
    }

    /// The screen, its right, its top, its back, its left, its bottom: opposite faces add up to seven, as on any die.
    private var sides = [
        Side(up: [0, 0, 1], across: [1, 0, 0], pips: 1), Side(up: [1, 0, 0], across: [0, 0, -1], pips: 5),
        Side(up: [0, 1, 0], across: [1, 0, 0], pips: 3), Side(up: [0, 0, -1], across: [-1, 0, 0], pips: 6),
        Side(up: [-1, 0, 0], across: [0, 0, 1], pips: 2), Side(up: [0, -1, 0], across: [1, 0, 0], pips: 4)
    ]
    private let die = UIView()
    private var size: CGFloat = 1, top: Int?, hold = 0.0, fold = 0.0, isWhole = false
    private var pose = simd_quatd(angle: 0, axis: [0, 1, 0])
    /// Seen from a little above, so that what faces the sky is on top.
    private let camera = simd_quatd(angle: 0.7, axis: [1, 0, 0]) * simd_quatd(angle: -0.5, axis: [0, 1, 0])
    private var net: CGPoint { CGPoint(x: W / 2 + 72 * size, y: below) }
    override var usesMotion: Bool { true }

    override func build() {
        size = min(1.35, (H - barY) / 229)
        die.isUserInteractionEnabled = false
        for (index, side) in sides.enumerated() {
            side.cell.sized(54 * size, 54 * size)
            side.cell.backgroundColor = paint.track
            side.cell.layer.cornerRadius = 10 * size
            side.cell.isUserInteractionEnabled = false
            side.marks.shape.fillColor = paint.line.cgColor
            side.marks.draw { path in
                for pip in Level66.places(side.pips) {
                    path.append(UIBezierPath(ovalIn: CGRect(x: CGFloat(pip.x) * 27 * size - 5 * size, y: CGFloat(pip.y) * 27 * size - 5 * size, width: 10 * size, height: 10 * size)))
                }
            }
            side.cell.addSubview(side.marks)
            side.marks.at(27 * size, 27 * size)
            add(side.cell, net.x, net.y)
            side.body.shape.fillColor = paint.track.cgColor
            side.body.shape.strokeColor = paint.ink.cgColor
            side.body.shape.lineWidth = 4
            side.light.shape.fillColor = paint.fill.cgColor
            for part in [side.body, side.light, side.dots] { die.addSubview(part) }
            lay(index)
        }
        add(die, W / 2 - 141 * size, below)
        draw()
    }

    private static func places(_ pips: Int) -> [SIMD2<Double>] {
        let corners: [SIMD2<Double>] = [[-0.52, -0.52], [0.52, 0.52], [-0.52, 0.52], [0.52, -0.52], [-0.52, 0], [0.52, 0]]
        return Array(corners.prefix(pips / 2 * 2)) + (pips % 2 == 1 ? [[0, 0]] : [])
    }

    /// Touched, a face spins on the spot: this is not how a die is turned.
    override func down(_ p: CGPoint) {
        if p.distance(to: die.center) < 80 * size { die.hop(12) }
        guard let side = sides.first(where: { $0.cell.center.distance(to: p) < 32 * size }) else { return }
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.toValue = 2 * Double.pi
        spin.duration = 0.4
        side.cell.layer.add(spin, forKey: "spin")
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let long = length(motion.held)
        guard long > 0.5 else { return }
        let sky = motion.held / long, seen = pose.act(sky)
        let turn = seen.y < -0.999 ? simd_quatd(angle: .pi, axis: [1, 0, 0]) : simd_quatd(from: seen, to: [0, 1, 0])
        pose = (simd_slerp(simd_quatd(angle: 0, axis: [0, 1, 0]), turn, min(1, dt * 12)) * pose).normalized
        guard !isWhole else { return }
        let now = sides.indices.first { dot(sides[$0].up, sky) > cos(($0 == top ? 36 : 30) * .pi / 180) }
        if now != top { top = now; hold = 0 }
        guard let top, sides[top].stamped == nil else { return }
        hold += dt
        if hold >= 0.4 { stamp(top) }
    }

    private func stamp(_ index: Int) {
        sides[index].stamped = time
        let side = sides[index], count = sides.filter { $0.stamped != nil }.count
        side.cell.backgroundColor = paint.fill
        side.marks.shape.fillColor = paint.onFill.cgColor
        side.cell.beat(1.35, 0.3)
        tap(.medium)
        guard count == 6 else { filled = Double(count) * 100 / 6; return }
        // The unfolded die folds itself into the other one
        isWhole = true
        filled = 95
        after(0.5) { [unowned self] in self.die.hop(34, 0.4); self.die.beat(1.3, 0.35); self.tap(.heavy) }
        after(0.85) { [unowned self] in self.filled = 100 }
    }

    override func tick(_ dt: Double) {
        if isWhole { fold = min(1, fold + dt / 0.5) }
        for index in sides.indices {
            let goal = index != top ? 0 : sides[index].stamped != nil ? 1 : hold / 0.4 * 0.8
            sides[index].lit += (goal - sides[index].lit) * min(1, dt * 18)
            lay(index)
        }
        draw()
    }

    /// Each cell turns around the edge it shares with the one in the middle; the back, around that of the right.
    private func lay(_ index: Int) {
        let step = 58 * size, turn = CGFloat(fold) * .pi / 2, flat = cos(turn)
        let way = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: -1), CGPoint(x: 1, y: 0), CGPoint(x: -1, y: 0), CGPoint(x: 0, y: 1)][index]
        let isBack = index == 3, far = isBack ? step / 2 + flat * step + cos(turn * 2) * step / 2 : step / 2 + flat * step / 2
        let thin = index == 0 ? 1 : max(0.02, abs(isBack ? cos(turn * 2) : flat)), cell = sides[index].cell
        let to = CGFloat(fold * fold), middle = CGPoint(x: net.x + (W / 2 - 141 * size - net.x) * to, y: net.y)
        cell.center = CGPoint(x: middle.x + way.x * far, y: middle.y + way.y * far)
        var grown: CGFloat = 1
        if index == top && !isWhole { grown = sides[index].stamped != nil ? 1.08 : 1.06 + CGFloat(sin(time * 9)) * 0.06 }
        cell.transform = .init(scaleX: grown * (way.x == 0 ? 1 : thin), y: grown * (way.y == 0 ? 1 : thin))
        cell.layer.zPosition = index == top ? 1 : 0
        if fold == 1 { cell.isHidden = true }
    }

    private func draw() {
        for side in sides {
            let isSeen = camera.act(pose.act(side.up)).z > 0.01
            for part in [side.body, side.light, side.dots] { part.isHidden = !isSeen }
            guard isSeen else { continue }
            func point(_ u: Double, _ v: Double) -> CGPoint {
                let p = camera.act(pose.act(side.up + side.across * u + side.along * v)) * 44 * Double(size)
                return CGPoint(x: p.x, y: -p.y)
            }
            func square(_ path: UIBezierPath, _ half: Double) {
                path.move(to: point(-half, -half))
                for (u, v) in [(half, -half), (half, half), (-half, half)] { path.addLine(to: point(u, v)) }
                path.close()
            }
            side.body.draw { square($0, 1) }
            side.light.draw { if side.lit > 0.02 { square($0, 0.88 * side.lit) } }
            side.dots.shape.fillColor = (side.lit > 0.5 ? paint.onFill : paint.ink).cgColor
            side.dots.draw { path in
                guard let stamped = side.stamped else { return }
                // They land larger than they stay
                let age = min(1, (time - stamped) / 0.35), radius = 0.17 * (age < 0.5 ? age * 3.2 : 1.6 - (age - 0.5) * 1.2)
                for pip in Level66.places(side.pips) {
                    for step in 0..<14 {
                        let angle = Double(step) / 14 * 2 * .pi, p = point(pip.x + cos(angle) * radius, pip.y + sin(angle) * radius)
                        if step == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    }
                    path.close()
                }
            }
        }
    }
}

/// The screen is a window on a room, and the button hangs from its ceiling: raise the phone to see it.
final class Level74: Level {
    /// What slides with the phone, and where each thing is at the start.
    private var room: [(view: UIView, home: CGFloat, rise: CGFloat)] = []
    private let arrow = Shape()
    private var button: Key!
    private var start: Double?, angle = 0.0
    /// 1 when the button is higher, -1 for who already looks at the ceiling: it is on the floor then.
    private var way = 1.0
    private var from: CGFloat?, pull: CGFloat = 0, isPressed = false
    private var turned: Double { start.map { ((angle - $0) * way).clamped(-8, 53) } ?? 0 }
    override var usesMotion: Bool { true }

    override func build() {
        let rise: CGFloat = 600
        room = [(number, number.center.y, 0), (bar, barY, 0)]
        func put(_ view: UIView, _ x: CGFloat, _ high: CGFloat) { room.append((add(view, x, below - high), below, high)) }

        let frame = Shape(stroke: paint.ink, width: 4), hill = Shape(fill: paint.mid)
        frame.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -60, y: -42, width: 120, height: 84), cornerRadius: 6)) }
        hill.draw { path in
            path.move(to: CGPoint(x: -50, y: 32))
            for (x, y) in [(-18, -12), (2, 10), (20, -4), (50, 32)] as [(CGFloat, CGFloat)] { path.addLine(to: CGPoint(x: x, y: y)) }
            path.close()
            path.append(UIBezierPath(ovalIn: CGRect(x: 22, y: -32, width: 16, height: 16)))
        }
        put(hill, W * 0.28, 270)
        put(frame, W * 0.28, 270)
        frame.transform = .init(rotationAngle: -0.05)
        hill.transform = frame.transform
        let clock = Shape(stroke: paint.ink, width: 4)
        clock.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -36, y: -36, width: 72, height: 72)))
            path.move(to: CGPoint(x: 0, y: -22))
            path.addLine(to: .zero)
            path.addLine(to: CGPoint(x: 14, y: 8))
        }
        put(clock, W * 0.5, 400)

        let ceiling = UIView().sized(W * 3, 10), cord = UIView().sized(5, 90)
        for part in [ceiling, cord] {
            part.backgroundColor = part === cord ? paint.mid : paint.ink
            part.isUserInteractionEnabled = false
        }
        put(cord, W / 2, rise + 45)
        put(ceiling, W / 2, rise + 90)
        button = key("+", "key") { [unowned self] in self.press() }
        put(button, W / 2, rise)

        arrow.shape.strokeColor = paint.fill.cgColor
        arrow.shape.fillColor = nil
        arrow.shape.lineWidth = 8
        arrow.draw { path in
            for y in [-14, 12] as [CGFloat] {
                path.move(to: CGPoint(x: -22, y: y + 10))
                path.addLine(to: CGPoint(x: 0, y: y - 10))
                path.addLine(to: CGPoint(x: 22, y: y + 10))
            }
        }
        add(arrow, W / 2, below)
        idle(arrow) { [unowned self] t in
            .init(scaleX: 1, y: CGFloat(self.way)).translatedBy(x: 0, y: -CGFloat(abs(sin(t * 2.6))) * 16)
        }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let long = length(motion.held)
        guard long > 0.5 else { return }
        // How high the back of the phone looks: -90 lying on a table, 0 upright, 90 held above the head
        let now = -asin((motion.held.z / long).clamped(-1, 1)) * 180 / .pi
        if start == nil {
            start = now
            angle = now
            way = now > 25 ? -1 : 1
        }
        angle += (now - angle) * min(1, dt * 10)
    }

    /// Pulled with a finger, the room resists, then comes back.
    override func down(_ p: CGPoint) { from = p.y }
    override func move(_ p: CGPoint) { if let from { pull = (p.y - from) * 0.22 } }
    override func up(_ p: CGPoint) {
        from = nil
        if abs(pull) > 6 { arrow.hop(18 * CGFloat(way)) }
    }

    override func tick(_ dt: Double) {
        guard !isPressed else { return }
        if from == nil { pull *= CGFloat(exp(-dt * 9)) }
        let shift = CGFloat(turned * 12 * way) + pull
        for one in room { one.view.center.y = one.home - one.rise * CGFloat(way) + shift }
        arrow.alpha = CGFloat(((40 - turned) / 8).clamped(0, 1)) * CGFloat(min(1, time * 3))
    }

    private func press() {
        // Not where the window goes further than the canvas, and nothing is drawn
        guard !isPressed, bounds.contains(button.center) else { return }
        isPressed = true
        tap(.medium)
        // The bar, left behind, comes back to be filled, and the ceiling makes room for it
        UIView.animate(withDuration: 0.36, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0) {
            for one in self.room { one.view.center.y = one.home + (636 - one.rise) * CGFloat(self.way) }
            self.bar.center.y = self.barY
        }
        after(0.42) { [unowned self] in self.filled = 100 }
    }
}

/// Two buttons are there, but cannot be seen: the closer the finger, the faster it beats.
final class Level77: Level {
    /// Where the button hides, which the tests have to know.
    private(set) var spot = CGPoint.zero
    private var finger: CGPoint?, since = 0.0, hold = 0.0, isFound = false
    private var button = UIView()

    override func build() {
        hide()
        for at in [0.7, 0.95] { after(at) { [unowned self] in self.beat(2.6) } }
    }

    private func hide() {
        let before = spot
        repeat {
            spot = CGPoint(x: .random(in: 80...W - 80), y: .random(in: barY + 54...H - 60))
        } while before != .zero && abs(spot.x - before.x) < 220
        hold = 0
        isFound = false
        button = UIView().sized(76, 76)
        button.backgroundColor = paint.fill
        button.layer.cornerRadius = 22
        button.isUserInteractionEnabled = false
        let plus = Text("+", Fonts.heavy(26), paint.onFill).fit()
        button.addSubview(plus)
        plus.at(38, 38)
        button.alpha = 0
        add(button, spot.x, spot.y)
    }

    override func down(_ p: CGPoint) { finger = p; since = 9 }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        guard !isFound else { return }
        let far = finger.map { Double($0.distance(to: spot)) } ?? 1000
        if far < 48 { hold += dt } else { hold = max(0, hold - dt * 3) }
        button.alpha = hold > 0 ? CGFloat(0.15 + hold * 0.6) : 0
        button.transform = .init(scaleX: 0.5 + CGFloat(hold) * 0.5, y: 0.5 + CGFloat(hold) * 0.5)
        if hold > 0.8 { find(); return }
        since += dt
        guard let finger, since > (far / 420).clamped(0.07, 0.8) else { return }
        since = 0
        tap()
        beat(2.6)
        wave(finger, far)
    }

    private func beat(_ height: CGFloat) {
        let beat = CAKeyframeAnimation(keyPath: "transform.scale.y")
        beat.values = [1, height, 1]
        beat.duration = 0.16
        bar.layer.add(beat, forKey: "beat")
    }

    private func wave(_ p: CGPoint, _ far: Double) {
        let ring = Shape(stroke: paint.ink, width: 5), wide = CGFloat((3.4 - far / 150).clamped(1.1, 3.4))
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -35, y: -35, width: 70, height: 70))) }
        add(ring, p.x, p.y)
        ring.transform = .init(scaleX: 0.4, y: 0.4)
        UIView.animate(withDuration: (far * 0.0016).clamped(0.2, 0.65), delay: 0, options: .curveEaseOut, animations: {
            ring.transform = .init(scaleX: wide, y: wide)
            ring.alpha = 0
        }, completion: { _ in ring.removeFromSuperview() })
    }

    private func find() {
        isFound = true
        button.alpha = 1
        button.transform = .identity
        button.beat(1.35, 0.3)
        tap(.heavy)
        after(0.35) { [unowned self] in
            self.filled += 50
            if !self.isWon { self.finger = nil; self.hide() }
        }
    }
}

/// Pieces float at various depths; seen from the right angle, and only from there, they make a bar.
final class Level80: Level {
    private let depths: [Double] = [-1.1, 0.7, -0.4, 1.2, -0.8, 0.5]
    private var pieces: [UIView] = []
    /// All in degrees: where to look from, how the phone is tilted since the start, what a finger adds.
    private(set) var goal = SIMD2<Double>()
    private var tilt = SIMD2<Double>(), pushed = SIMD2<Double>()
    private var rest: SIMD3<Double>?, from: (point: CGPoint, pushed: SIMD2<Double>)?
    private var hold = 0.0, magnet = 0.0, isNear = false
    /// How far a degree moves things, across and down.
    static let reach = SIMD2(11.0, 8.0)
    private var wide: CGFloat { barWidth * 0.12 }
    override var usesMotion: Bool { true }
    override var overflow: CGRect { CGRect(x: W / 2 - wide * 3, y: below - 11, width: wide * 6, height: 22) }

    override func build() {
        let y = Double.random(in: 8...10)
        goal = [(225 - y * y).squareRoot() * (Bool.random() ? 1 : -1), y * (Bool.random() ? 1 : -1)]
        for (index, depth) in depths.enumerated() {
            // One point more than its share: no hairline once they are together
            let piece = UIView().sized(wide + 1, 22)
            piece.backgroundColor = paint.fill
            piece.layer.borderColor = paint.ground.cgColor
            piece.layer.cornerRadius = index == 0 || index == 5 ? 11 : 0
            piece.layer.maskedCorners = index == 0 ? [.layerMinXMinYCorner, .layerMinXMaxYCorner] : [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
            piece.layer.zPosition = CGFloat(depth)
            piece.isUserInteractionEnabled = false
            pieces.append(add(piece, W / 2, below))
        }
        lay()
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let long = length(motion.held)
        guard long > 0.5 else { return }
        let up = motion.held / long
        var rest = self.rest ?? up
        func angle() -> Double { acos(dot(rest, up).clamped(-1, 1)) * 180 / .pi }
        // Taken off a table or turned over, it starts again from there
        while angle() > 32 { rest = normalize(rest + (up - rest) * 0.05 + [0.0001, 0.0002, 0.0001]) }
        self.rest = rest
        let axis: SIMD3<Double> = abs(rest.x) > 0.9 ? [0, 1, 0] : [1, 0, 0]
        let across = normalize(axis - rest * dot(axis, rest)), along = cross(rest, across)
        let way = SIMD2(dot(up, across), dot(up, along)), far = (way * way).sum().squareRoot()
        let now = far < 0.0001 ? .zero : way / far * angle()
        tilt += (now - tilt) * min(1, dt * 8)
    }

    override func down(_ p: CGPoint) { from = (p, pushed) }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        let by = SIMD2(Double(p.x - from.point.x), Double(p.y - from.point.y)) / Level80.reach
        pushed = (from.pushed + by).clamped(lowerBound: [-35, -35], upperBound: [35, 35])
    }

    override func up(_ p: CGPoint) { from = nil }

    override func tick(_ dt: Double) {
        let away = tilt + pushed - goal, far = (away * away).sum().squareRoot()
        isNear = far < (time > 20 ? 6 : 4) + (isNear ? 1 : 0)
        hold = isNear ? hold + dt : max(0, hold - dt * 3)
        // Close enough, they pull each other into place, whatever the hand trembles
        magnet += ((isNear ? 1 : 0) - magnet) * min(1, dt * 9)
        lay()
        filled = isNear ? 75 + hold / 0.8 * 25 : max(0, 1 - far / 15) * 75
    }

    private func lay() {
        let away = (tilt + pushed - goal) * (1 - magnet), far = min(1, (away * away).sum().squareRoot() / 25)
        let shift = away * Level80.reach * 0.7
        for (index, piece) in pieces.enumerated() {
            let depth = depths[index], size = CGFloat(1 + far * depth * 0.35)
            let y = below + CGFloat(shift.y * depth)
            piece.center = CGPoint(x: W / 2 + (CGFloat(index) - 2.5) * wide + CGFloat(shift.x * depth), y: y.clamped(barY + 30, H - 20))
            piece.transform = .init(scaleX: size, y: size)
            piece.layer.borderWidth = CGFloat(min(2, far * 20))
        }
    }
}

/// There is nothing to do here but ask for help, and the help is the solution.
final class Level84: Level {
    private var asked = 0
    override var isClueHelp: Bool { false }

    override func build() {
        offerHelp()
        guard let helpSign else { return }
        idle(helpSign) { t in
            let size = 1 + CGFloat(max(0, sin(t * 2 * .pi / 1.1))) * 0.16
            return .init(scaleX: size, y: size)
        }
    }

    override func help() {
        guard asked < 5 else { return }
        asked += 1
        // Both clues are read here, then they stay on screen
        if asked <= 2 { super.help() }
        tap(.medium)
        if let sign = helpSign {
            let size: CGFloat = [44, 64, 88, 114, 140][asked - 1]
            sign.isHidden = false
            sign.sign.font = Fonts.heavy(size)
            sign.sign.fit()
            sign.sized(max(76, size * 1.2), max(76, size * 1.2))
            sign.setNeedsLayout()
            // Where the clues never go
            if asked == 1 {
                UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0, options: .allowUserInteraction) {
                    sign.center = CGPoint(x: self.W / 2, y: self.below)
                }
            }
            sign.hop(16, 0.4)
        }
        filled = Double(asked) * 20
    }

    /// Everywhere else, it calls: here!
    override func down(_ p: CGPoint) { helpSign?.hop(20, 0.5) }
}

/// What the bar needs is stuck at the bottom of the bottle: turn it upside down, then tap it.
final class Level86: Level {
    private let holder = UIView(), glass = Shape(), sauce = Shape()
    private var high: CGFloat = 0
    /// How long it has been upside down, and since it no longer is: a tap may blur that for an instant.
    private var over = 0.0, lost = 0.0
    private var taps = 0, last = -1.0, hasDripped = false
    private var left = 1.0, creep = 0.0, stir = 0.0
    private var mouth: CGFloat { barY + 28 }
    override var usesMotion: Bool { true }

    override func build() {
        high = min(240, H - 34 - mouth)
        holder.isUserInteractionEnabled = false
        add(holder, W / 2, mouth + high / 2)
        glass.shape.strokeColor = paint.ink.cgColor
        glass.shape.fillColor = nil
        glass.shape.lineWidth = 5
        let h = high
        glass.draw { path in
            path.move(to: CGPoint(x: -14, y: 0))
            path.addLine(to: CGPoint(x: -14, y: h * 0.14))
            path.addCurve(to: CGPoint(x: -46, y: h * 0.46), controlPoint1: CGPoint(x: -14, y: h * 0.28), controlPoint2: CGPoint(x: -46, y: h * 0.28))
            path.addLine(to: CGPoint(x: -46, y: h - 16))
            path.addQuadCurve(to: CGPoint(x: -30, y: h), controlPoint: CGPoint(x: -46, y: h))
            path.addLine(to: CGPoint(x: 30, y: h))
            path.addQuadCurve(to: CGPoint(x: 46, y: h - 16), controlPoint: CGPoint(x: 46, y: h))
            path.addLine(to: CGPoint(x: 46, y: h * 0.46))
            path.addCurve(to: CGPoint(x: 14, y: h * 0.14), controlPoint1: CGPoint(x: 46, y: h * 0.28), controlPoint2: CGPoint(x: 14, y: h * 0.28))
            path.addLine(to: CGPoint(x: 14, y: 0))
            // The cap, open
            path.move(to: CGPoint(x: 20, y: 5))
            path.addLine(to: CGPoint(x: 46, y: 15))
            path.move(to: CGPoint(x: -20, y: 0))
            path.addLine(to: CGPoint(x: 20, y: 0))
        }
        // The mouth is open: its line is cut by the ground
        let hole = UIView().sized(20, 8)
        hole.backgroundColor = paint.ground
        sauce.shape.fillColor = paint.fill.cgColor
        for part in [sauce, glass, hole] as [UIView] { holder.addSubview(part); part.center = CGPoint(x: 0, y: -high / 2) }
        draw()
        idle(holder) { [unowned self] t in .init(rotationAngle: self.over > 0 ? 0 : CGFloat(sin(t * 1.8)) * 0.07) }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        if motion.held.y < -0.42 {
            over += dt
            lost = 0
        } else {
            lost += dt
            if lost > 0.35 { over = 0 }
        }
        if over > 0.5 && !hasDripped {
            // Turning it over gives one drop, no more
            hasDripped = true
            drip(9)
            after(0.2) { [unowned self] in self.filled = max(self.filled, 4) }
        }
        if length(motion.force - motion.up) > 0.2 { knock() }
    }

    /// On the glass or on the back, a tap is a tap.
    override func touched(_ p: CGPoint) { knock() }

    private func knock() {
        guard time - last > 0.2, taps < 5 else { return }
        last = time
        stir = 1
        guard over > 0.5 else {
            // The right way up, it jumps and falls back
            if over == 0 { holder.shakeSideways(7) }
            return
        }
        taps += 1
        tap(.medium)
        holder.shakeSideways(5)
        drip(14 + CGFloat(taps) * 3)
        let count = Double(taps)
        after(0.18) { [unowned self] in self.filled = max(self.filled, count * 20) }
    }

    private func drip(_ size: CGFloat) {
        let drop = UIView().sized(size, size * 1.3)
        drop.backgroundColor = paint.fill
        drop.layer.cornerRadius = size / 2
        drop.isUserInteractionEnabled = false
        add(drop, W / 2, mouth + 4)
        UIView.animate(withDuration: 0.18, delay: 0, options: .curveEaseIn, animations: { drop.center.y = self.barY }, completion: { _ in drop.removeFromSuperview() })
    }

    override func tick(_ dt: Double) {
        left += (1 - Double(taps) / 5 - left) * min(1, dt * 12)
        creep += ((over > 0 ? 1 : 0) - creep) * min(1, dt * 2.5)
        stir *= exp(-dt * 5)
        draw()
    }

    private func draw() {
        let low = high - 7, level = low - high * 0.36 * CGFloat(left) - 4
        // It stretches towards the mouth once upside down, and jumps when it is knocked
        let tongue = high * CGFloat(left) * (0.24 * CGFloat(creep) + 0.1 * CGFloat(stir)), wave = CGFloat(sin(time * 24) * stir) * 9
        sauce.draw { path in
            guard self.left > 0.03 else { return }
            path.move(to: CGPoint(x: -39, y: low - 8))
            path.addLine(to: CGPoint(x: -39, y: level + wave))
            path.addCurve(to: CGPoint(x: 0, y: level - tongue), controlPoint1: CGPoint(x: -14, y: level + wave), controlPoint2: CGPoint(x: -14, y: level - tongue))
            path.addCurve(to: CGPoint(x: 39, y: level - wave), controlPoint1: CGPoint(x: 14, y: level - tongue), controlPoint2: CGPoint(x: 14, y: level - wave))
            path.addLine(to: CGPoint(x: 39, y: low - 8))
            path.addQuadCurve(to: CGPoint(x: 28, y: low), controlPoint: CGPoint(x: 39, y: low))
            path.addLine(to: CGPoint(x: -28, y: low))
            path.addQuadCurve(to: CGPoint(x: -39, y: low - 8), controlPoint: CGPoint(x: -39, y: low))
        }
    }
}

/// The bar is full, but thin. A full bar usually floods the screen: this time, the player does it.
final class Level87: Level {
    /// How much of the screen it covers, from 0 to 1, and how swollen it is by the last touch.
    private var open = 0.0, swollen = 0.0
    private var from: (point: CGPoint, open: Double)?, isStuck = false

    override func build() {
        bar.set(100, animated: false)
        bar.layer.zPosition = 4
        tick(0)
    }

    override func touched(_ p: CGPoint) { swollen = 1 }

    override func down(_ p: CGPoint) {
        isStuck = false
        if abs(p.y - barY) < bar.bounds.height / 2 + 50 { from = (p, open) }
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        let x = p.x - from.point.x, y = p.y - from.point.y
        // Its length is right already: pushed or pulled that way, it does not give
        if !isStuck && abs(x) > 60 && abs(y) < 24 { isStuck = true; shake() }
        // Won once the finger is 48 from the edge it goes to
        let end = y > 0 ? whole.maxY - 48 : whole.minY + 48, room = max(40, abs(end - from.point.y))
        open = (from.open + Double(abs(y) / room) * (1 - from.open)).clamped(0, 1)
        swollen = 1
        lay()
        if open >= 1 { filled = 100 }
    }

    override func up(_ p: CGPoint) {
        guard from != nil else { return }
        from = nil
        if open > 0.72 { filled = 100 }
    }

    override func tick(_ dt: Double) {
        if from == nil {
            open *= exp(-dt * 1.6)
            if open < 0.004 { open = 0 }
            swollen *= exp(-dt * 0.9)
        }
        lay()
    }

    private func lay() {
        // Out of the canvas too, where the window is larger
        if open > 0 { clipsToBounds = false }
        let high = 16 + CGFloat(max(max(0, sin(time * 2.2)) * 14, swollen * 48)), share = CGFloat(open)
        let thin = CGRect(x: barLeft, y: barY - high / 2, width: barWidth, height: high)
        func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * share }
        let left = between(thin.minX, whole.minX), top = between(thin.minY, whole.minY)
        bar.frame = CGRect(x: left, y: top, width: between(thin.maxX, whole.maxX) - left, height: between(thin.maxY, whole.maxY) - top)
    }
}

/// A safe opened by touch: turn the phone as a wheel, and change direction at each click.
final class Level89: Level {
    private let dial = UIView(), knob = UIView(), mark = Shape(), pins = Shape()
    private var arrow = UIImageView()
    private var notches: [Double] = [], found: [Double] = []
    /// How far the phone was turned clockwise, in degrees, and from where it was turning the wrong way.
    private var angle = 0.0, base = 0.0, before: Double?, ticks = 0
    private var from: Double?, push = 0.0, thick: CGFloat = 0, opening = 0.0
    private var radius: CGFloat = 0
    private var way: Double { found.count % 2 == 0 ? 1 : -1 }
    override var usesMotion: Bool { true }

    override func build() {
        notches = [.random(in: 32...52), -.random(in: 18...48), .random(in: 25...55)]
        radius = min(124, (H - barY) / 2 - 24)
        dial.isUserInteractionEnabled = false
        add(dial, W / 2, below + 2)
        let rim = Shape(stroke: paint.ink, width: 5), marks = Shape(stroke: paint.mid, width: 3)
        rim.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -self.radius, y: -self.radius, width: self.radius * 2, height: self.radius * 2))) }
        marks.draw { path in
            for step in 0..<36 {
                path.move(to: self.point(Double(step) * 10, self.radius - 7))
                path.addLine(to: self.point(Double(step) * 10, self.radius - (step % 3 == 0 ? 17 : 12)))
            }
        }
        let size = radius * 2 - 44
        knob.sized(size, size)
        knob.backgroundColor = paint.track
        knob.layer.cornerRadius = size / 2
        mark.shape.strokeColor = paint.fill.cgColor
        pins.shape.fillColor = paint.fill.cgColor
        for part in [rim, marks, knob, pins] as [UIView] { dial.addSubview(part) }
        knob.center = .zero
        knob.addSubview(mark)
        mark.at(size / 2, size / 2)
        point()
        lay()
    }

    /// A point of the dial, by its angle clockwise from the top.
    private func point(_ degrees: Double, _ far: CGFloat) -> CGPoint {
        let turn = CGFloat(degrees * .pi / 180)
        return CGPoint(x: sin(turn) * far, y: -cos(turn) * far)
    }

    /// Which way to turn now.
    private func point() {
        arrow.removeFromSuperview()
        let way = self.way
        arrow = symbol(way > 0 ? "arrow.clockwise" : "arrow.counterclockwise", radius * 0.52, paint.ink)
        dial.addSubview(arrow)
        arrow.center = .zero
        arrow.beat(1.4, 0.3)
        idle(arrow) { t in .init(rotationAngle: CGFloat(max(0, sin(t * 2.4)) * way) * 0.5) }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard found.count < 3 else { return }
        let x = motion.held.x, y = motion.held.y
        // Upright enough, gravity tells how it is turned; lying down, only the gyroscope does
        let now = hypot(x, y) > 0.35 ? atan2(-x, y) * 180 / .pi : nil
        if let now, let before { angle += remainder(now - before, 360) } else if abs(motion.spin) > 0.03 { angle -= motion.spin * dt * 180 / .pi }
        before = now
        let passed = Int((angle / 10).rounded())
        if passed != ticks {
            ticks = passed
            tap()
            Sounds.shared.play(.press, share: 0.5)
            thick = max(thick, 3)
        }
        if (angle - notches[found.count]) * way >= 0 { click() }
        else if (angle - base) * way < -25 { base = angle; shake(dial) }
    }

    private func click() {
        found.append(angle)
        base = angle
        thick = 14
        tap(.heavy)
        pins.draw { path in
            for angle in self.found { path.append(UIBezierPath(arcCenter: self.point(-angle, self.radius), radius: 9, startAngle: 0, endAngle: 2 * .pi, clockwise: true)) }
        }
        pins.beat(1.12, 0.25)
        if found.count < 3 {
            filled = Double(found.count) * 34
            point()
        } else {
            filled = 90
            arrow.isHidden = true
            after(0.6) { [unowned self] in self.filled = 100 }
        }
    }

    /// Turned with a finger, the dial resists and comes back.
    override func down(_ p: CGPoint) { from = p.distance(to: dial.center) < radius + 30 ? turn(p) : nil }
    override func move(_ p: CGPoint) { if let from { push = (remainder(turn(p) - from, 360) * 0.2).clamped(-10, 10) } }
    override func up(_ p: CGPoint) {
        if from != nil { dial.shakeSideways(4) }
        from = nil
    }

    private func turn(_ p: CGPoint) -> Double { Double(atan2(p.x - dial.center.x, dial.center.y - p.y)) * 180 / .pi }

    override func tick(_ dt: Double) {
        if from == nil { push *= exp(-dt * 10) }
        thick *= CGFloat(exp(-dt * 6))
        // The third click lets it spin, and the safe opens
        if found.count == 3 { opening += dt }
        lay()
    }

    private func lay() {
        let size = knob.bounds.width / 2
        mark.shape.lineWidth = 8 + CGFloat(found.count) * 3 + thick
        mark.draw { path in
            path.move(to: CGPoint(x: 0, y: -size + 12))
            path.addLine(to: CGPoint(x: 0, y: -size + 26))
        }
        knob.transform = .init(rotationAngle: CGFloat((push - angle) * .pi / 180 + opening * opening * 26))
        if opening > 0 {
            let grown = 1 + CGFloat(opening) * 0.25
            dial.transform = .init(scaleX: grown, y: grown)
        }
    }
}

/// The end of the bar is behind a wall: it goes at a constant speed, so press when it must be full.
final class Level92: Level {
    private struct Brick { let view: UIView; var speed = CGPoint.zero, spin: CGFloat = 0 }
    private enum State { case running, shown, broken }
    private var state = State.running, bricks: [Brick] = [], beats: [UIView] = [], beaten = 0
    private let wall = UIView(), plate = UIView(), gap = Shape()
    private var tolerance = 8.0
    /// Where the bar has got to; past 100, it is late.
    private(set) var reached = 0.0

    override func build() {
        // Four beats before the wall, as many behind it
        for beat in 1...4 {
            let dot = UIView().sized(10, 10)
            dot.backgroundColor = paint.line
            dot.layer.cornerRadius = 5
            dot.isUserInteractionEnabled = false
            beats.append(add(dot, x(Double(beat) * 12.5 - (beat == 4 ? 1.5 : 0)), barY + 26))
        }
        let wide = barWidth / 2 + 14, high: CGFloat = 88, columns = Int((wide / 58).rounded()), step = wide / CGFloat(columns)
        wall.sized(wide, high)
        wall.isUserInteractionEnabled = false
        plate.frame = CGRect(x: 0, y: 0, width: wide, height: high)
        plate.backgroundColor = paint.ground
        wall.addSubview(plate)
        for row in 0..<4 {
            // Every other row starts with half a brick
            var left: CGFloat = 0, long = row % 2 == 0 ? step : step / 2
            while left < wide - 1 {
                long = min(long, wide - left)
                let brick = UIView(frame: CGRect(x: left + 1.5, y: CGFloat(row) * 22 + 1.5, width: long - 3, height: 19))
                brick.backgroundColor = paint.mid
                brick.layer.cornerRadius = 4
                wall.addSubview(brick)
                bricks.append(Brick(view: brick))
                left += long
                long = step
            }
        }
        add(wall, W / 2 + wide / 2, barY + 10)
        gap.shape.strokeColor = paint.ink.cgColor
        gap.shape.fillColor = nil
        gap.shape.lineWidth = 4
        gap.isHidden = true
        add(gap, 0, 0)
        add(key("+", "key") { [unowned self] in self.press() }, W / 2, below + 22)
    }

    private func x(_ share: Double) -> CGFloat { barLeft + barWidth * CGFloat(share) / 100 }

    override func tick(_ dt: Double) {
        switch state {
        case .running:
            reached += dt * 25
            bar.set(min(100, reached))
            let beat = min(4, Int(reached / 12.5))
            if beat > beaten { beaten = beat; sound(beats[beat - 1]) }
            // It hums as long as something moves behind it, and tells no more
            let hum: CGFloat = reached > 50 ? 1.3 : 0
            wall.transform = .init(translationX: CGFloat(sin(time * 71)) * hum, y: CGFloat(cos(time * 57)) * hum)
            if reached >= 125 { show(); bar.shakeSideways() }
        case .shown: break
        case .broken:
            for index in bricks.indices {
                bricks[index].speed.y += 1500 * CGFloat(dt)
                bricks[index].view.center.x += bricks[index].speed.x * CGFloat(dt)
                bricks[index].view.center.y += bricks[index].speed.y * CGFloat(dt)
                bricks[index].view.transform = bricks[index].view.transform.rotated(by: bricks[index].spin * CGFloat(dt))
            }
        }
    }

    private func sound(_ dot: UIView) {
        dot.backgroundColor = paint.ink
        dot.transform = .init(scaleX: 1.5, y: 1.5)
        dot.hop(9, 0.3)
        tap()
        Sounds.shared.play(.step, share: 0.4)
    }

    private func press() {
        guard state == .running else { return }
        if abs(reached - 100) <= tolerance { fall(); return }
        tolerance = 12
        show()
        shake()
    }

    private func fall() {
        state = .broken
        bar.set(100)
        plate.isHidden = true
        wall.transform = .identity
        wall.clipsToBounds = false
        // Pushed by the end of the bar, the nearest ones fly the furthest
        for index in bricks.indices {
            let near = bricks[index].view.center.x / wall.bounds.width
            bricks[index].speed = CGPoint(x: .random(in: -120...160) + near * 120, y: -.random(in: 60...260) - near * 200)
            bricks[index].spin = .random(in: -7...7)
        }
        bar.shakeSideways(6)
        tap(.heavy)
        after(0.25) { [unowned self] in self.tap(.medium) }
        after(0.7) { [unowned self] in self.filled = 100 }
    }

    /// Seen through, the wall shows where the bar was, and how much was missing or too much.
    private func show() {
        state = .shown
        wall.transform = .identity
        UIView.animate(withDuration: 0.15) { self.wall.alpha = 0.18 }
        let a = x(min(reached, 105)), b = x(100), y = barY - 20
        gap.draw { path in
            for end in [a, b] {
                path.move(to: CGPoint(x: end, y: y - 9))
                path.addLine(to: CGPoint(x: end, y: y + 9))
            }
            path.move(to: CGPoint(x: a, y: y))
            path.addLine(to: CGPoint(x: b, y: y))
        }
        gap.isHidden = false
        after(1.3) { [unowned self] in self.restart() }
    }

    private func restart() {
        state = .running
        reached = 0
        beaten = 0
        bar.set(0)
        gap.isHidden = true
        for dot in beats { dot.backgroundColor = paint.line; dot.transform = .identity }
        UIView.animate(withDuration: 0.15) { self.wall.alpha = 1 }
    }
}
