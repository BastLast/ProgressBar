import UIKit

/// The bar is not small, it is far away, and it will not come: it gives a little and springs back. The player goes to
/// it, by pulling the road towards oneself, stroke after stroke, until the bar is as wide as the dashes.
final class Level82: Level {
    /// How far the bar is at first, the unit being the distance from the eye to the dashed outline: what lies twice as
    /// far is seen twice as small.
    private static let far: CGFloat = 18
    /// Above this size, the road stays under the finger.
    private static let steady: CGFloat = 0.35
    private static let fastest: CGFloat = 4
    private static let sight: CGFloat = 26, trees = 38

    private let far = UIView(), grip = Grip(), slot = Shape()
    private lazy var marks = Shape(fill: paint.mid)
    private lazy var woods = Shape(fill: paint.mid)
    /// How far the player went along the road, and how fast.
    private var way: CGFloat = 0, speed: CGFloat = 0, last: CGFloat = 0
    /// Where the finger last was on the road, and for how long it left it alone.
    private var held: CGFloat?, alone: CGFloat = 0
    /// Where the finger took the bar, and how much the bar gives.
    private var taken = CGPoint.zero, pull = CGPoint.zero
    private var isHere = false
    private var horizon: CGFloat { (H * 0.325).rounded() }
    private var near: CGFloat { H - 50 }
    private var half: CGFloat { barWidth / 2 + 16 }
    /// The size of what is cut by the bottom of the screen.
    private var nearest: CGFloat { (H - horizon) / (near - horizon) }
    /// The size of the bar, 1 being its real one.
    private var size: CGFloat { 1 / (Level82.far - way) }
    override var overflow: CGRect { far.frame }

    /// Where is what lies on the ground, by its size and how far aside it is.
    private func spot(_ size: CGFloat, _ side: CGFloat) -> CGPoint { CGPoint(x: W / 2 + side * size, y: horizon + (near - horizon) * size) }

    override func build() {
        bar.isHidden = true
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        let road = Shape(fill: paint.track), sky = Shape(stroke: paint.mid, width: 3)
        road.draw { path in
            path.move(to: CGPoint(x: self.W / 2 - 4, y: self.horizon))
            path.addLine(to: CGPoint(x: self.W / 2 + 4, y: self.horizon))
            path.addLine(to: self.spot(1.5, self.half))
            path.addLine(to: self.spot(1.5, -self.half))
            path.close()
        }
        sky.draw { path in
            path.move(to: CGPoint(x: -10, y: self.horizon))
            path.addLine(to: CGPoint(x: self.W + 10, y: self.horizon))
        }
        for part in [road, marks, sky, woods] { add(part, 0, 0) }
        slot.shape.fillColor = nil
        slot.shape.strokeColor = paint.ink.cgColor
        slot.shape.lineWidth = 3
        slot.shape.lineDashPattern = [5, 9]
        slot.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -self.barWidth / 2, y: -13.5, width: self.barWidth, height: 27), cornerRadius: 13.5)) }
        add(slot, W / 2, near)
        far.backgroundColor = paint.fill
        far.isUserInteractionEnabled = false
        // A thin blank all around, against the marks of the road
        far.layer.borderColor = paint.track.cgColor
        addSubview(far)
        grip.named("far")
        grip.isAccessibilityElement = true
        lay()
        addSubview(grip)
        grip.onStart = { [unowned self] in self.taken = $0 }
        grip.onMove = { [unowned self] _, finger in self.pull = CGPoint(x: self.give(finger.x - self.taken.x), y: self.give(finger.y - self.taken.y)) }
        grip.onEnd = { [unowned self] _, _, moved in if moved && !self.isHere { self.shake(self.far) } }
    }

    /// However hard it is pulled, the bar only gives so much.
    private func give(_ pulled: CGFloat) -> CGFloat { 16 * (1 - exp(-abs(pulled) / 50)) * (pulled < 0 ? -1 : 1) }

    /// How far is the road under the finger, for it to stay there while it is pulled. By the horizon, where a hair is a
    /// mile, it does not follow as fast.
    private func distance(_ finger: CGFloat) -> CGFloat {
        let size = (finger - horizon) / (near - horizon), steady = Level82.steady
        return size > steady ? 1 / size : (2 - size / steady) / steady
    }

    override func down(_ p: CGPoint) { if p.y > horizon { held = p.y } }

    override func move(_ p: CGPoint) {
        guard let from = held, !isHere else { return }
        way = (way + distance(from) - distance(p.y)).clamped(0, Level82.far - 1)
        held = p.y
    }

    override func up(_ p: CGPoint) { held = nil }

    override func tick(_ dt: Double) {
        let dt = CGFloat(dt)
        if isHere {
            way += (Level82.far - 1 - way) * min(1, dt * 18)
        } else if held != nil {
            alone = 0
            speed += (((way - last) / max(dt, 0.001)).clamped(-Level82.fastest, Level82.fastest) - speed) * min(1, dt * 18)
        } else {
            // It keeps rolling a little; left alone for long, it slowly rolls back
            alone += dt
            speed += ((alone > 5 ? -0.4 : 0) - speed) * min(1, dt * 3.5)
            way = (way + speed * dt).clamped(0, Level82.far - 1)
        }
        last = way
        if !grip.isHeld || isHere {
            pull.x -= pull.x * min(1, dt * 14)
            pull.y -= pull.y * min(1, dt * 14)
        }
        lay()
        filled = min(0.99, Double(way / (Level82.far - 1))) * 100
        if size > 0.96 && !isHere {
            isHere = true
            tap(.medium)
            after(0.3) { [unowned self] in self.filled = 100 }
        }
    }

    private func lay() {
        let high = 5 + 22 * size, middle = spot(size, 0), wide = max(40, barWidth * size)
        far.layer.borderWidth = 3
        far.sized(wide + 6, high + 6).at(middle.x + pull.x, middle.y + pull.y)
        far.layer.cornerRadius = high / 2 + 3
        grip.sized(wide + 56, 60).at(middle.x, middle.y)
        marks.draw(drawMarks)
        woods.draw { path in for tree in 0...Level82.trees { self.draw(tree, path) } }
    }

    /// Marks as long as one another, that slide by.
    private func drawMarks(_ path: UIBezierPath) {
        var away = 0.3 - way.truncatingRemainder(dividingBy: 1)
        while away < Level82.sight {
            defer { away += 1 }
            let end = away + 0.4
            guard end > 0, 1 / end < nearest else { continue }
            let close = away > 1 / nearest ? 1 / away : nearest
            path.move(to: spot(1 / end, -8))
            path.addLine(to: spot(1 / end, 8))
            path.addLine(to: spot(close, 8))
            path.addLine(to: spot(close, -8))
            path.close()
        }
    }

    /// Trees on both sides, no two at the same distance.
    private func draw(_ tree: Int, _ path: UIBezierPath) {
        let away = CGFloat(Level82.trees - tree) * 1.1 + 0.75 - way
        guard away > 0.45, away < Level82.sight else { return }
        let foot = spot(1 / away, (tree % 2 == 0 ? -1 : 1) * (half + 40 + CGFloat(tree * 37 % 60)))
        let high = CGFloat(66 + tree * 53 % 40) / away, trunk = 9 / away
        path.append(UIBezierPath(rect: CGRect(x: foot.x - trunk / 2, y: foot.y - high, width: trunk, height: high)))
        path.append(UIBezierPath(ovalIn: CGRect(x: foot.x - high * 0.3, y: foot.y - high * 1.5, width: high * 0.6, height: high * 1.05)))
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

/// An unlock pattern, and the greasy trace left on the glass by who drew it before. As on a real screen, it is only
/// seen when the light catches it: the phone has to be tilted a little, any way, from how it was held when the level
/// opened. Where nothing can be felt, as on a Mac, the light passes by itself.
final class Level93: Level {
    /// Each point next to the one before, so that no finger brushes another on its way.
    private static let patterns = [
        [0, 1, 2, 4, 6, 7], [2, 1, 0, 3, 4, 5], [0, 4, 8, 7, 6, 3], [6, 3, 0, 1, 4, 8], [1, 3, 4, 5, 7, 6],
        [2, 5, 4, 3, 6, 7], [3, 0, 4, 8, 5, 2], [7, 4, 1, 0, 3, 6], [5, 2, 4, 6, 3, 0], [0, 3, 4, 1, 2, 5]
    ]
    /// For the tests, which cannot see the trace.
    let pattern = Level93.patterns.randomElement()!
    private lazy var smear = Smear(paint, pattern.map(spot))
    private let grid = UIView(), mine = Shape()
    private var dots: [UIView] = [], drawn: [Int] = [], last: CGPoint?, isOpen = false
    /// Where the sky is for the phone, then where it was when the level opened, and the seconds since then.
    private var sky: SIMD3<Double>?, start: SIMD3<Double>?, awake = 0.0
    /// How far the phone is tilted from there, in degrees.
    private var tilt = 0.0
    /// How much of the light the mark sends back, from 0 to 1.
    var gleam: Double { smear.gleam }
    private var gap: CGFloat { min(130, H * 0.2625) }

    func spot(_ index: Int) -> CGPoint {
        CGPoint(x: W / 2 - 20 + CGFloat(index % 3 - 1) * gap, y: H * 0.45 + CGFloat(index / 3 - 1) * gap)
    }

    override func build() {
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        bar.center.y = H * 0.9
        add(smear.sized(W, H), W / 2, H / 2)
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
    }

    override var usesMotion: Bool { true }

    override func moved(_ motion: Motion, _ dt: Double) { sky = motion.held }

    /// Held another way, perhaps, after a pause.
    override func woke(after nap: TimeInterval) { sky = nil; start = nil; awake = 0 }

    override func tick(_ dt: Double) {
        awake += dt
        if let sky {
            // It is given an instant to be held still
            let held = awake > 0.4 ? start ?? sky : sky
            start = held
            let cosine = (sky * held).sum() / max(0.001, ((sky * sky).sum() * (held * held).sum()).squareRoot())
            tilt += (acos(cosine.clamped(-1, 1)) * 180 / .pi - tilt) * min(1, dt * 12)
        } else {
            tilt = (awake.truncatingRemainder(dividingBy: 5) - 2) * 18
        }
        smear.tilt = tilt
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
        if drawn.count > 1 { shake(grid) }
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

/// A tube of toothpaste, its cap still on: nothing comes out until it is pulled away, or unscrewed with two taps. Then
/// there are those who squeeze the tube in its middle, and those who begin at the end.
final class Level95: Level {
    private let tube = Shape(), paste = Shape(), worm = Shape(), stripe = Shape(), ends = Shape()
    private let drawing = UIView()
    private static let parts = 36
    private var swell = [CGFloat](repeating: 1, count: parts)
    /// Where the finger landed along the tube and how far it went, from 0 to 1, and how much is out.
    private var from: CGFloat?, reached: CGFloat = 0, out: CGFloat = 0, isEmpty = false
    /// On the neck, then in the hand or falling, then on the floor.
    private enum Stopper { case on, off, down }
    private var cap = Stopper.on
    private let lid = UIView(), ridges = Shape(), grip = Grip()
    /// Where the middle of its open side is, seen from its place on the neck, how it leans, and how fast it falls.
    private var away = CGPoint.zero, lean: CGFloat = 0, fall: CGFloat = 0
    /// How far it is unscrewed, one tap being enough to loosen it, and how hard the paste pushes on it, from 0 to 1.
    private var turn: CGFloat = 0, isLoose = false, push: CGFloat = 0
    private var taken = CGPoint.zero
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
            path.append(UIBezierPath(roundedRect: CGRect(x: self.left + self.long, y: self.y - 20, width: 26, height: 40), cornerRadius: 4))
        }
        for (part, color, width) in [(worm, paint.fill, 30), (stripe, paint.onFill, 4)] as [(Shape, UIColor, CGFloat)] {
            part.shape.fillColor = nil
            part.shape.strokeColor = color.cgColor
            part.shape.lineWidth = width
        }
        for part in [worm, stripe, tube, paste, ends] { drawing.addSubview(part) }
        add(drawing, 0, 0)
        buildCap()
        tick(0)
    }

    /// Wide where it is open, with ridges all around. Its middle is that of its open side.
    private func buildCap() {
        let body = Shape(fill: paint.ink, stroke: paint.ink, width: 6), blank = Shape(stroke: paint.ground, width: 12)
        for part in [blank, body] {
            part.draw { path in
                path.move(to: CGPoint(x: 3, y: -35))
                for (x, y) in [(14, -35), (59, -27), (59, 27), (14, 35), (3, 35)] as [(CGFloat, CGFloat)] { path.addLine(to: CGPoint(x: x, y: y)) }
                path.close()
            }
        }
        ridges.shape.strokeColor = paint.ground.cgColor
        ridges.shape.lineWidth = 2.5
        for part in [blank, body, ridges] { lid.addSubview(part) }
        lid.isUserInteractionEnabled = false
        add(lid, 0, 0)
        grip.named("cap")
        add(grip.sized(106, 144), left + long + 49, y)
        grip.onStart = { [unowned self] in self.taken = $0 }
        grip.onMove = { [unowned self] _, finger in self.pull(finger - self.taken) }
        grip.onEnd = { [unowned self] _, _, _ in
            defer { self.grip.isUserInteractionEnabled = self.cap == .on }
            // Let go before it came off: a mere tap turns it, and the second one is enough
            guard self.cap == .on, hypot(self.away.x, self.away.y) <= 3 else { return }
            if self.isLoose { self.uncap() } else { Sounds.shared.play(.click); self.tap() }
            self.isLoose = true
        }
    }

    /// The cap holds a little, then comes with the finger.
    private func pull(_ by: CGPoint) {
        if cap == .on && max(by.x, abs(by.y)) > 30 { uncap() }
        away = cap == .on ? CGPoint(x: max(0, by.x) * 0.3, y: by.y * 0.1) : CGPoint(x: max(12, by.x), y: by.y)
    }

    private func uncap() {
        cap = .off
        Sounds.shared.play(.click)
        tap()
    }

    /// Once off, it falls beside the tube and stands there on its open side.
    private func moveCap(_ dt: CGFloat) {
        turn += ((isLoose || cap != .on ? 1 : 0) - turn) * min(1, dt * 10)
        if cap == .on && !grip.isHeld {
            away.x -= away.x * min(1, dt * 12)
            away.y -= away.y * min(1, dt * 12)
        } else if cap == .off && !grip.isHeld {
            let floor = H - 8 - y
            fall += 1500 * dt
            away.x += (away.x.clamped(70, barLeft + barWidth - left - long - 40) - away.x) * min(1, dt * 9)
            away.y = min(floor, away.y + fall * dt)
            lean += (-.pi / 2 - lean) * min(1, dt * 11)
            if away.y == floor && lean < -1.55 { cap = .down; lean = -.pi / 2 }
        }
        // It trembles when the paste pushes, and once unscrewed it lets a little of the neck be seen
        let tremble = sin(CGFloat(time) * 75) * push * 3.5
        lid.at(left + long + away.x + turn * 7 + push * 3, y + away.y + tremble)
        lid.transform = CGAffineTransform(rotationAngle: lean + tremble * 0.014)
        ridges.draw { path in
            // They slide when it turns
            for ridge in -4...4 {
                let round = (CGFloat(ridge) + self.turn * 0.5) * 0.42
                guard abs(round) < 1.5 else { continue }
                path.move(to: CGPoint(x: 18, y: sin(round) * 32))
                path.addLine(to: CGPoint(x: 56, y: sin(round) * 25))
            }
            path.move(to: CGPoint(x: 10, y: -33))
            path.addLine(to: CGPoint(x: 10, y: 33))
        }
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
        let pressed = max(0, reached - (from ?? reached))
        push += ((cap == .on ? pressed : 0) - push) * CGFloat(min(1, dt * 14))
        moveCap(CGFloat(dt))
        if cap == .on { out = 0 } else if from != nil { out = pressed } else { out = max(0, out - CGFloat(dt) * 1.8) }
        let count = Level95.parts
        for index in 0..<count {
            let u = (CGFloat(index) + 0.5) / CGFloat(count)
            var goal: CGFloat = 1
            if let from {
                // What is behind the finger only goes and swells the end
                goal = u < from ? 1.08 + 0.24 * min(1, out * 4) : u < reached ? 0.12 : 1
                if abs(u - reached) < 0.05 { goal = 0.3 }
                // Under the cap, the paste comes back behind the finger, and swells what is ahead
                if cap == .on { goal = abs(u - reached) < 0.07 ? 0.45 : 1 + 0.35 * push }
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
