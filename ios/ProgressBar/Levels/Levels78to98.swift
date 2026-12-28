import UIKit

/// Two pins, some water and a stone: the stone has to plug the hole before the water runs over it.
final class Level78: Level {
    private let water = Shape(), stone = Shape(), grate = Shape(), run = Shape(), leaks = [Shape(), Shape()]
    private let stonePin = Grip(), waterPin = Grip()
    private var isStoneOut = false, isWaterOut = false, isLost = false
    /// Seconds since the stone, then the water, was let go; and how much water is left above its pin.
    private var fall = 0.0, flow = 0.0, share = 1.0, hasLanded = false
    private var c: CGFloat { W / 2 + 10 }
    private var home: CGFloat { c + 31 }
    private var mouth: CGFloat { barLeft + 22 }

    /// The scene was drawn 400 high.
    private func y(_ value: CGFloat) -> CGFloat { value * H / 400 }
    private func p(_ x: CGFloat, _ value: CGFloat) -> CGPoint { CGPoint(x: x, y: y(value)) }

    override func build() {
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        bar.center.y = y(362)
        let wall = paint.ink.over(paint.ground, 0.62), pipe = [p(c - 2, 290), p(c - 2, 315), p(W + 30, 315)]
        let around = (y(152) - 14, y(152) + 26)
        for (index, side) in [-58, 58].enumerated() {
            let x = c + CGFloat(side), leak = leaks[index]
            trace(leak, [p(c, 112), CGPoint(x: x, y: around.0), CGPoint(x: x, y: around.1), p(c - 2 + CGFloat(side) / 5, 254)] + pipe, 16)
        }
        let slope = { [c, mouth] (x: CGFloat) -> CGFloat in 267 + (c - 44 - x) / (c - 78 - mouth) * 73 }
        trace(run, [p(c, 112), p(c - 6, 218), p(c - 64, slope(c - 64) - 14), p(mouth + 40, slope(mouth + 40) - 14), p(mouth + 17, 338), p(mouth + 17, 360)], 18)
        grate.shape.strokeColor = wall.cgColor
        grate.shape.lineWidth = 4
        grate.draw { path in
            path.move(to: self.p(self.c - 44, 298))
            path.addLine(to: self.p(self.c + 42, 298))
            for tooth in 1...4 {
                let x = self.c - 44 + 86 * CGFloat(tooth) / 5
                path.move(to: CGPoint(x: x, y: self.y(298) - 6))
                path.addLine(to: CGPoint(x: x, y: self.y(298) + 6))
            }
        }
        add(grate, 0, 0)
        // A rock with its edges, set apart from the pin by the ground
        stone.shape.fillColor = paint.mid.cgColor
        stone.shape.strokeColor = paint.ground.cgColor
        stone.shape.lineWidth = 3
        stone.draw { path in
            for (index, corner) in ([(-40, 11), (-44, -8), (-26, -28), (8, -31), (36, -19), (44, 6), (30, 27), (-22, 28)] as [(CGFloat, CGFloat)]).enumerated() {
                let point = CGPoint(x: corner.0, y: corner.1)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.close()
        }
        let edges = Shape(stroke: paint.ink.over(paint.ground, 0.25), width: 3)
        edges.draw { path in
            for ridge in [[(-24, -26), (-12, -6), (10, -2), (35, -18)], [(-12, -6), (-20, 26)]] as [[(CGFloat, CGFloat)]] {
                path.move(to: CGPoint(x: ridge[0].0, y: ridge[0].1))
                for corner in ridge.dropFirst() { path.addLine(to: CGPoint(x: corner.0, y: corner.1)) }
            }
        }
        stone.addSubview(edges)
        water.shape.fillColor = paint.fill.cgColor
        add(water, 0, 0)
        add(stone, c - 1, y(152))
        // The well, open below on the left; its floor on each side of the hole, then the sewer
        let well = [p(c - 80, -10), p(c - 80, 196), p(mouth, 272), p(mouth, 344)]
        let right = [p(c + 80, -10), p(c + 80, 236), p(c + 42, 246), p(c + 42, 298), p(W + 30, 298)]
        let left = [p(mouth + 34, 340), p(c - 44, 267), p(c - 44, 332), p(W + 30, 332)]
        for side in [well, right, left] { add(line(side, wall, 5), 0, 0) }
        set(waterPin, "waterPin", 88) { [unowned self] in
            self.isWaterOut = true
            self.flow = 0
            self.isLost = !self.isStoneOut
        }
        set(stonePin, "stonePin", 192) { [unowned self] in self.isStoneOut = true }
        tick(0)
    }

    private func line(_ points: [CGPoint], _ color: UIColor, _ width: CGFloat) -> Shape {
        let line = Shape(stroke: color, width: width)
        line.draw { path in
            path.move(to: points[0])
            points.dropFirst().forEach(path.addLine)
        }
        return line
    }

    private func trace(_ stream: Shape, _ points: [CGPoint], _ width: CGFloat) {
        stream.shape.path = line(points, paint.fill, width).shape.path
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.fillColor = nil
        stream.shape.lineWidth = width
        stream.isHidden = true
        add(stream, 0, 0)
    }

    private func set(_ pin: Grip, _ name: String, _ height: CGFloat, _ free: @escaping () -> Void) {
        pin.sized(246, 60).named(name)
        pin.isAccessibilityElement = true
        let inside = UIView(frame: pin.bounds), rod = UIView(frame: CGRect(x: 4, y: 21, width: 196, height: 18)), ring = UIView(frame: CGRect(x: 196, y: 8, width: 44, height: 44))
        inside.isUserInteractionEnabled = false
        // Edged with the ground, to stand out from the water where both have one colour
        rod.backgroundColor = paint.ink
        rod.layer.borderColor = paint.ground.cgColor
        rod.layer.borderWidth = 2
        rod.layer.cornerRadius = 9
        ring.layer.borderColor = paint.ink.cgColor
        ring.layer.borderWidth = 7
        ring.layer.cornerRadius = 22
        inside.addSubview(rod)
        inside.addSubview(ring)
        pin.addSubview(inside)
        add(pin, home, y(height))
        idle(inside) { t in .init(translationX: CGFloat(pow(max(0, sin(t * 1.6)), 6) * abs(sin(t * 21))) * 6, y: 0) }
        let pull = { [unowned self, unowned pin] in
            guard !self.isWaterOut else { pin.hop(8, 0.3); return }
            pin.isUserInteractionEnabled = false
            self.tap()
            Sounds.shared.play(.click)
            UIView.animate(withDuration: 0.24, delay: 0, options: .curveEaseIn) { pin.center.x = self.W + 200; pin.alpha = 0 }
            free()
        }
        pin.onMove = { [unowned self, unowned pin] centre, _ in
            guard pin.isUserInteractionEnabled else { return }
            pin.center.x = centre.x.clamped(self.home, self.home + 60)
            if centre.x > self.home + 36 { pull() }
        }
        pin.onEnd = { [unowned self, unowned pin] _, _, moved in
            guard pin.isUserInteractionEnabled else { return }
            if !moved { pull(); return }
            UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) { pin.center.x = self.home }
        }
    }

    override func tick(_ dt: Double) {
        if isStoneOut && !hasLanded {
            fall = min(1, fall + dt / 0.32)
            stone.center.y = y(152 + 110 * CGFloat(fall * fall))
            stone.transform = .init(rotationAngle: CGFloat(sin(fall * .pi)) * -0.2)
            if fall == 1 { hasLanded = true; tap(.medium); Sounds.shared.play(.knock) }
        }
        if isWaterOut {
            let before = flow
            flow += dt
            share = max(0, 1 - flow / 0.8)
            let head = CGFloat(min(1, flow / (isLost ? 0.9 : 0.7))), tail = CGFloat(((flow - 0.8) / 0.5).clamped(0, 1))
            for stream in isLost ? leaks : [run] {
                stream.isHidden = tail == 1
                stream.shape.strokeEnd = head
                stream.shape.strokeStart = tail
            }
            if !isLost {
                filled = (flow - 0.7) / 0.7 * 100
            } else if before < 0.45 && flow >= 0.45 {
                shake(grate)
            } else if flow >= 1.4 {
                restore()
            }
        } else {
            share = min(1, share + dt * 4)
        }
        drawWater()
    }

    private func restore() {
        isWaterOut = false
        waterPin.isUserInteractionEnabled = true
        leaks.forEach { $0.isHidden = true }
        UIView.animate(withDuration: 0.2, delay: 0, options: [.allowUserInteraction, .curveEaseOut]) { self.waterPin.center.x = self.home; self.waterPin.alpha = 1 }
    }

    private func drawWater() {
        let low = y(78), top = low - y(60) * CGFloat(share), c = self.c
        water.draw { path in
            guard self.share > 0.02 else { return }
            for step in 0...12 {
                let x = c - 74 + 148 * CGFloat(step) / 12, point = CGPoint(x: x, y: top + sin(CGFloat(self.time) * 2.6 + x * 0.06) * 2)
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            if self.isWaterOut {
                // Pours like through a funnel
                path.addQuadCurve(to: CGPoint(x: c + 9, y: low + 34), controlPoint: CGPoint(x: c + 62, y: low + 14))
                path.addLine(to: CGPoint(x: c - 9, y: low + 34))
                path.addQuadCurve(to: CGPoint(x: c - 74, y: top), controlPoint: CGPoint(x: c - 62, y: low + 14))
            } else {
                path.addLine(to: CGPoint(x: c + 74, y: low))
                path.addLine(to: CGPoint(x: c - 74, y: low))
            }
            path.close()
        }
    }
}

/// The bar is not small, it is far: bring it closer along the road.
final class Level82: Level {
    private let far = UIView(), grip = Grip(), slot = Shape()
    private var x: CGFloat = 0, y: CGFloat = 0, isHere = false
    private var horizon: CGFloat { (H * 0.325).rounded() }
    private var near: CGFloat { H - 50 }
    private var start: CGFloat { horizon + (near - horizon) * 0.055 }
    override var overflow: CGRect { far.frame }

    override func build() {
        bar.isHidden = true
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        let deep = near - horizon, half = barWidth / 2 + 16
        func place(_ depth: CGFloat, _ side: CGFloat) -> CGPoint { CGPoint(x: W / 2 + side * depth, y: horizon + deep * depth) }
        let road = Shape(fill: paint.track), dashes = Shape(fill: paint.ground), posts = Shape(fill: paint.line), sky = Shape(stroke: paint.mid, width: 3)
        road.draw { path in
            path.move(to: CGPoint(x: self.W / 2 - 4, y: self.horizon))
            path.addLine(to: CGPoint(x: self.W / 2 + 4, y: self.horizon))
            path.addLine(to: place(1.5, half))
            path.addLine(to: place(1.5, -half))
            path.close()
        }
        dashes.draw { path in
            for (a, b) in [(0.09, 0.13), (0.18, 0.25), (0.34, 0.46), (0.6, 0.79), (1.1, 1.4)] as [(CGFloat, CGFloat)] {
                path.move(to: place(a, -7))
                path.addLine(to: place(a, 7))
                path.addLine(to: place(b, 7))
                path.addLine(to: place(b, -7))
                path.close()
            }
        }
        posts.draw { path in
            for depth in [0.1, 0.17, 0.29, 0.49, 0.8] as [CGFloat] {
                for side in [-1, 1] as [CGFloat] {
                    let foot = place(depth, side * (half + 26)), size = 84 * depth
                    path.append(UIBezierPath(roundedRect: CGRect(x: foot.x - size * 0.07, y: foot.y - size, width: size * 0.14, height: size), cornerRadius: size * 0.07))
                }
            }
        }
        sky.draw { path in
            path.move(to: CGPoint(x: -10, y: self.horizon))
            path.addLine(to: CGPoint(x: self.W + 10, y: self.horizon))
        }
        for part in [road, dashes, posts, sky] { add(part, 0, 0) }
        slot.shape.fillColor = nil
        slot.shape.strokeColor = paint.ink.cgColor
        slot.shape.lineWidth = 3
        slot.shape.lineDashPattern = [5, 9]
        slot.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -self.barWidth / 2, y: -13.5, width: self.barWidth, height: 27), cornerRadius: 13.5)) }
        add(slot, W / 2, near)
        far.backgroundColor = paint.fill
        far.isUserInteractionEnabled = false
        addSubview(far)
        grip.named("far")
        grip.isAccessibilityElement = true
        x = W / 2
        y = start
        lay()
        addSubview(grip)
        // Set from the opening, not to sing as a step
        filled = Double(size) * 99
        grip.onMove = { [unowned self] centre, finger in
            guard !self.isHere else { return }
            self.y = centre.y.clamped(self.start, self.near)
            // Sideways, it keeps to its road
            let slack = 8 + 60 * self.size
            self.x = centre.x.clamped(self.W / 2 - slack, self.W / 2 + slack)
            if max(centre.y, finger.y) > self.near - 12 { self.arrive() }
        }
        grip.onEnd = { [unowned self] _, _, moved in if !moved && !self.isHere { self.far.hop(8, 0.3) } }
    }

    private var size: CGFloat { (y - horizon) / (near - horizon) }

    private func arrive() {
        isHere = true
        tap(.medium)
        after(0.3) { [unowned self] in self.filled = 100 }
    }

    /// What is close by is only the mark of where it goes.
    override func down(_ p: CGPoint) { if abs(p.y - near) < 48 { slot.beat(1.03) } }

    private func lay() {
        let high = 5 + 22 * size
        far.sized(barWidth * size, high).at(x, y)
        far.layer.cornerRadius = high / 2
        grip.sized(max(130, barWidth * size), 90).at(x, y)
    }

    override func tick(_ dt: Double) {
        if isHere {
            y += (near - y) * CGFloat(min(1, dt * 18))
            x += (W / 2 - x) * CGFloat(min(1, dt * 18))
        } else if !grip.isHeld {
            y += (start + CGFloat(max(0, sin(time * 2.4))) * 7 - y) * CGFloat(min(1, dt * 4))
            x += (W / 2 - x) * CGFloat(min(1, dt * 5))
        }
        lay()
        filled = Double(size) * 99
    }
}

/// A million, eight by eight, takes for ever: laid on its side, the 8 is infinity.
final class Level88: Level {
    private static let million = 1_000_000.0
    private lazy var button = Key("+8", paint)
    private let eight = Shape(), grip = Grip()
    private var count = 0.0, race: Double?, before = 0.0
    private var score: Text!
    /// In degrees, clockwise: where the finger turned it, and where it settles.
    private var angle = 0.0, goal = 0.0, from = (angle: 0.0, finger: 0.0, point: CGPoint.zero), isTurning = false
    private let numbers = NumberFormatter()
    private var isLying: Bool { abs(goal.truncatingRemainder(dividingBy: 180)) == 90 }

    override func build() {
        numbers.numberStyle = .decimal
        numbers.maximumFractionDigits = 0
        numbers.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        let y = below + 14
        score = words("", 20, W / 2, barY + 33)
        button.named("key").sized(230, 112)
        button.layer.cornerRadius = 28
        // Drawn, not written: two equal loops make as good an infinity as an 8
        button.label.isHidden = true
        button.onPress = { [unowned self] in self.press() }
        let plus = Shape(stroke: paint.onFill, width: 13)
        plus.draw { path in
            path.move(to: CGPoint(x: -19, y: 0))
            path.addLine(to: CGPoint(x: 19, y: 0))
            path.move(to: CGPoint(x: 0, y: -19))
            path.addLine(to: CGPoint(x: 0, y: 19))
        }
        button.addSubview(plus)
        plus.at(62, 56)
        eight.shape.strokeColor = paint.onFill.cgColor
        eight.shape.fillColor = nil
        eight.shape.lineWidth = 13
        eight.draw { path in
            path.move(to: .zero)
            for side in [-1, 1] as [CGFloat] {
                path.addCurve(to: CGPoint(x: 0, y: 34 * side), controlPoint1: CGPoint(x: 26 * -side, y: 11 * side), controlPoint2: CGPoint(x: 26 * -side, y: 34 * side))
                path.addCurve(to: .zero, controlPoint1: CGPoint(x: 26 * side, y: 34 * side), controlPoint2: CGPoint(x: 26 * side, y: 11 * side))
            }
        }
        button.addSubview(eight)
        eight.at(151, 56)
        add(button, W / 2, y)
        grip.sized(104, 108).named("eight")
        add(grip, W / 2 + 36, y)
        grip.onStart = { [unowned self] finger in
            self.isTurning = false
            self.from = (self.angle, self.direction(finger), finger)
            self.button.isHighlighted = true
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in self.turn(finger) }
        grip.onEnd = { [unowned self] _, _, _ in
            self.button.isHighlighted = false
            if self.isTurning { self.settle() } else { self.press() }
        }
        show()
    }

    private func direction(_ p: CGPoint) -> Double { Double(atan2(p.y - grip.center.y, p.x - grip.center.x)) * 180 / .pi }

    private func turn(_ finger: CGPoint) {
        guard race == nil else { return }
        if !isTurning {
            guard finger.distance(to: from.point) > 8 else { return }
            isTurning = true
            button.isHighlighted = false
        }
        // Taken by its middle, it has no direction to follow: it rolls
        if from.point.distance(to: grip.center) < 16 {
            angle = from.angle + Double(finger.x - from.point.x) * 0.9
        } else {
            let turned = (direction(finger) - from.finger + 540).truncatingRemainder(dividingBy: 360) - 180
            angle = from.angle + turned
        }
    }

    /// Drawn to lying from fifty degrees around.
    private func settle() {
        isTurning = false
        let lying = 90 + 180 * ((angle - 90) / 180).rounded()
        goal = abs(angle - lying) < 50 ? lying : 180 * (angle / 180).rounded()
        button.accessibilityLabel = isLying ? "+∞" : "+8"
        if isLying { tap(.medium); Sounds.shared.play(.click) }
    }

    private func press() {
        guard race == nil else { return }
        if isLying {
            race = 0
            before = count
            tap(.medium)
        } else {
            count += 8
            score.beat(1.08, 0.14)
            show()
            filled = count / Level88.million * 100
        }
    }

    private func show() {
        let all = [count, Level88.million].map { numbers.string(from: NSNumber(value: $0)) ?? "" }
        score.set(all.joined(separator: " / "))
        score.fit()
    }

    override func tick(_ dt: Double) {
        if !isTurning { angle += (goal - angle) * min(1, dt * 14) }
        let isAtRest = !grip.isHeld && !isLying && race == nil
        let rock = isAtRest ? sin(time * 2.2) * max(0, sin(time * 0.8)) * 16 : 0
        eight.transform = .init(rotationAngle: CGFloat((angle + rock) * .pi / 180))
        guard let race else { return }
        let now = min(1, race + dt / 0.9)
        self.race = now
        count = before + (Level88.million - before) * now * now
        show()
        filled = count / Level88.million * 100
    }
}

/// An unlock pattern, and the greasy trace left on the glass by who drew it before.
final class Level93: Level {
    /// Each point next to the one before, so that no finger brushes another on its way.
    private static let patterns = [
        [0, 1, 2, 4, 6, 7], [2, 1, 0, 3, 4, 5], [0, 4, 8, 7, 6, 3], [6, 3, 0, 1, 4, 8], [1, 3, 4, 5, 7, 6],
        [2, 5, 4, 3, 6, 7], [3, 0, 4, 8, 5, 2], [7, 4, 1, 0, 3, 6], [5, 2, 4, 6, 3, 0], [0, 3, 4, 1, 2, 5]
    ]
    /// For the tests, which cannot see the trace.
    let pattern = Level93.patterns.randomElement()!
    private let smear = UIView(), prints = Shape(), grid = UIView(), mine = Shape()
    private var dots: [UIView] = [], drawn: [Int] = [], last: CGPoint?, isOpen = false
    private var strength = 0.24
    private var gap: CGFloat { min(130, H * 0.2625) }

    func spot(_ index: Int) -> CGPoint {
        CGPoint(x: W / 2 - 20 + CGFloat(index % 3 - 1) * gap, y: H * 0.45 + CGFloat(index / 3 - 1) * gap)
    }

    override func build() {
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        bar.center.y = H * 0.9
        // Three strokes one on the other, softer at the edges
        for width in [42, 32, 21] as [CGFloat] {
            let trace = Shape(stroke: paint.ink.withAlphaComponent(0.36), width: width)
            trace.draw { path in self.join(path, self.pattern.map(self.spot)) }
            smear.addSubview(trace)
        }
        smear.isUserInteractionEnabled = false
        add(smear, 0, 0)
        prints.shape.fillColor = nil
        prints.shape.strokeColor = paint.ink.cgColor
        prints.shape.lineWidth = 2.5
        prints.draw { path in
            for end in [self.pattern[0], self.pattern[5]].map(self.spot) {
                for ring in [15, 21, 27] as [CGFloat] { path.append(UIBezierPath(ovalIn: CGRect(x: end.x - ring * 0.84, y: end.y - ring, width: ring * 1.68, height: ring * 2))) }
            }
        }
        prints.alpha = 0.36
        add(prints, 0, 0)
        mine.shape.fillColor = nil
        mine.shape.strokeColor = paint.fill.cgColor
        mine.shape.lineWidth = 8
        add(mine, 0, 0)
        grid.isUserInteractionEnabled = false
        add(grid, 0, 0)
        for index in 0..<9 {
            let dot = UIView().sized(18, 18)
            dot.backgroundColor = paint.ink
            dot.layer.cornerRadius = 9
            grid.addSubview(dot)
            dots.append(dot.at(spot(index).x, spot(index).y))
        }
        tick(0)
    }

    private func join(_ path: UIBezierPath, _ points: [CGPoint]) {
        for (index, point) in points.enumerated() { if index == 0 { path.move(to: point) } else { path.addLine(to: point) } }
    }

    override func down(_ p: CGPoint) {
        guard !isOpen else { return }
        drawn = []
        last = p
        reach(p)
        draw(p)
    }

    override func move(_ p: CGPoint) {
        guard let from = last, !isOpen else { return }
        // A fast finger skips over points between two moves
        let steps = max(1, Int(p.distance(to: from) / 10))
        for step in 1...steps { let share = CGFloat(step) / CGFloat(steps); reach(CGPoint(x: from.x + (p.x - from.x) * share, y: from.y + (p.y - from.y) * share)) }
        last = p
        draw(p)
    }

    override func up(_ p: CGPoint) {
        guard last != nil, !isOpen else { return }
        last = nil
        if drawn == pattern || drawn == pattern.reversed() {
            isOpen = true
            draw(nil)
            tap(.medium)
            Sounds.shared.play(.click)
            drawn.forEach { dots[$0].beat(1.9, 0.3) }
            after(0.35) { [unowned self] in self.filled = 100 }
            return
        }
        if drawn.count > 1 {
            strength = min(0.9, strength + 0.17)
            shake(grid)
        }
        drawn.forEach(rest)
        drawn = []
        draw(nil)
    }

    private func reach(_ p: CGPoint) {
        guard let index = (0..<9).first(where: { spot($0).distance(to: p) < gap * 0.31 }), !drawn.contains(index) else { return }
        drawn.append(index)
        tap()
        UIView.animate(withDuration: 0.12) { self.dots[index].transform = .init(scaleX: 1.6, y: 1.6) }
    }

    private func rest(_ index: Int) { UIView.animate(withDuration: 0.2) { self.dots[index].transform = .identity } }

    private func draw(_ finger: CGPoint?) {
        mine.draw { path in
            guard !self.drawn.isEmpty else { return }
            self.join(path, self.drawn.map(self.spot) + (finger.map { [$0] } ?? []))
        }
    }

    override func tick(_ dt: Double) {
        // After twenty seconds it slowly gives itself away
        smear.alpha = CGFloat(min(0.9, strength + ((time - 20) * 0.03).clamped(0, 0.3)))
        prints.alpha = max(0.36, smear.alpha)
    }
}

private extension UIColor {
    var light: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return r * 0.3 + g * 0.59 + b * 0.11
    }
}

/// Stars that glow in the dark, once they have had some light: switch it off and touch them.
final class Level94: Level {
    private let veil = UIView(), lever = Grip(), plate = UIView(), rocker = UIView()
    private var stars: [(grip: Grip, body: Shape, halo: Shape)] = [], caught: Set<Int> = []
    private var isLit = true, charge = 1.0

    /// Two looks are already black: there the light turns the wall grey, and the dark is their own. In the third
    /// the wall is the colour of the level, and the dark is its ink.
    private var isBlack: Bool { paint.ground.light < paint.ink.light }
    private var wall: UIColor { isBlack ? paint.ink.over(paint.ground, 0.42) : paint.ground }
    private var night: UIColor { isBlack ? paint.ground : paint.ink }
    private var white: UIColor { isBlack ? paint.ink : paint.onFill }
    private var glow: UIColor { isBlack ? paint.fill : paint.ground }

    override func build() {
        let room = UIView(frame: bounds), floor = UIView(frame: CGRect(x: 0, y: H * 0.93, width: W, height: H * 0.07))
        room.backgroundColor = wall
        floor.backgroundColor = night.over(wall, 0.22)
        room.isUserInteractionEnabled = false
        room.addSubview(floor)
        insertSubview(room, at: 0)
        veil.frame = bounds
        veil.backgroundColor = night
        veil.isUserInteractionEnabled = false
        veil.alpha = 0
        addSubview(veil)
        bringSubviewToFront(bar)
        for (index, place) in [CGPoint(x: 0.21, y: 0.73), CGPoint(x: 0.81, y: 0.69), CGPoint(x: 0.28, y: 0.21)].enumerated() {
            let grip = Grip().sized(96, 96).named("star\(index)"), body = Shape(), halo = Shape()
            for (shape, size) in [(halo, 46), (body, 30)] as [(Shape, CGFloat)] {
                shape.draw { path in
                    for point in 0..<10 {
                        let far = point % 2 == 0 ? size : size * 0.5, angle = CGFloat(point) * .pi / 5 - .pi / 2
                        let p = CGPoint(x: cos(angle) * far, y: sin(angle) * far)
                        if point == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    }
                    path.close()
                }
                grip.addSubview(shape)
                shape.at(48, 48)
            }
            halo.shape.fillColor = glow.cgColor
            halo.shape.strokeColor = glow.cgColor
            halo.shape.lineWidth = 12
            body.shape.lineWidth = 5
            grip.transform = .init(rotationAngle: [-0.2, 0.25, 0.1][index])
            grip.isAccessibilityElement = true
            grip.accessibilityLabel = "★"
            grip.onMove = { _, _ in }
            grip.onEnd = { [unowned self] _, _, _ in self.touch(index) }
            add(grip, W * place.x, H * place.y)
            stars.append((grip, body, halo))
        }
        lever.sized(88, 112).named("switch")
        lever.isAccessibilityElement = true
        plate.frame = CGRect(x: 13, y: 8, width: 62, height: 96)
        plate.backgroundColor = white
        plate.layer.borderColor = night.cgColor
        plate.layer.borderWidth = 3
        plate.layer.cornerRadius = 14
        plate.isUserInteractionEnabled = false
        rocker.frame = CGRect(x: 14, y: 12, width: 34, height: 36)
        rocker.backgroundColor = night
        rocker.layer.cornerRadius = 8
        plate.addSubview(rocker)
        lever.addSubview(plate)
        add(lever, W / 2, H * 0.77)
        lever.onMove = { _, _ in }
        lever.onEnd = { [unowned self] _, _, _ in self.flip() }
        tick(0)
    }

    private func flip() {
        isLit.toggle()
        tap(.medium)
        Sounds.shared.play(.click)
        UIView.animate(withDuration: 0.15, delay: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
            self.rocker.center.y = self.isLit ? 30 : 66
            self.veil.alpha = self.isLit ? 0 : 0.86
            self.plate.alpha = self.isLit ? 1 : 0.4
            self.bar.alpha = self.isLit ? 1 : 0.6
        }
    }

    /// Nobody reads in the dark.
    override func help() {
        if !isLit { flip() }
        super.help()
    }

    private func touch(_ index: Int) {
        guard !caught.contains(index) else { return }
        let star = stars[index].grip
        guard !isLit, charge > 0.08 else {
            // A mere piece of plastic, or one that has given all its light
            star.shakeSideways(5)
            if !isLit { rocker.hop(8, 0.4) }
            return
        }
        caught.insert(index)
        tap()
        star.isUserInteractionEnabled = false
        UIView.animate(withDuration: 0.3, delay: 0, options: [.allowUserInteraction, .curveEaseIn]) {
            star.center = CGPoint(x: self.barLeft + self.barWidth * CGFloat(self.caught.count) * 0.32, y: self.barY)
            star.transform = .init(rotationAngle: 3).scaledBy(x: 0.2, y: 0.2)
            star.alpha = 0
        }
        after(0.28) { [unowned self] in
            if self.caught.count == 3 { self.bar.alpha = 1 }
            self.filled += 34
        }
    }

    override func tick(_ dt: Double) {
        charge = (charge + (isLit ? dt * 1.2 : -dt / 6)).clamped(0, 1)
        for (index, star) in stars.enumerated() {
            let shown = CGFloat(min(1, charge * 1.3))
            star.body.shape.fillColor = (isLit ? white.over(wall, 0.3) : glow).cgColor
            star.body.shape.strokeColor = (isLit ? white.over(wall, 0.6) : glow).cgColor
            star.body.alpha = isLit ? 1 : shown
            star.halo.alpha = isLit ? 0 : shown * CGFloat(0.26 + sin(time * 3 + Double(index) * 2) * 0.06)
        }
    }
}

/// There are those who squeeze the tube in its middle, and those who begin at the end.
final class Level95: Level {
    private let tube = Shape(), paste = Shape(), worm = Shape(), stripe = Shape(), ends = Shape()
    private let drawing = UIView()
    private static let parts = 36
    private var swell = [CGFloat](repeating: 1, count: parts)
    /// Where the finger landed along the tube and how far it went, from 0 to 1, and how much is out.
    private var from: CGFloat?, reached: CGFloat = 0, out: CGFloat = 0, isEmpty = false
    private var left: CGFloat { W * 0.131 }
    private var long: CGFloat { W * 0.56 }
    private var y: CGFloat { below + 12 }

    override func build() {
        drawing.isUserInteractionEnabled = false
        tube.shape.fillColor = paint.track.cgColor
        tube.shape.strokeColor = paint.ink.cgColor
        tube.shape.lineWidth = 4
        paste.shape.fillColor = paint.fill.cgColor
        ends.shape.fillColor = paint.mid.cgColor
        ends.shape.strokeColor = paint.ink.cgColor
        ends.shape.lineWidth = 4
        ends.draw { path in
            path.append(UIBezierPath(roundedRect: CGRect(x: self.left - 16, y: self.y - 54, width: 16, height: 108), cornerRadius: 3))
            path.append(UIBezierPath(roundedRect: CGRect(x: self.left + self.long, y: self.y - 30, width: 26, height: 60), cornerRadius: 4))
        }
        for (part, color, width) in [(worm, paint.fill, 30), (stripe, paint.onFill, 4)] as [(Shape, UIColor, CGFloat)] {
            part.shape.fillColor = nil
            part.shape.strokeColor = color.cgColor
            part.shape.lineWidth = width
        }
        for part in [worm, stripe, tube, paste, ends] { drawing.addSubview(part) }
        add(drawing, 0, 0)
        tick(0)
    }

    private func along(_ p: CGPoint) -> CGFloat { ((p.x - left) / long).clamped(0, 1) }

    override func down(_ p: CGPoint) {
        guard !isEmpty, abs(p.y - y) < 85, p.x > left - 60, p.x < left + long + 30 else { return }
        reached = along(p)
        if reached < 0.12 { reached = 0 }
        from = reached
        tap()
    }

    override func move(_ p: CGPoint) {
        guard from != nil, !isEmpty else { return }
        reached = max(reached, along(p))
    }

    override func up(_ p: CGPoint) {
        guard from != nil, !isEmpty else { return }
        from = nil
        shake(drawing)
    }

    override func tick(_ dt: Double) {
        if let from { out = max(0, reached - from) } else { out = max(0, out - CGFloat(dt) * 1.8) }
        let count = Level95.parts
        for index in 0..<count {
            let u = (CGFloat(index) + 0.5) / CGFloat(count)
            var goal: CGFloat = 1
            if let from {
                // What is behind the finger only goes and swells the end
                goal = u < from ? 1.08 + 0.24 * min(1, out * 4) : u < reached ? 0.12 : 1
                if abs(u - reached) < 0.05 { goal = 0.3 }
            } else if time.truncatingRemainder(dividingBy: 4) > 3.4 && u < 0.2 {
                goal = 1.12
            }
            swell[index] += (goal - swell[index]) * CGFloat(min(1, dt * 16))
        }
        draw(tube, 1)
        draw(paste, 0.72)
        squeeze()
        guard !isEmpty else { return }
        filled = Double(min(0.99, out) * 100)
        if out >= 0.95 {
            isEmpty = true
            tap(.medium)
            after(0.35) { [unowned self] in self.filled = 100 }
        }
    }

    private func draw(_ shape: Shape, _ share: CGFloat) {
        let count = Level95.parts
        let points = (0..<count).map { index -> CGPoint in
            let u = (CGFloat(index) + 0.5) / CGFloat(count)
            let high = 18 + 38 * min(1, u * 3.2) * (u > 0.93 ? 0.7 : 1)
            return CGPoint(x: left + u * long, y: high * swell[index] * share)
        }
        shape.draw { path in
            path.move(to: CGPoint(x: self.left, y: self.y - 16 * share))
            points.forEach { path.addLine(to: CGPoint(x: $0.x, y: self.y - $0.y)) }
            path.addLine(to: CGPoint(x: self.left + self.long, y: self.y - 26 * share))
            path.addLine(to: CGPoint(x: self.left + self.long, y: self.y + 26 * share))
            points.reversed().forEach { path.addLine(to: CGPoint(x: $0.x, y: self.y + $0.y)) }
            path.addLine(to: CGPoint(x: self.left, y: self.y + 16 * share))
            path.close()
        }
    }

    private func squeeze() {
        let start = left + long + 42, reach = W * 0.18 * out
        for part in [worm, stripe] {
            part.isHidden = out < 0.02
            part.draw { path in
                path.move(to: CGPoint(x: start, y: self.y))
                for step in 1...12 {
                    let turn = CGFloat(step)
                    path.addLine(to: CGPoint(x: start + turn / 12 * reach, y: self.y + sin(turn * 1.1) * 7 * min(1, turn / 3) * self.out))
                }
            }
        }
    }
}

/// The bar holds two: fill the glass of three with the one of five, two are left.
final class Level96: Level {
    private static let holds = [5, 3]
    private let tank = Grip(), stream = Shape(), spill = Shape()
    private var spilling: Double?
    private var halves: [UIView] = [], glasses: [Grip] = [], waters: [UIView] = []
    private var amounts = [5, 0], poured = 0
    private var picked: Int?, isBusy = false
    private var unit: CGFloat = 32, floor: CGFloat = 0
    private var line: CGFloat { (H * 0.35).rounded() }
    private var half: CGFloat { (barWidth - 6) / 2 }
    override var overflow: CGRect { CGRect(x: barLeft, y: line - 17, width: barWidth, height: 34) }

    override func build() {
        bar.isHidden = true
        number.font = Fonts.heavy(76)
        number.fit().at(W / 2, H * 0.14)
        let room = H - 28 - (line + 17) - 46
        unit = min(44, (room - 16) / 5)
        floor = H - 28 - (room - 16 - unit * 5) / 2
        tank.sized(barWidth, 60).named("tank")
        tank.isAccessibilityElement = true
        for index in 0..<2 {
            let part = UIView(frame: CGRect(x: CGFloat(index) * (half + 6), y: 13, width: half, height: 34)), full = UIView()
            part.backgroundColor = paint.track
            part.layer.cornerRadius = 17
            part.layer.maskedCorners = index == 0 ? [.layerMinXMinYCorner, .layerMinXMaxYCorner] : [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
            part.clipsToBounds = true
            part.isUserInteractionEnabled = false
            full.backgroundColor = paint.fill
            full.frame = CGRect(x: 0, y: 0, width: 0, height: 34)
            part.addSubview(full)
            tank.addSubview(part)
            halves.append(full)
        }
        add(tank, W / 2, line)
        tank.onMove = { _, _ in }
        tank.onEnd = { [unowned self] _, _, _ in
            if let picked = self.picked { self.pour(picked, nil) } else if !self.isBusy { self.tank.beat(1.02) }
        }
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.lineWidth = 9
        stream.isHidden = true
        // What is too much runs off both ends
        spill.shape.strokeColor = paint.fill.cgColor
        spill.shape.fillColor = nil
        spill.shape.lineWidth = 12
        spill.draw { path in
            for side in [-1, 1] as [CGFloat] {
                let end = self.W / 2 + side * (self.barWidth / 2 - 4)
                path.move(to: CGPoint(x: end, y: self.line))
                path.addQuadCurve(to: CGPoint(x: end + side * 14, y: self.line + 26), controlPoint: CGPoint(x: end + side * 14, y: self.line))
                path.addLine(to: CGPoint(x: end + side * 14, y: self.H + 20))
            }
        }
        spill.isHidden = true
        add(spill, 0, 0)
        for index in 0..<2 { glass(index) }
        add(stream, 0, 0)
        show()
    }

    private func home(_ index: Int) -> CGPoint { CGPoint(x: W / 2 + (index == 0 ? -110 : 110), y: floor - high(index) / 2) }
    private func high(_ index: Int) -> CGFloat { unit * CGFloat(Level96.holds[index]) + 16 }

    private func glass(_ index: Int) {
        let high = high(index), holds = Level96.holds[index]
        let glass = Grip().sized(104, high).named("glass\(holds)"), water = UIView(), edge = Shape(stroke: paint.ink, width: 5), marks = Shape(stroke: paint.mid, width: 3)
        // A thin gap keeps the water apart from the glass where both have one colour
        water.backgroundColor = paint.fill
        water.layer.cornerRadius = 9
        water.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        water.isUserInteractionEnabled = false
        water.frame = CGRect(x: 7, y: high - 7, width: 90, height: 0)
        edge.draw { path in
            path.move(to: CGPoint(x: 1, y: 0))
            path.addLine(to: CGPoint(x: 1, y: high - 15))
            path.addQuadCurve(to: CGPoint(x: 15, y: high - 1), controlPoint: CGPoint(x: 1, y: high - 1))
            path.addLine(to: CGPoint(x: 89, y: high - 1))
            path.addQuadCurve(to: CGPoint(x: 103, y: high - 15), controlPoint: CGPoint(x: 103, y: high - 1))
            path.addLine(to: CGPoint(x: 103, y: 0))
        }
        marks.draw { path in
            for mark in 1...holds {
                let y = high - 7 - self.unit * CGFloat(mark) + 1.5
                path.move(to: CGPoint(x: 12, y: y))
                path.addLine(to: CGPoint(x: 36, y: y))
            }
        }
        for part in [water, marks, edge] as [UIView] { glass.addSubview(part) }
        glass.isAccessibilityElement = true
        glass.accessibilityLabel = String(holds)
        glasses.append(glass)
        waters.append(water)
        add(glass, home(index).x, home(index).y)
        glass.onStart = { [unowned self, unowned glass] _ in self.bringSubviewToFront(glass) }
        glass.onMove = { [unowned self, unowned glass] centre, _ in
            guard !self.isBusy, centre.distance(to: self.home(index)) > 6 else { return }
            if self.picked != nil { self.pick(nil) }
            glass.center = centre
        }
        glass.onEnd = { [unowned self] centre, _, moved in
            guard !self.isBusy else { self.goBack(index); return }
            if moved { self.drop(index, centre) } else { self.touch(index) }
        }
    }

    private func drop(_ index: Int, _ centre: CGPoint) {
        let other = 1 - index
        if abs(centre.x - home(other).x) < 90 && centre.y > line + 45 {
            pour(index, other)
        } else if centre.y - high(index) / 2 < line + 34 {
            pour(index, nil)
        } else {
            goBack(index)
        }
    }

    private func touch(_ index: Int) {
        if let from = picked, from != index { pour(from, index); return }
        if picked == index { pick(nil) } else if amounts[index] > 0 { pick(index) } else { glasses[index].hop(8, 0.3) }
    }

    /// Lifted, it waits for where to go.
    private func pick(_ index: Int?) {
        picked = index
        UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) {
            for (each, glass) in self.glasses.enumerated() { glass.transform = each == index ? .init(translationX: 0, y: -16) : .identity }
        }
    }

    private func goBack(_ index: Int) {
        UIView.animate(withDuration: 0.2, delay: 0, options: [.allowUserInteraction, .curveEaseOut]) {
            self.glasses[index].transform = .identity
            self.glasses[index].center = self.home(index)
        }
    }

    /// Into the other glass, or into the bar when there is none.
    private func pour(_ index: Int, _ other: Int?) {
        guard !isBusy else { return }
        pick(nil)
        let glass = glasses[index]
        let given = other.map { min(amounts[index], Level96.holds[$0] - amounts[$0]) } ?? amounts[index]
        guard given > 0 else {
            goBack(index)
            shake(amounts[index] == 0 ? glass : glasses[other ?? index])
            return
        }
        isBusy = true
        // Tipped so that its lip is over what it fills
        let x = other.map { home($0).x } ?? glass.center.x.clamped(W * 0.3, W * 0.7), side: CGFloat = x >= home(index).x ? 1 : -1
        let top = other.map { floor - high($0) } ?? line - 17, bottom = other == nil ? line : floor - 12
        let lip = CGPoint(x: x - side * 18, y: top - 20), turn: CGFloat = 1.1, long = high(index) / 2
        let centre = CGPoint(x: lip.x - side * (52 * cos(turn) + long * sin(turn)), y: lip.y - 52 * sin(turn) + long * cos(turn))
        bringSubviewToFront(glass)
        bringSubviewToFront(stream)
        UIView.animate(withDuration: 0.2, delay: 0, options: .curveEaseOut) {
            glass.transform = .init(rotationAngle: side * turn)
            glass.center = centre
        }
        stream.draw { path in
            path.move(to: lip)
            path.addQuadCurve(to: CGPoint(x: x, y: bottom), controlPoint: CGPoint(x: x, y: lip.y))
        }
        after(0.2) { [unowned self] in
            self.stream.isHidden = false
            self.amounts[index] -= given
            if let other { self.amounts[other] += given } else { self.poured = given }
            Sounds.shared.play(.drop)
            self.show()
        }
        after(0.55) { [unowned self] in
            self.stream.isHidden = true
            self.goBack(index)
            if other != nil { self.isBusy = false } else { self.judge() }
        }
    }

    private func judge() {
        if poured == 2 { filled = 100; return }
        shake(tank)
        spilling = 0
        after(0.6) { [unowned self] in
            self.spilling = nil
            self.spill.isHidden = true
            self.amounts = [5, 0]
            self.poured = 0
            self.isBusy = false
            self.show()
        }
    }

    override func tick(_ dt: Double) {
        guard let long = spilling else { return }
        spilling = long + dt
        spill.isHidden = false
        spill.alpha = CGFloat(min(1, long * 8))
    }

    private func show() {
        UIView.animate(withDuration: time == 0 ? 0 : 0.3, delay: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
            for (index, water) in self.waters.enumerated() {
                let deep = self.unit * CGFloat(self.amounts[index])
                water.frame = CGRect(x: 7, y: self.high(index) - 7 - deep, width: 90, height: deep)
            }
            for (index, full) in self.halves.enumerated() { full.frame.size.width = self.half * CGFloat((self.poured - index).clamped(0, 1)) }
        }
    }
}

/// The button of the first level, still stuck where it was pressed: pull it out, then press it again.
final class Level98: Level {
    private let house = UIView(), side = UIView(), face = UIView(), grip = Grip(), arrow = Shape()
    /// How far out it is, and how far it is shown to be.
    private var lift: CGFloat = 0, shown: CGFloat = 0
    private var isOut = false, wasOut = false, from: CGFloat = 0, tries = 0
    private static let out: CGFloat = 30
    private var base: CGFloat { below + 30 }

    override func build() {
        house.sized(136, 94)
        house.backgroundColor = paint.track
        house.layer.borderColor = paint.mid.cgColor
        house.layer.borderWidth = 4
        house.layer.cornerRadius = 30
        house.isUserInteractionEnabled = false
        add(house, W / 2, base)
        for part in [side, face] {
            part.isUserInteractionEnabled = false
            part.sized(104, 64)
            part.layer.cornerRadius = 20
            addSubview(part)
        }
        side.backgroundColor = paint.fill.over(paint.ground, 0.5)
        side.layer.borderColor = paint.ground.cgColor
        side.layer.borderWidth = 2
        let plus = Text("+", Fonts.heavy(20), paint.onFill).fit()
        face.addSubview(plus)
        plus.at(52, 32)
        arrow.shape.strokeColor = paint.ink.cgColor
        arrow.shape.fillColor = nil
        arrow.shape.lineWidth = 6
        arrow.draw { path in
            path.move(to: CGPoint(x: -15, y: 7))
            path.addLine(to: CGPoint(x: 0, y: -7))
            path.addLine(to: CGPoint(x: 15, y: 7))
        }
        arrow.alpha = 0
        add(arrow, W / 2, base - 70)
        idle(arrow) { .init(translationX: 0, y: CGFloat(sin($0 * 5)) * 5) }
        grip.sized(136, 94).named("key")
        grip.isAccessibilityElement = true
        grip.accessibilityLabel = "+"
        addSubview(grip)
        grip.onStart = { [unowned self] finger in
            self.wasOut = self.isOut
            self.from = finger.y
            if self.isOut { self.lift = 14 }
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in
            if self.wasOut { self.lift = abs(finger.y - self.from) > 60 ? Level98.out : 14; return }
            guard !self.isOut else { return }
            self.lift = ((self.from - finger.y) * 0.7).clamped(0, Level98.out)
            if self.lift > 25 { self.comeOut() }
        }
        grip.onEnd = { [unowned self] _, _, _ in self.release() }
        lay()
    }

    private func comeOut() {
        isOut = true
        lift = Level98.out
        tap(.medium)
        Sounds.shared.play(.click)
        UIView.animate(withDuration: 0.2) { self.arrow.alpha = 0 }
    }

    private func release() {
        if wasOut {
            // Slid away from it, the finger changed its mind
            guard lift < Level98.out else { return }
            isOut = false
            lift = 0
            tries = 0
            filled += 50
        } else if !isOut {
            if lift < 8 {
                shake(house)
                tries += 1
                if tries > 2 { UIView.animate(withDuration: 0.5, delay: 0, options: .allowUserInteraction) { self.arrow.alpha = 0.85 } }
            }
            lift = 0
        }
    }

    override func tick(_ dt: Double) {
        shown += (lift - shown) * CGFloat(min(1, dt * 26))
        lay()
    }

    private func lay() {
        // It starts now and then, as if trying to come out
        let beat = time.truncatingRemainder(dividingBy: 3.5) - 3.2
        let start = !isOut && !grip.isHeld && beat > 0 ? CGFloat(sin(beat / 0.3 * .pi)) * 6 : 0
        let up = shown + start, low = base + 6
        face.at(W / 2, low - up)
        grip.at(W / 2, low - up)
        side.sized(104, 64 + up).at(W / 2, low - up / 2)
        face.backgroundColor = paint.fill.over(paint.track, 0.55 + 0.45 * min(1, up / Level98.out))
    }
}
