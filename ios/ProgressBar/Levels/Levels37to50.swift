import UIKit

/// The button is no button, it is the piece missing from the bar: drag it into the hole.
final class Level37: Level {
    override var overflow: CGRect { CGRect(x: barLeft, y: barY - 24, width: barWidth, height: 48) }

    override func build() {
        bar.isHidden = true
        let hole: CGFloat = 122, side = (barWidth - hole) / 2, gap = CGPoint(x: W / 2, y: barY)
        let left = UIView(), right = UIView()
        for (view, x) in [(left, barLeft + side / 2), (right, barLeft + barWidth - side / 2)] {
            view.sized(side, 48)
            view.backgroundColor = paint.track
            view.layer.cornerRadius = 16
            view.clipsToBounds = true
            view.isUserInteractionEnabled = false
            add(view, x, barY)
        }
        left.layer.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
        right.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        let full = UIView(frame: left.bounds), rest = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: 48))
        full.backgroundColor = paint.fill
        rest.backgroundColor = paint.fill
        left.addSubview(full)
        right.addSubview(rest)
        // What is in the bar pushes against the void
        idle(full) { .init(translationX: CGFloat(cos($0 * 2 * .pi / 1.1) - 1) * side * 0.04, y: 0) }

        let piece = Grip().sized(hole, 48).named("piece")
        piece.backgroundColor = paint.fill
        piece.isAccessibilityElement = true
        piece.accessibilityLabel = "+"
        let plus = Text("+", Fonts.heavy(22), paint.onFill).fit()
        piece.addSubview(plus)
        plus.at(hole / 2, 24)
        add(piece, W / 2, below)
        let home = piece.center
        piece.onStart = { [unowned self] _ in
            piece.hop()
            for view in [left, right] {
                view.layer.borderColor = self.paint.ink.cgColor
                let glow = CABasicAnimation(keyPath: "borderWidth")
                glow.fromValue = 5
                glow.toValue = 0
                glow.duration = 0.7
                view.layer.add(glow, forKey: "glow")
            }
        }
        piece.onEnd = { [unowned self] centre, _, _ in
            let fits = centre.distance(to: gap) < 48
            UIView.animate(withDuration: 0.16) { piece.center = fits ? gap : home }
            guard fits else { return }
            plus.isHidden = true
            piece.isUserInteractionEnabled = false
            self.tap()
            UIView.animate(withDuration: 0.26, delay: 0.1) { rest.frame.size.width = side }
            self.after(0.4) { [unowned self] in self.filled = 100 }
        }
    }
}

/// Someone knocks from inside the phone: knock back three times, on its back or on the table it lies on.
final class Level38: Level {
    /// What the speaker plays, the phone would feel as a knock.
    override func loudness(of sound: Sounds.Name) -> Float { isWon ? 1 : 0 }

    private static let period = 3.9
    private var knocks: [Double] = []
    private var quiet = 0.0
    private var blow: Blow?
    /// The last time the phone was not still.
    private var stirred = 0.0
    private var smooth = SIMD3<Double>(0, 0.5, 0.87)
    private var nextKnock = 0.8
    private let door = Shape(), handle = Shape(), strokes = Shape()
    /// How much the handle still turns, and the strokes around the screen still call; from 1 to 0.
    private var turn: CGFloat = 0, call: CGFloat = 0
    private var lastTouch = -1.0
    override var usesMotion: Bool { true }

    /// Room for a whole door above the bar, with the number on it.
    override func build() {
        bar.center.y = (H * 0.82).rounded()
        let floor = bar.center.y - 18, top: CGFloat = 32, high = floor - top, half = (high * 0.29).rounded()
        // The frame and the sill stay, the door shakes in them
        let frame = Shape(stroke: paint.line, width: 3), sill = Shape(stroke: paint.ink, width: 3)
        frame.draw { path in
            path.move(to: CGPoint(x: -half - 9, y: floor))
            path.addLine(to: CGPoint(x: -half - 9, y: top - 1))
            path.addQuadCurve(to: CGPoint(x: -half - 1, y: top - 9), controlPoint: CGPoint(x: -half - 9, y: top - 9))
            path.addLine(to: CGPoint(x: half + 1, y: top - 9))
            path.addQuadCurve(to: CGPoint(x: half + 9, y: top - 1), controlPoint: CGPoint(x: half + 9, y: top - 9))
            path.addLine(to: CGPoint(x: half + 9, y: floor))
        }
        sill.draw { path in
            path.move(to: CGPoint(x: -half - 26, y: floor))
            path.addLine(to: CGPoint(x: half + 26, y: floor))
        }
        door.shape.strokeColor = paint.ink.cgColor
        door.shape.fillColor = nil
        door.shape.lineWidth = 3
        door.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -half, y: top, width: half * 2, height: high - 4), cornerRadius: 4)) }
        let panels = Shape(stroke: paint.ink, width: 2)
        panels.draw { path in
            for (from, to) in [(top + 14, top + high * 0.4), (top + high * 0.55, floor - 18)] {
                path.append(UIBezierPath(roundedRect: CGRect(x: 14 - half, y: from, width: half * 2 - 28, height: to - from), cornerRadius: 4))
            }
        }
        door.addSubview(panels)
        // It turns around its knob
        handle.shape.fillColor = paint.fill.cgColor
        handle.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -6, y: -6, width: 12, height: 12)))
            path.append(UIBezierPath(roundedRect: CGRect(x: -24, y: -3.5, width: 26, height: 7), cornerRadius: 3.5))
        }
        strokes.shape.strokeColor = paint.ink.cgColor
        strokes.shape.lineWidth = 4
        for view in [frame, sill, door] { add(view, W / 2, 0) }
        add(handle, W / 2 + half - 14, top + high * 0.475)
        add(strokes, 0, 0)
        number.font = Fonts.heavy(60)
        number.fit().at(W / 2, top + 7 + high * 0.2)
        bringSubviewToFront(number)
    }

    private func rattle() { for view in [door, handle, number] as [UIView] { view.shakeSideways(5) } }

    /// Small strokes all around the screen: it comes from behind it.
    private func drawStrokes() {
        strokes.alpha = call
        guard call > 0 else { return }
        let long = 10 + 8 * abs(sin(call * 9)), gap: CGFloat = 8
        strokes.draw { path in
            func line(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
                path.move(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x + dx * long, y: y + dy * long))
            }
            for index in 1...9 {
                let x = self.W * CGFloat(index) / 10
                line(x, gap, 0, 1)
                line(x, self.H - gap, 0, -1)
            }
            for index in 1...4 {
                let y = self.H * CGFloat(index) / 5
                line(gap, y, 1, 0)
                line(self.W - gap, y, -1, 0)
            }
        }
    }

    override func tick(_ dt: Double) {
        turn = max(0, turn - CGFloat(dt) / 0.5)
        handle.transform = .init(rotationAngle: sin(turn * 12) * turn * 0.49)
        call = max(0, call - CGFloat(dt) / 1.2)
        drawStrokes()
        guard time >= nextKnock else { return }
        nextKnock = time + Level38.period
        for index in 0..<3 {
            after(Double(index) * 0.26) { [unowned self] in
                // Its own knocks move the phone for longer than they last
                self.quiet = max(self.quiet, self.time + 0.75)
                self.tap(.rigid)
                Sounds.shared.play(.knock)
                self.rattle()
            }
        }
        quiet = time + 1.3
    }

    /// A knock on the glass moves the handle, and shows where knocking would count.
    override func touched(_ p: CGPoint) {
        lastTouch = time
        turn = 1
        call = 1
    }

    /// A knock comes out of the blue on a phone held still, is over at once, and pushes the phone away from the finger,
    /// through its screen. A hand that moves does none of the three, and starts the count again.
    override func moved(_ motion: Motion, _ dt: Double) {
        let jolt = motion.force - smooth, strength = (jolt * jolt).sum().squareRoot(), isLoud = strength > 0.32
        // What is still follows the hand, but hardly the jolts
        smooth += jolt * min(1, dt * (isLoud ? 1.5 : 12))
        let calm = time - stirred
        if strength > 0.13 { stirred = time }
        guard time > quiet, time - lastTouch > 0.35 else { blow = nil; return }
        if isLoud {
            if blow == nil { blow = Blow(start: time, end: time, wasCalm: calm > 0.12) }
            blow?.end = time
            if strength > blow!.strength { blow?.strength = strength; blow?.push = abs(jolt.z) }
        } else if let one = blow, time - stirred > 0.05 {
            blow = nil
            heard(one)
        } else if let one = blow, time - one.start > 0.3 {
            // Still trembling: it was the hand
            blow = nil
            startOver()
        }
        if let last = knocks.last, time - last > 1.1 { startOver() }
    }

    private func heard(_ blow: Blow) {
        guard blow.wasCalm, blow.end - blow.start < 0.08, blow.push > blow.strength * 0.7 else { startOver(); return }
        knocks.append(blow.start)
        rattle()
        nextKnock = max(nextKnock, time + 1.4)
        filled = Double(knocks.count) * 34
    }

    private func startOver() {
        knocks = []
        filled = 0
    }

    private struct Blow {
        let start: Double
        var end: Double
        let wasCalm: Bool
        /// At its strongest, and how much of it went through the screen.
        var strength = 0.0, push = 0.0
    }
}

/// The bar fills by itself, but it leaks: hold a finger on each hole until its patch stays.
final class Level41: Level {
    private struct Hole { let at: Double, x: CGFloat, view: UIView; var held = 0.0, isShut = false }
    private var holes: [Hole] = []
    private var drops: [(view: UIView, speed: CGFloat)] = []
    private var finger: CGPoint?
    private var drip = 0.0

    override func build() {
        for at in [35.0, 62, 86] {
            let view = UIView().sized(24, 24)
            view.backgroundColor = paint.ground
            view.layer.borderColor = paint.mid.cgColor
            view.layer.borderWidth = 3
            view.layer.cornerRadius = 12
            view.isUserInteractionEnabled = false
            let x = barLeft + barWidth * CGFloat(at) / 100
            holes.append(Hole(at: at, x: x, view: add(view, x, barY)))
        }
    }

    override func down(_ p: CGPoint) { finger = p }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        if let index = holes.firstIndex(where: { !$0.isShut && filled >= $0.at - 0.5 }) {
            let hole = holes[index], isOn = finger.map { $0.distance(to: CGPoint(x: hole.x, y: barY)) < 48 } ?? false
            holes[index].held = isOn ? hole.held + dt : 0
            hole.view.transform = .init(scaleX: 1 + CGFloat(holes[index].held) * 0.7, y: 1 + CGFloat(holes[index].held) * 0.7)
            if holes[index].held > 0.9 {
                holes[index].isShut = true
                hole.view.backgroundColor = paint.fill
                hole.view.layer.borderColor = paint.ink.cgColor
                tap()
            }
            drip += dt
            if !isOn && drip > 0.14 { drip = 0; leak(hole.x) }
        } else {
            filled += dt * 26
        }
        for index in drops.indices {
            drops[index].speed += 700 * CGFloat(dt)
            drops[index].view.center.y += drops[index].speed * CGFloat(dt)
        }
        drops.filter { $0.view.center.y > H + 10 }.forEach { $0.view.removeFromSuperview() }
        drops.removeAll { $0.view.center.y > H + 10 }
    }

    private func leak(_ x: CGFloat) {
        let drop = UIView().sized(9, 9)
        drop.backgroundColor = paint.fill
        drop.layer.cornerRadius = 4.5
        drop.isUserInteractionEnabled = false
        drops.append((add(drop, x + .random(in: -3...3), barY + 16), 40))
    }
}

/// The game has no bar left: it has been hiding one above the screen, which comes down with the finger.
final class Level42: Level {
    private var from: CGPoint?
    private let dots = Shape()
    private var pulled: CGFloat = 0
    override var edges: UIRectEdge { .top }
    override var overflow: CGRect { bar.frame }

    override func build() {
        bar.set(100, animated: false)
        bar.center.y = -30
        dots.shape.strokeColor = paint.mid.cgColor
        dots.shape.fillColor = nil
        dots.shape.lineWidth = 2
        dots.shape.lineDashPattern = [2, 8]
        dots.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -self.barWidth / 2, y: -8, width: self.barWidth, height: 16), cornerRadius: 8)) }
        add(dots, W / 2, barY)
        // A small screen, and an arrow that comes down from its upper edge
        let screen = Shape(stroke: paint.ink, width: 4), arrow = Shape(stroke: paint.fill, width: 6)
        screen.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -80, y: -44, width: 160, height: 88), cornerRadius: 14)) }
        arrow.draw { path in
            path.move(to: CGPoint(x: 0, y: -44))
            path.addLine(to: CGPoint(x: 0, y: -4))
            path.move(to: CGPoint(x: -13, y: -17))
            path.addLine(to: CGPoint(x: 0, y: -4))
            path.addLine(to: CGPoint(x: 13, y: -17))
        }
        add(screen, W / 2, below)
        add(arrow, W / 2, below)
        idle(arrow) { .init(translationX: 0, y: CGFloat($0.truncatingRemainder(dividingBy: 1.6) / 1.6) * 30) }
    }

    override func down(_ p: CGPoint) {
        from = p.y < 56 ? p : nil
        if from == nil { dots.shakeSideways(8) }
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        pulled = p.y - from.y
        bar.center.y = min(barY, -30 + pulled * 1.2)
        if pulled * 1.2 - 30 >= barY * 0.8 { land() }
    }

    override func up(_ p: CGPoint) {
        guard from != nil else { return }
        from = nil
        if pulled > 60 { land() } else { UIView.animate(withDuration: 0.2) { self.bar.center.y = -30 } }
    }

    private func land() {
        from = nil
        dots.isHidden = true
        UIView.animate(withDuration: 0.15) { self.bar.center.y = self.barY }
        after(0.2) { [unowned self] in self.filled = 100 }
    }
}

/// The bar is not too empty, it is too long: slice off what is empty.
final class Level43: Level {
    private var fill: CGFloat = 0, end: CGFloat = 0
    private var from: CGPoint?
    private var isBusy = false, cuts = 0
    private let track = UIView(), inner = UIView(), scissors = UIView(), blades = [Shape(), Shape()]
    private var falling: [(view: UIView, speed: CGFloat)] = []
    override var overflow: CGRect { track.frame }

    override func build() {
        bar.isHidden = true
        fill = barWidth * 0.61
        end = barWidth
        track.backgroundColor = paint.track
        track.clipsToBounds = true
        track.layer.cornerRadius = 17
        track.isUserInteractionEnabled = false
        inner.backgroundColor = paint.fill
        track.addSubview(inner)
        addSubview(track)
        lay(0)
        drawScissors()
        // They come and go under the bar, snipping
        scissors.transform = .init(scaleX: 1.2, y: 1.2)
        idle(add(scissors, W / 2, below + 8)) { .init(translationX: CGFloat(sin($0 * 1.1)) * 90, y: 0).scaledBy(x: 1.2, y: 1.2) }
        snip()
    }

    /// Two halves turning around their screw, each with its blade, its shank and its ring.
    private func drawScissors() {
        for (blade, side) in zip(blades, [-1, 1] as [CGFloat]) {
            blade.shape.fillColor = paint.ink.cgColor
            blade.draw { path in
                path.move(to: CGPoint(x: -side * 5, y: 6))
                path.addLine(to: CGPoint(x: side * 4, y: 4))
                path.addQuadCurve(to: CGPoint(x: -side, y: -48), controlPoint: CGPoint(x: side * 6, y: -26))
                path.close()
            }
            let ring = Shape(stroke: paint.ink, width: 5)
            ring.draw { path in
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: -side * 5, y: 22))
                path.append(UIBezierPath(ovalIn: CGRect(x: -side * 9 - 10, y: 20, width: 20, height: 26)))
            }
            blade.addSubview(ring)
            scissors.addSubview(blade)
        }
        let screw = Shape(fill: paint.ground)
        screw.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -2.5, y: -2.5, width: 5, height: 5))) }
        scissors.addSubview(screw)
    }

    private func snip() {
        let open = CGFloat(8 + 14 * abs(sin(time * 3.2))) * .pi / 180
        blades[0].transform = .init(rotationAngle: -open)
        blades[1].transform = .init(rotationAngle: open)
    }

    private func lay(_ push: CGFloat) {
        track.frame = CGRect(x: barLeft, y: barY - 17, width: end, height: 34)
        inner.frame = CGRect(x: 0, y: 0, width: min(end, fill + push), height: 34)
    }

    override func tick(_ dt: Double) {
        snip()
        if !isBusy { lay(CGFloat(max(0, sin(time * 4))) * 9) }
        for index in falling.indices {
            falling[index].speed += 1500 * CGFloat(dt)
            falling[index].view.center.y += falling[index].speed * CGFloat(dt)
            falling[index].view.transform = falling[index].view.transform.rotated(by: CGFloat(dt) * 0.6)
        }
        falling.filter { $0.view.center.y > H + 200 }.forEach { $0.view.removeFromSuperview() }
        falling.removeAll { $0.view.center.y > H + 200 }
    }

    override func down(_ p: CGPoint) { from = p }

    override func move(_ p: CGPoint) {
        guard let a = from, !isBusy, min(a.y, p.y) < barY - 17, max(a.y, p.y) > barY + 17 else { return }
        from = nil
        cut(a.x + (p.x - a.x) * (barY - a.y) / (p.y - a.y))
    }

    /// A mere touch on the bar cuts it too, for who does not slice well.
    override func up(_ p: CGPoint) {
        if let a = from, !isBusy, abs(p.y - barY) < 30, p.distance(to: a) < 12 { cut(p.x) }
        from = nil
    }

    private func cut(_ x: CGFloat) {
        let x = x - barLeft
        guard x > 20, x < end - 6 else { return }
        cuts += 1
        Sounds.shared.play(.slice)
        tap(.medium)
        if x < fill - 14 {
            // What is cut off the full part falls with the rest, then grows again
            isBusy = true
            drop(x, end, paint.track)
            drop(x, fill, paint.fill)
            let keep = end
            end = x
            lay(0)
            shake(track)
            after(0.8) { [unowned self] in self.end = keep; self.isBusy = false }
            return
        }
        let cut = max(x, fill)
        drop(cut, end, paint.track)
        end = cut
        lay(0)
        guard end - fill < 32 else { return }
        if cuts == 1 { game.achievements.earn(.steadyHand) }
        isBusy = true
        after(0.35) { [unowned self] in
            UIView.animate(withDuration: 0.26) { self.end = self.barWidth; self.fill = self.barWidth; self.lay(0) }
            self.after(0.32) { [unowned self] in self.filled = 100 }
        }
    }

    private func drop(_ from: CGFloat, _ to: CGFloat, _ color: UIColor) {
        guard to - from > 2 else { return }
        let piece = UIView(frame: CGRect(x: barLeft + from, y: barY - 17, width: to - from, height: 34))
        piece.backgroundColor = color
        piece.layer.cornerRadius = 12
        piece.isUserInteractionEnabled = false
        insertSubview(piece, belowSubview: track)
        falling.append((piece, 0))
    }
}

/// The number is heavy and the bar tips to its side: carry it to the other end.
final class Level44: Level {
    private let beam = UIView(), fluid = UIView(), weight = Grip()
    private var x: CGFloat = 0, angle = -9.0, amount = 30.0, wobble = 0.0
    private var reach: CGFloat { barWidth / 2 - 62 }
    private var pivot: CGFloat { barY + 34 }
    override var overflow: CGRect { CGRect(x: barLeft, y: pivot - 13, width: barWidth, height: 26) }

    override func build() {
        bar.isHidden = true
        number.isHidden = true
        let foot = Shape(fill: paint.line)
        foot.draw { path in
            path.move(to: CGPoint(x: 0, y: 6))
            path.addLine(to: CGPoint(x: 34, y: 110))
            path.addLine(to: CGPoint(x: -34, y: 110))
            path.close()
        }
        add(foot, W / 2, pivot)
        beam.sized(barWidth, 26)
        beam.backgroundColor = paint.track
        beam.layer.cornerRadius = 13
        beam.clipsToBounds = true
        beam.isUserInteractionEnabled = false
        fluid.backgroundColor = paint.fill
        beam.addSubview(fluid)
        add(beam, W / 2, pivot)
        weight.sized(130, 90).named("weight")
        let label = Text(String(place), Fonts.heavy(80), paint.ink, kern: -3).fit()
        weight.addSubview(label)
        label.at(65, 45)
        weight.isAccessibilityElement = true
        weight.accessibilityLabel = String(place)
        x = W / 2 - reach
        add(weight, x, pivot - 60)
        weight.onMove = { [unowned self] centre, _ in self.x = centre.x.clamped(self.W / 2 - self.reach, self.W / 2 + self.reach) }
        tick(0)
    }

    override func down(_ p: CGPoint) { if abs(p.y - pivot) < 60 { wobble = 5 } }

    override func tick(_ dt: Double) {
        let far = Double((x - W / 2) / reach), goal = far * 9 * (weight.isHeld ? 0.55 : 1)
        angle += (goal - angle) * min(1, dt * 5)
        wobble *= exp(-dt * 5)
        let turn = CGFloat((angle + sin(time * 17) * wobble) * .pi / 180)
        beam.transform = .init(rotationAngle: turn)
        weight.center = CGPoint(x: x, y: pivot + tan(turn) * (x - W / 2) - 54 - (weight.isHeld ? 10 : 0))
        weight.transform = .init(rotationAngle: turn)
        // What the bar holds gathers on its low side; only once it flows to the right does it fill
        if angle > 4 { amount += dt * 60 } else { amount += (30 + max(0, 20 - abs(angle) * 6) - amount) * min(1, dt * 3) }
        amount = min(100, amount)
        fluid.frame = CGRect(x: 0, y: 0, width: barWidth * CGFloat(amount) / 100, height: 26)
        if amount >= 100 && !weight.isHeld { filled = 100 }
    }
}

/// The bar has to fall asleep: rock it slowly, from one side to the other, and never shake it.
final class Level46: Level {
    private var side = 0, turnedAt = 0.0, awake = 0.0
    private let cradle = UIView()
    private var eyes: [(pupil: Shape, lid: Shape, lashes: [Shape])] = []
    /// How open the eyes are, from 0 to 1.
    private var open: CGFloat = 0.5
    private var tilt = 0.0
    override var usesMotion: Bool { true }

    override func build() {
        for side in [-1, 1] as [CGFloat] { addEye(number.bounds.midX + side * 27, number.bounds.midY - 28) }
        look()
        drawCradle()
        cradle.transform = .init(scaleX: 1.2, y: 1.2)
        add(cradle, W / 2, below + 66)
        // It rolls on its curved foot, which is part of a circle
        idle(cradle) {
            let lean = CGFloat(sin($0 * 2 * .pi / 2.6)) * 0.19, radius: CGFloat = 150 * 1.2
            return .init(translationX: lean * radius, y: -radius).rotated(by: lean).translatedBy(x: 0, y: radius).scaledBy(x: 1.2, y: 1.2)
        }
    }

    /// The eyes belong to the number, over the top of its digits.
    private func addEye(_ x: CGFloat, _ y: CGFloat) {
        let white = Shape(fill: paint.ground), pupil = Shape(fill: paint.ink), lid = Shape(stroke: paint.ink, width: 3)
        white.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -22, y: -22, width: 44, height: 44))) }
        // Edged with the ground, to stand out from the digits
        let lashes = [Shape(stroke: paint.ground, width: 8), Shape(stroke: paint.ink, width: 2.5)]
        for lash in lashes {
            lash.draw { path in
                for side in [-1, 0, 1] as [CGFloat] {
                    path.move(to: CGPoint(x: side * 7, y: side == 0 ? 18 : 16.5))
                    path.addLine(to: CGPoint(x: side * 11, y: side == 0 ? 26 : 24))
                }
            }
        }
        for view in lashes + [pupil, lid] { white.addSubview(view) }
        number.addSubview(white.at(x, y))
        eyes.append((pupil, lid, lashes))
    }

    /// Its origin is where its foot touches the floor.
    private func drawCradle() {
        let foot = Shape(stroke: paint.ink, width: 4), hood = Shape(fill: paint.ground, stroke: paint.ink, width: 4)
        let basket = Shape(fill: paint.fill), hem = Shape(stroke: paint.ground, width: 3)
        foot.draw { path in
            path.append(UIBezierPath(arcCenter: CGPoint(x: 0, y: -150), radius: 150, startAngle: 64 * .pi / 180, endAngle: 116 * .pi / 180, clockwise: true))
            for side in [-1, 1] as [CGFloat] {
                path.move(to: CGPoint(x: side * 34, y: -34))
                path.addLine(to: CGPoint(x: side * 42, y: -7))
            }
        }
        hood.draw { path in
            path.move(to: CGPoint(x: -60, y: -66))
            path.addCurve(to: CGPoint(x: -8, y: -66), controlPoint1: CGPoint(x: -66, y: -112), controlPoint2: CGPoint(x: -18, y: -116))
            path.close()
        }
        basket.draw { path in
            path.move(to: CGPoint(x: -62, y: -66))
            path.addLine(to: CGPoint(x: 62, y: -66))
            path.addCurve(to: CGPoint(x: 0, y: -18), controlPoint1: CGPoint(x: 58, y: -18), controlPoint2: CGPoint(x: 34, y: -18))
            path.addCurve(to: CGPoint(x: -62, y: -66), controlPoint1: CGPoint(x: -34, y: -18), controlPoint2: CGPoint(x: -58, y: -18))
            path.close()
        }
        hem.draw { path in
            path.move(to: CGPoint(x: -40, y: -52))
            path.addLine(to: CGPoint(x: 40, y: -52))
        }
        for view in [foot, hood, basket, hem] { cradle.addSubview(view) }
    }

    /// The lids are as low as it is sleepy; shut, they show their lashes.
    private func look() {
        let radius: CGFloat = 18, height = radius * (1 - 2 * open), half = max(0, radius * radius - height * height).squareRoot()
        for eye in eyes {
            // What the lid leaves of the pupil
            let cut = asin(((height - 3) / 8).clamped(-1, 1))
            eye.pupil.draw { path in
                path.append(UIBezierPath(arcCenter: CGPoint(x: 0, y: 3), radius: 8, startAngle: cut, endAngle: .pi - cut, clockwise: true))
                path.close()
            }
            eye.pupil.isHidden = height >= 11
            eye.lid.draw { path in
                path.append(UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)))
                if self.open < 0.95 {
                    path.move(to: CGPoint(x: -half, y: height))
                    path.addLine(to: CGPoint(x: half, y: height))
                }
            }
            for lash in eye.lashes { lash.isHidden = open >= 0.12 }
        }
    }

    /// Half shut at first, lower at each swing, wide open once shaken.
    override func tick(_ dt: Double) {
        awake = max(0, awake - dt)
        let goal = awake > 0 ? 1 : 0.5 * CGFloat(1 - filled / 100)
        open += (goal - open) * min(1, CGFloat(dt) * (goal > open ? 20 : 4))
        look()
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let strength = (motion.force * motion.force).sum().squareRoot()
        if strength > 1.6 || strength < 0.4 {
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
        if side != 0 && awake <= 0 && lasted > 0.45 && lasted < 3.5 { filled += 17; tap() }
        side = now
        turnedAt = time
    }
}

/// The bar is half full: the other half is sand, down below. Turn the phone upside down, and wait.
final class Level50: Level {
    private var sand = 0.0, flow = false, isTurned = false
    /// Where a finger turned the glass to, and how much of that is still there once let go.
    private var angle: CGFloat = 0, settle = 0.0
    private let top = Shape(), bottom = Shape(), stream = Shape()
    private let glass = Grip()
    override var usesMotion: Bool { true }
    private let high: CGFloat = 74

    override func build() {
        filled = 50
        glass.sized(130, 170).named("glass")
        top.shape.fillColor = paint.fill.cgColor
        bottom.shape.fillColor = paint.fill.cgColor
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.lineWidth = 4
        let frame = Shape(stroke: paint.ink, width: 5)
        frame.draw { path in
            for end in [-1, 1] as [CGFloat] {
                path.move(to: CGPoint(x: -52, y: self.high * end))
                path.addLine(to: CGPoint(x: 52, y: self.high * end))
                path.move(to: CGPoint(x: -42, y: self.high * end))
                path.addCurve(to: CGPoint(x: -5, y: 0), controlPoint1: CGPoint(x: -42, y: 26 * end), controlPoint2: CGPoint(x: -5, y: 20 * end))
                path.move(to: CGPoint(x: 42, y: self.high * end))
                path.addCurve(to: CGPoint(x: 5, y: 0), controlPoint1: CGPoint(x: 42, y: 26 * end), controlPoint2: CGPoint(x: 5, y: 20 * end))
            }
        }
        for part in [top, bottom, stream, frame] { glass.addSubview(part); part.at(65, 85) }
        add(glass, W / 2, below)
        // Turned with a finger, it comes back upright: this is not how it is done
        glass.onMove = { [unowned self] _, finger in
            self.angle = ((finger.x - self.W / 2) / 90).clamped(-2.4, 2.4)
            self.settle = 0
        }
        glass.onEnd = { [unowned self] _, _, _ in
            self.settle = 1
        }
        pour()
    }

    /// The sand in each bulb: a level surface, narrower towards the neck.
    private func pour() {
        func heap(_ shape: Shape, _ share: Double, _ end: CGFloat, fromNeck: Bool) {
            shape.draw { path in
                guard share > 0.01 else { return }
                let deep = (self.high - 8) * CGFloat(share), wide = { (y: CGFloat) -> CGFloat in 6 + 32 * min(1, pow(y / 52, 1.3)) }
                let near = fromNeck ? 4 : self.high - 3 - deep, far = fromNeck ? 4 + deep : self.high - 3
                path.move(to: CGPoint(x: -wide(near), y: near * end))
                for step in 0...8 { let y = near + (far - near) * CGFloat(step) / 8; path.addLine(to: CGPoint(x: -wide(y), y: y * end)) }
                for step in 0...8 { let y = far - (far - near) * CGFloat(step) / 8; path.addLine(to: CGPoint(x: wide(y), y: y * end)) }
                path.close()
            }
        }
        // Upside down, the bulb drawn below is the upper one: its sand lies on the neck
        heap(bottom, 0.62 * (1 - sand), 1, fromNeck: flow)
        heap(top, 0.62 * sand, -1, fromNeck: !flow && sand > 0)
        stream.draw { path in
            guard self.flow && self.sand < 1 else { return }
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 0, y: -self.high + 8))
        }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        flow = motion.held.y < -0.5
        // Where the window turned with the tablet, the hourglass has to be turned over by hand
        isTurned = flow && motion.up.y > 0
    }

    override func tick(_ dt: Double) {
        if flow { sand = min(1, sand + dt / 4) }
        settle = max(0, settle - dt * 2)
        let swing = glass.isHeld ? angle : angle * CGFloat(settle * settle * cos((1 - settle) * 9))
        glass.transform = .init(rotationAngle: swing + (isTurned ? .pi : 0))
        pour()
        filled = 50 + sand * 50
    }
}
