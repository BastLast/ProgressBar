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

/// The bar itself glows in the dark: it keeps the light it is given, and shows it only once the lamp is off. The lamp
/// slides along a rail and lights a fifth of the bar; its chain is pulled, or touched, to switch it. It is taken all along
/// the bar, then switched off. The glow lasts far more than a quiet stroll of the lamp: too late, the lamp comes back on and
/// lights again what has faded.
final class Level94: Level {
    /// The rail and the bar, from where the bar of the other levels is; then the mouth of the lamp.
    static let rail: CGFloat = -16, low: CGFloat = 132, mouth: CGFloat = 38
    private static let half: CGFloat = 27, thick: CGFloat = 10, chainAt: CGFloat = 17, chainLong: CGFloat = 26
    /// The share of the bar that is lit at once, and where the lamp first hangs, to the left.
    private static let wide: CGFloat = 0.2, start: CGFloat = 0.46
    private static let pieces = 96
    /// How long the light takes to be stored, and how long it is given back; under `faded`, a piece is out.
    private static let charging = 0.2, lasting = 13.0, faded = 1.0
    /// What counts as the whole bar, and the seconds it is looked at.
    private static let nearly = 0.95, enjoying = 0.9, dimming = 0.4
    /// How far a finger goes before it slides or pulls, and how far the chain is pulled.
    private static let slop: CGFloat = 9, pulled: CGFloat = 26

    private let room = UIView(), beam = Shape(), shadow = UIView(), track = UIView(), plastic = Stripe()
    private let trolley = UIView(), hanging = UIView(), rod = UIView(), shade = Shape(), bulb = UIView(), chain = UIView(), cord = UIView(), bead = UIView()
    private let grip = Slider()
    private let halos: [(view: Stripe, wider: CGFloat, strength: CGFloat)] = [(38, 0.04), (30, 0.05), (23, 0.06), (16, 0.08), (10, 0.1), (5, 0.14), (0, 1)].map { (Stripe(), $0.0, $0.1) }

    private(set) var isLit = true
    /// How bright the room is, from 0 to 1. It never changes fast, however the chain is pulled: nothing flashes.
    private var light: CGFloat = 1
    /// Along the rail, from the middle of the bar: where the lamp is, and where the finger wants it.
    private(set) var lamp: CGFloat = 0
    private var goal: CGFloat = 0, speed: CGFloat = 0
    /// How far the lamp and its chain hang from upright, to the right, and how fast that changes.
    private var tilt: CGFloat = 0, tilting: CGFloat = 0, swing: CGFloat = 0, swinging: CGFloat = 0
    /// The seconds each piece of the bar still glows, from its left end; and for how long the whole of it was enjoyed.
    private var left = [Double](repeating: 0, count: pieces), enjoyed = 0.0

    private enum Hold { case none, taken, slides, pulls }
    private var hold = Hold.none, from = CGPoint.zero, grabbed: CGFloat = 0, pull: CGFloat = 0

    /// The wall is lit or dark in any look; the light and the darkness are those of the theme.
    private lazy var isInkDark = paint.ink.light < paint.ground.light
    private lazy var night = isInkDark ? paint.ink : paint.ground
    private lazy var white = isInkDark ? paint.onFill : paint.ink
    private lazy var glow = isInkDark ? paint.ground : paint.fill
    private lazy var wall = paint.ink.over(paint.ground, isInkDark ? 0.2 : 0.24)
    private lazy var ray = isInkDark ? white.over(paint.ground, 0.3) : paint.ink.over(paint.ground, 0.46)

    private var reach: CGFloat { barWidth / 2 }
    /// The farthest the lamp goes: its light then reaches a little beyond the end of the bar.
    private var farthest: CGFloat { reach * (1 - Level94.wide * 0.7) }
    /// Where the light falls on the bar, the lamp hanging as it does.
    private var spot: CGFloat { lamp + tan(tilt) * (Level94.low - Level94.rail) }

    override func build() {
        room.frame = bounds
        room.isUserInteractionEnabled = false
        insertSubview(room, at: 0)
        // There has to be room for the lamp between the number and the bar: what overflows starts from there too
        let y = barY + Level94.low, thick = Level94.thick
        bar.center.y = y
        bar.isHidden = true
        for view in [shadow, track, trolley, hanging, rod, bulb, chain, cord, bead] { view.isUserInteractionEnabled = false }
        add(beam, 0, 0)
        shadow.layer.cornerRadius = thick
        add(shadow.sized(barWidth, thick * 2), W / 2 + 5, y + 9)
        add(plastic.sized(barWidth, thick * 2), W / 2, y).inset = 0
        for halo in halos {
            add(halo.view.sized(barWidth + halo.wider * 2, (thick + halo.wider) * 2), W / 2, y).inset = halo.wider
        }
        track.layer.cornerRadius = 2.5
        // As long as the lamp goes
        add(track.sized(farthest * 2 + 65, 5), W / 2, barY + Level94.rail)
        trolley.layer.cornerRadius = 6
        add(trolley.sized(26, 12), W / 2, barY + Level94.rail)
        hang()
        grip.sized(148, Level94.low - Level94.rail + 80).named("lamp")
        grip.accessibilityLabel = text("scene94")
        // It says what the drawing shows, and more: once is enough
        subviews.first { $0.accessibilityLabel == text("scene94") && $0 !== grip }?.isAccessibilityElement = false
        grip.onStart = { [unowned self] in self.take($0) }
        grip.onMove = { [unowned self] _, finger in self.drag(finger) }
        grip.onEnd = { [unowned self] _, _, _ in self.leave() }
        grip.onSwitch = { [unowned self] in self.flip() }
        grip.onStep = { [unowned self] in self.slide(to: self.goal + $0 * self.farthest / 3) }
        add(grip, W / 2, barY + (Level94.low + Level94.rail) / 2)
        goal = -reach * Level94.start
        lamp = goal
        shine(1, spot)
        lay()
    }

    /// The lamp turns around the rail, and its chain around the edge of the lamp.
    private func hang() {
        let long = Level94.mouth - Level94.rail, half = Level94.half
        add(hanging, W / 2, barY + Level94.rail)
        rod.frame = CGRect(x: -2, y: 0, width: 4, height: long - 28)
        bulb.frame = CGRect(x: -11, y: long - 11, width: 22, height: 22)
        bulb.layer.cornerRadius = 11
        shade.shape.lineWidth = 4
        shade.draw { path in
            path.move(to: CGPoint(x: -9, y: long - 32))
            for p in [CGPoint(x: 9, y: long - 32), CGPoint(x: half, y: long), CGPoint(x: -half, y: long)] { path.addLine(to: p) }
            path.close()
        }
        chain.at(Level94.chainAt, long)
        cord.frame = CGRect(x: -1.25, y: 0, width: 2.5, height: Level94.chainLong)
        bead.frame = CGRect(x: -6.5, y: Level94.chainLong - 1.5, width: 13, height: 13)
        bead.layer.cornerRadius = 6.5
        [cord, bead].forEach(chain.addSubview)
        [rod, bulb, shade, chain].forEach(hanging.addSubview)
    }

    // MARK: The hand

    private func take(_ finger: CGPoint) {
        from = finger
        hold = .taken
    }

    private func drag(_ finger: CGPoint) {
        let across = finger.x - from.x, down = finger.y - from.y
        if hold == .taken && hypot(across, down) > Level94.slop {
            hold = down > abs(across) ? .pulls : .slides
            grabbed = finger.x - lamp
        }
        if hold == .slides { slide(to: finger.x - grabbed) }
        if hold == .pulls {
            pull = min(down, Level94.pulled)
            if down > Level94.pulled {
                hold = .none
                flip()
            }
        }
    }

    private func leave() {
        if hold == .taken && from.y < barY + Level94.low - 24 {
            pull = Level94.pulled
            flip()
        }
        hold = .none
    }

    /// Touched elsewhere, the lamp shivers: that is what moves here.
    override func down(_ p: CGPoint) { swinging += 1.6 }

    private func slide(to x: CGFloat) { goal = x.clamped(-farthest, farthest) }

    private func flip() {
        guard !isWon else { return }
        isLit.toggle()
        swinging += 2
        tap()
        Sounds.shared.play(.click)
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification: .announcement, argument: state) }
    }

    // MARK: The light

    override func tick(_ dt: Double) {
        let before = lamp, lightBefore = spot
        lamp += (goal - lamp) * min(1, 20 * CGFloat(dt))
        sway(lamp - before, CGFloat(dt))
        light = (light + CGFloat((isLit ? dt : -dt) / Level94.dimming)).clamped(0, 1)
        if hold != .pulls { pull -= pull * min(1, 12 * CGFloat(dt)) }
        for piece in left.indices { left[piece] = max(0, left[piece] - dt) }
        if isLit {
            // All the way between two frames, however fast the hand
            let lightAfter = spot, steps = max(1, Int((abs(lightAfter - lightBefore) / 6).rounded(.up)))
            for step in 1...steps { shine(dt / Double(steps), lightBefore + (lightAfter - lightBefore) * CGFloat(step) / CGFloat(steps)) }
        }
        lay()
        fill(dt)
    }

    private func shine(_ seconds: Double, _ at: CGFloat) {
        for piece in left.indices {
            let middle = reach * (2 * (CGFloat(piece) + 0.5) / CGFloat(Level94.pieces) - 1)
            if abs(middle - at) < reach * Level94.wide { left[piece] = min(Level94.lasting, left[piece] + seconds * Level94.lasting / Level94.charging) }
        }
    }

    private func sway(_ moved: CGFloat, _ dt: CGFloat) {
        let now = moved / max(dt, 0.001), push = (now - speed).clamped(-900, 900)
        speed = now
        tilting -= push * 0.0011
        swinging -= push * 0.002
        // In small steps, for the slow frames
        for _ in 0..<4 {
            let part = dt / 4
            tilting += (-46 * tilt - 4.5 * tilting + 1.1 * CGFloat(sin(time * 1.9))) * part
            tilt = (tilt + tilting * part).clamped(-0.2, 0.2)
            swinging += (-90 * swing - 3 * swinging + 9 * CGFloat(sin(time * 2.7))) * part
            swing = (swing + swinging * part).clamped(-0.7, 0.7)
        }
    }

    /// The share of the bar that still glows.
    private var glowing: Double { Double(left.filter { $0 > Level94.faded }.count) / Double(Level94.pieces) }

    /// What the dark shows; the light shows an empty bar.
    private func fill(_ dt: Double) {
        let share = isLit || light > 0.5 ? 0 : glowing
        enjoyed = share >= Level94.nearly || (enjoyed > 0 && !isLit) ? enjoyed + dt : 0
        let now = enjoyed > Level94.enjoying ? 100 : min(99, (share * 100).rounded())
        if now != filled { filled = now }
    }

    /// From 0 to 1, how brightly a piece of the bar glows. It is seen to go out when it no longer counts.
    private func glow(of piece: Int) -> CGFloat {
        let seconds = left[piece], faded = Level94.faded
        let own = ((seconds - faded / 2) / faded).clamped(0, 1) * (0.45 + 0.55 * seconds / Level94.lasting)
        return CGFloat(max(own, min(1, enjoyed / Level94.enjoying * 1.6)))
    }

    private func mix(_ from: UIColor, _ to: UIColor, _ share: CGFloat) -> UIColor { to.over(from, share) }
    /// A colour of the dark room, and what it is in the lit one.
    private func lit(_ dark: UIColor, _ bright: UIColor) -> UIColor { mix(dark, bright, light) }

    private func lay() {
        let middle = W / 2, y = barY + Level94.low, light = self.light
        room.backgroundColor = lit(night, wall)
        number.textColor = lit(mix(night, white, 0.13), paint.ink)
        // It stops at the bar, which takes it all
        let mouth = middle + lamp + sin(tilt) * (Level94.mouth - Level94.rail), wide = reach * Level94.wide, spot = self.spot
        beam.draw { path in
            path.move(to: CGPoint(x: mouth - Level94.half, y: self.barY + Level94.mouth))
            for p in [CGPoint(x: mouth + Level94.half, y: self.barY + Level94.mouth), CGPoint(x: middle + spot + wide, y: y - Level94.thick), CGPoint(x: middle + spot - wide, y: y - Level94.thick)] { path.addLine(to: p) }
            path.close()
        }
        beam.shape.fillColor = ray.withAlphaComponent(light).cgColor
        shadow.backgroundColor = mix(wall, night, 0.35).withAlphaComponent(light)
        // Pale and empty, whatever light it holds
        let off = lit(mix(night, white, 0.13), mix(wall, white, 0.16)), on = lit(off, mix(ray, white, 0.5))
        let start = ((spot - wide + reach) / barWidth).clamped(0, 1), end = ((spot + wide + reach) / barWidth).clamped(0, 1)
        plastic.show([off, off, on, on, off, off], [0, start, start, end, end, 1])
        let shown = (1 - light) * (1 - light), glows = left.indices.map { glow(of: $0) * shown }
        for halo in halos {
            halo.view.isHidden = shown == 0
            guard shown > 0 else { continue }
            // As far beyond what glows as above it
            let far = Int((halo.wider / barWidth * CGFloat(glows.count)).rounded())
            halo.view.show(glows.indices.map { piece in
                let around = glows[max(0, piece - far)...min(glows.count - 1, piece + far)]
                return glow.withAlphaComponent(around.reduce(0, +) / CGFloat(around.count) * halo.strength)
            })
        }
        let metal = lit(mix(night, white, 0.24), night)
        track.backgroundColor = lit(mix(night, white, 0.14), mix(wall, night, 0.55))
        for view in [trolley, rod, cord, bead] { view.backgroundColor = metal }
        shade.shape.fillColor = metal.cgColor
        shade.shape.strokeColor = metal.cgColor
        bulb.backgroundColor = lit(mix(night, white, 0.3), white)
        trolley.center.x = middle + lamp
        hanging.center.x = middle + lamp
        hanging.transform = CGAffineTransform(rotationAngle: -tilt)
        chain.transform = CGAffineTransform(rotationAngle: -swing)
        cord.frame.size.height = Level94.chainLong + pull * 0.7
        bead.frame.origin.y = Level94.chainLong + pull * 0.7 - 1.5
        grip.center.x = middle + lamp
        grip.accessibilityValue = state
        recolour()
    }

    /// What is written on the wall has to be read in the dark too, where the ink may be as dark as the room.
    private func recolour() {
        guard isInkDark else { return }
        let ink = lit(paint.ground, paint.ink), ground = lit(paint.ink, paint.ground)
        func wear(_ view: UIView) {
            if let words = view as? Text {
                words.textColor = words.superview?.backgroundColor == nil ? ink : ground
            } else if let sign = view as? UIImageView {
                if sign.image?.renderingMode != .alwaysTemplate { sign.image = sign.image?.withRenderingMode(.alwaysTemplate) }
                sign.tintColor = ink
            } else if view.backgroundColor != nil {
                view.backgroundColor = ink
            }
            view.subviews.forEach(wear)
        }
        for view in subviews where view === helpSign || view === clues || view is BackSign { wear(view) }
    }

    /// For who hears the screen.
    private var state: String {
        isLit ? String(format: text("scene94_on"), Int(((goal / farthest + 1) * 50).rounded())) : String(format: text("scene94_off"), Int(glowing * 100))
    }

    /// As long as the bar, in colours that follow one another.
    private final class Stripe: UIView {
        override class var layerClass: AnyClass { CAGradientLayer.self }
        /// How much it goes beyond each end of the bar.
        var inset: CGFloat = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) { nil }

        func show(_ colours: [UIColor], _ places: [CGFloat]? = nil) {
            guard let layer = layer as? CAGradientLayer, bounds.width > 0 else { return }
            layer.cornerRadius = bounds.height / 2
            layer.startPoint = CGPoint(x: inset / bounds.width, y: 0.5)
            layer.endPoint = CGPoint(x: 1 - inset / bounds.width, y: 0.5)
            layer.colors = colours.map(\.cgColor)
            layer.locations = places?.map { NSNumber(value: Double($0)) }
        }
    }

    /// The lamp under the finger, or a slider that can be switched for who does not see it.
    private final class Slider: Grip {
        var onStep: ((CGFloat) -> Void)?, onSwitch: (() -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isAccessibilityElement = true
            accessibilityTraits = .adjustable
        }

        required init?(coder: NSCoder) { nil }

        override func accessibilityIncrement() { onStep?(1) }
        override func accessibilityDecrement() { onStep?(-1) }
        override func accessibilityActivate() -> Bool { onSwitch?(); return true }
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

/// A bar of 5 that holds 3, an empty glass of 5 and a full glass of 3. The bar is poured as the glasses are: into the
/// big one, topped up with the small one, then back. The small one into the bar is one part too many: it overflows, and
/// all is as it was. Drag what is to be poured, or touch it, then what it goes into.
final class Level96: Level {
    /// A part of water, as wide and as high in the glasses as in the bar.
    private static let wide: CGFloat = 96, part: CGFloat = 30
    /// What a glass has above its last mark, and from the water to the middle of the outline.
    private static let brim: CGFloat = 8, edge: CGFloat = 6.5
    /// From the middle to each glass, and the bottom of their water, from the middle of the bar.
    private static let apart: CGFloat = 262, floor: CGFloat = 195
    /// How high above a glass another one is poured, and how far the bar leans.
    private static let lip: CGFloat = 16, tubeTilt: CGFloat = 10
    private static let lifting: CGFloat = 0.32, falling: CGFloat = 0.13, spillingTime: CGFloat = 1.1, nodding: CGFloat = 0.35
    private static let spills: [CGFloat] = [-184, -138, -94, 77, 123, 167]
    private static let tube = 0, big = 1, small = 2

    /// What holds water: its place is its middle, and a part of water has the same size in all of them.
    private final class Vessel: UIView {
        let size: Int, start: Int, wide: CGFloat, high: CGFloat, home: CGPoint
        let water = Shape(), outline = Shape()
        var place: CGPoint, before: CGPoint, tilt: CGFloat = 0
        /// What it holds, and what is seen of it, a little late.
        var held: Int, shown: CGFloat
        /// Its water, stirred when it moves: how it leans, how fast that changes, and how much it ripples.
        var lean: CGFloat = 0, sway: CGFloat = 0, ripple: CGFloat = 0, speed: CGFloat = 0
        /// From 0 to 1, whether it is taken or aimed at; and the seconds left to nod.
        var taken: CGFloat = 0, nod: CGFloat = 0
        var rim: CGFloat { home.y - high / 2 }

        init(_ size: Int, _ start: Int, wide: CGFloat, high: CGFloat, home: CGPoint) {
            self.size = size
            self.start = start
            self.wide = wide
            self.high = high
            self.home = home
            place = home
            before = home
            held = start
            shown = CGFloat(start)
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { nil }
    }

    private struct Pour {
        let from: Int, to: Int, amount: Int
        var age: CGFloat = 0
        /// To the right, or to the left.
        var way: CGFloat { from == Level96.big || to == Level96.small ? 1 : -1 }
        var seconds: CGFloat { 0.25 + 0.11 * CGFloat(amount) }
        /// What has left, and what has fallen where it goes.
        var gone: CGFloat { ((age - Level96.lifting) / seconds).clamped(0, 1) * CGFloat(amount) }
        var arrived: CGFloat { ((age - Level96.lifting - Level96.falling) / seconds).clamped(0, 1) * CGFloat(amount) }
        var isRunning: Bool { age > Level96.lifting }
        var isOver: Bool { age > Level96.lifting + seconds + Level96.falling }
    }

    private struct Drop { var place: CGPoint, speed: CGPoint, size: CGFloat, floor: CGFloat }

    private let vessels = [
        Vessel(5, 3, wide: 5 * Level96.wide, high: Level96.part, home: .zero),
        Level96.glass(5, 0, x: -Level96.apart),
        Level96.glass(3, 3, x: Level96.apart)
    ]
    private static func glass(_ size: Int, _ start: Int, x: CGFloat) -> Vessel {
        let high = CGFloat(size) * part + brim
        return Vessel(size, start, wide: wide, high: high, home: CGPoint(x: x, y: floor - high / 2))
    }
    private var tube: Vessel { vessels[Level96.tube] }
    /// Everything is drawn from the middle of the bar.
    private let stage = UIView(), stream = Shape(), holes = Shape(), spill = Shape(), splashes = Shape()
    private var grips: [Grip] = []
    private var chosen: Int?, dragged: Int?, aimed: Int?, moved = false
    private var from = CGPoint.zero, finger = CGPoint.zero
    private var pour: Pour?, drops: [Drop] = [], nextDrop: CGFloat = 0
    /// From 0 to 1, how far the water of the bar has run to its right end.
    private var slide: CGFloat = 0
    /// Seconds since the bar began to overflow.
    private var spilling: CGFloat = 0
    override var overflow: CGRect {
        let long = tube.wide / 2 + Level96.edge, thick = Level96.part / 2 + Level96.edge
        return CGRect(x: W / 2 - long, y: barY - thick, width: long * 2, height: thick * 2)
    }

    override func build() {
        let edge = Level96.edge, floor = Level96.floor
        bar.isHidden = true
        // The number stands between the glasses, and leaves room above the bar to pour into it
        number.center.y = barY + floor + edge - number.font.ascender + number.bounds.height / 2
        stage.isUserInteractionEnabled = false
        add(stage, W / 2, barY)
        let shelf = Shape(stroke: paint.ink.over(paint.ground, 0.6), width: 4)
        shelf.draw { path in
            path.move(to: CGPoint(x: -Level96.apart - 74, y: floor + edge + 4.5))
            path.addLine(to: CGPoint(x: Level96.apart + 74, y: floor + edge + 4.5))
        }
        stage.addSubview(shelf)
        vessels.forEach(fit)
        holes.shape.fillColor = paint.ground.cgColor
        spill.shape.fillColor = paint.fill.cgColor
        splashes.shape.fillColor = paint.fill.cgColor
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.fillColor = nil
        for part in [holes, spill, stream, splashes] {
            part.layer.zPosition = 2
            stage.addSubview(part)
        }
        // What the finger lands on, with room around
        grip(Level96.tube, "tank", CGRect(x: -tube.wide / 2 - 40, y: -60, width: tube.wide + 80, height: 94))
        for (index, name) in [(Level96.big, "glass5"), (Level96.small, "glass3")] {
            grip(index, name, CGRect(x: vessels[index].home.x - 98, y: 34, width: 196, height: H - barY - 34))
        }
        tell()
        lay()
    }

    /// The parts of a vessel that never change.
    private func fit(_ vessel: Vessel) {
        let edge = Level96.edge, part = Level96.part, half = vessel.wide / 2, high = vessel.high / 2, isTube = vessel === tube
        let ground = Shape(fill: paint.ground), track = Shape(fill: isTube ? paint.track : nil), marks = Shape(stroke: paint.ink, width: 3.5), gaps = Shape(stroke: paint.ground, width: 9)
        let inside = CAShapeLayer(), inner = UIBezierPath(), outer = UIBezierPath()
        if isTube {
            // By this path, whose ends are true half circles
            inner.append(UIBezierPath(cgPath: CGPath(roundedRect: CGRect(x: -half, y: -high, width: half * 2, height: high * 2), cornerWidth: high, cornerHeight: high, transform: nil)))
            outer.append(UIBezierPath(cgPath: CGPath(roundedRect: CGRect(x: -half - edge, y: -high - edge, width: (half + edge) * 2, height: (high + edge) * 2), cornerWidth: high + edge, cornerHeight: high + edge, transform: nil)))
        } else {
            cup(inner, half, high, 9)
            cup(outer, half + edge, high, 15, under: edge)
        }
        inside.path = inner.cgPath
        track.shape.path = inner.cgPath
        ground.shape.path = outer.cgPath
        vessel.outline.shape.path = outer.cgPath
        vessel.outline.shape.strokeColor = paint.ink.cgColor
        vessel.outline.shape.fillColor = nil
        vessel.water.shape.fillColor = paint.fill.cgColor
        vessel.water.layer.mask = inside
        for shape in [gaps, marks] {
            shape.draw { path in
                for mark in 1...(isTube ? vessel.size - 1 : vessel.size) {
                    if isTube {
                        let x = -half + CGFloat(mark) * Level96.wide
                        path.move(to: CGPoint(x: x, y: -high - edge))
                        path.addLine(to: CGPoint(x: x, y: -high + 11))
                    } else {
                        let y = high - CGFloat(mark) * part
                        path.move(to: CGPoint(x: -half - edge, y: y))
                        path.addLine(to: CGPoint(x: -half + 20, y: y))
                    }
                }
            }
        }
        for one in [ground, track, vessel.water, gaps, marks, vessel.outline] { vessel.addSubview(one) }
        stage.addSubview(vessel)
    }

    /// The shape of a glass, open at the top.
    private func cup(_ path: UIBezierPath, _ half: CGFloat, _ high: CGFloat, _ round: CGFloat, under: CGFloat = 0) {
        let low = high + under
        path.move(to: CGPoint(x: -half, y: -high))
        path.addLine(to: CGPoint(x: -half, y: low - round))
        path.addQuadCurve(to: CGPoint(x: -half + round, y: low), controlPoint: CGPoint(x: -half, y: low))
        path.addLine(to: CGPoint(x: half - round, y: low))
        path.addQuadCurve(to: CGPoint(x: half, y: low - round), controlPoint: CGPoint(x: half, y: low))
        path.addLine(to: CGPoint(x: half, y: -high))
    }

    /// Fills the real bar, and says what each holds for who cannot see it.
    private func tell() {
        for (grip, vessel) in zip(grips, vessels) { grip.accessibilityValue = "\(vessel.held)/\(vessel.size)" }
        filled = Double(tube.held) * 100 / Double(tube.size)
    }

    // MARK: The finger

    private func grip(_ index: Int, _ name: String, _ area: CGRect) {
        let grip = Grip().sized(area.width, area.height).named(name)
        grip.isAccessibilityElement = true
        if index == Level96.tube { grip.accessibilityLabel = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String }
        grips.append(grip)
        add(grip, W / 2 + area.midX, barY + area.midY)
        let place = { [unowned self] (finger: CGPoint) in CGPoint(x: finger.x - self.W / 2, y: finger.y - self.barY) }
        grip.onStart = { [unowned self] finger in
            guard self.pour == nil, self.spilling == 0, self.dragged == nil else { return }
            self.dragged = index
            self.moved = false
            self.from = place(finger)
            self.finger = self.from
        }
        grip.onMove = { [unowned self] _, finger in
            guard self.dragged == index else { return }
            self.finger = place(finger)
            if !self.moved && self.finger.distance(to: self.from) > 14 && self.vessels[index].held > 0 {
                self.moved = true
                self.chosen = nil
            }
            self.aimed = self.moved ? self.aim(index) : nil
        }
        grip.onEnd = { [unowned self] _, _, _ in
            guard self.dragged == index else { return }
            let to = self.moved ? self.aim(index) : nil
            self.dragged = nil
            self.aimed = nil
            if let to { self.pour(index, to) } else if !self.moved { self.choose(index) }
        }
    }

    /// What would be filled if the finger let go there.
    private func aim(_ source: Int) -> Int? {
        let isTube = source == Level96.tube
        let glass = [Level96.big, Level96.small].first { $0 != source && abs(finger.x - vessels[$0].home.x) < (finger.y > 34 ? 120 : 62) }
        if let glass, finger.y > (isTube ? 28 : -25) { return glass }
        return !isTube && (finger.y < 40 || vessels[source].place.y - vessels[source].high / 2 < -8) ? Level96.tube : nil
    }

    private func choose(_ what: Int) {
        let first = chosen
        chosen = nil
        if let first {
            if first != what { pour(first, what) }
        } else if vessels[what].held > 0 {
            chosen = what
        } else {
            vessels[what].nod = Level96.nodding
        }
    }

    private func pour(_ source: Int, _ to: Int) {
        let amount = to == Level96.tube ? vessels[source].held : min(vessels[source].held, vessels[to].size - vessels[to].held)
        guard amount > 0 else { vessels[to].nod = Level96.nodding; return }
        pour = Pour(from: source, to: to, amount: amount)
        Sounds.shared.play(.drop)
    }

    // MARK: Time

    override func tick(_ dt: Double) {
        let seconds = CGFloat(dt)
        if pour != nil { flow(seconds) }
        for (index, vessel) in vessels.enumerated() {
            if pour?.from != index { rest(index, vessel, seconds) }
            stir(index, vessel, seconds)
        }
        if pour?.from != Level96.tube { slide = near(slide, 0, 9, seconds) }
        if spilling > 0 {
            spilling += seconds
            if spilling > Level96.spillingTime && pour == nil {
                spilling = 0
                vessels.forEach { $0.held = $0.start }
                tell()
            }
        } else if pour == nil {
            vessels.forEach { $0.shown = near($0.shown, CGFloat($0.held), 9, seconds) }
        }
        for index in drops.indices {
            drops[index].speed.y += 760 * seconds
            drops[index].place.x += drops[index].speed.x * seconds
            drops[index].place.y += drops[index].speed.y * seconds
        }
        drops.removeAll { $0.speed.y > 0 && $0.place.y > $0.floor }
        lay()
        // Once the last drop is seen in the bar
        if pour == nil && spilling == 0 && tube.held == tube.size { tell() }
    }

    /// Goes towards a goal, faster when it is far.
    private func near(_ value: CGFloat, _ goal: CGFloat, _ speed: CGFloat, _ seconds: CGFloat) -> CGFloat { value + (goal - value) * min(1, speed * seconds) }

    /// Goes back to its place, or follows the finger.
    private func rest(_ index: Int, _ vessel: Vessel, _ seconds: CGFloat) {
        let isTube = index == Level96.tube, isTaken = chosen == index || dragged == index
        vessel.taken = near(vessel.taken, isTaken || aimed == index ? 1 : 0, 18, seconds)
        vessel.nod = max(0, vessel.nod - seconds)
        var to = CGPoint(x: vessel.home.x, y: vessel.home.y - (isTaken ? 11 : 0)), tilt: CGFloat = 0
        if dragged == index && moved {
            let far = finger - from
            guard isTube else {
                vessel.place = vessel.home + far
                vessel.tilt = near(vessel.tilt, 0, 14, seconds)
                return
            }
            // Too long to be carried about: it comes a little, and leans over the glass it is taken to
            to.x += (far.x * 0.3).clamped(-26, 26)
            to.y += (far.y * 0.3).clamped(-40, 0)
            tilt = aimed.map { vessels[$0].home.x < 0 ? -4 : 4 } ?? (far.x / 90).clamped(-2, 2)
        }
        // From one glass to the other, the bar makes room
        if let pour, isTube, pour.to != index { to.y = min(to.y, vessels[pour.to].rim - Level96.lip - Level96.wide - 44) }
        vessel.place = CGPoint(x: near(vessel.place.x, to.x, 13, seconds), y: near(vessel.place.y, to.y, 13, seconds))
        vessel.tilt = near(vessel.tilt, tilt, 13, seconds)
    }

    /// Water lags behind what carries it, then swings until it is still.
    private func stir(_ index: Int, _ vessel: Vessel, _ seconds: CGFloat) {
        guard seconds > 0 else { return }
        let speed = (vessel.place.x - vessel.before.x) / seconds, push = (speed - vessel.speed).clamped(-600, 600), lift = abs(vessel.place.y - vessel.before.y)
        vessel.speed = speed
        vessel.before = vessel.place
        vessel.sway += push * 0.006 - (vessel.lean * 170 + vessel.sway * 4.5) * seconds
        vessel.lean = (vessel.lean + vessel.sway * seconds).clamped(-0.3, 0.3)
        if let pour, pour.to == index, pour.isRunning {
            vessel.ripple = near(vessel.ripple, 3, 12, seconds)
        } else {
            vessel.ripple = min(3.2, vessel.ripple * exp(-2.2 * seconds) + abs(push) * 0.0012 + lift * 0.03)
        }
    }

    private func flow(_ seconds: CGFloat) {
        guard var pour else { return }
        let source = vessels[pour.from], target = vessels[pour.to], way = pour.way, half = tube.wide / 2
        source.taken = near(source.taken, 1, 18, seconds)
        if source === tube {
            // Its low end comes above the glass
            let low = turned(way * half, 0, way * Level96.tubeTilt)
            source.tilt = near(source.tilt, way * Level96.tubeTilt, 10, seconds)
            source.place.x = near(source.place.x, target.home.x - way * 14 - low.x, 12, seconds)
            source.place.y = near(source.place.y, min(target.rim - 34, 40) - low.y, 12, seconds)
            slide = near(slide, way > 0 ? 1 : 0, 13, seconds)
        } else {
            // Its lip comes above what it fills, and it leans more and more as it empties
            source.tilt = near(source.tilt, way * max(80, lipAngle(source) + 6), 13, seconds)
            let lip = turned(way * source.wide / 2, -source.high / 2, source.tilt)
            // Along the bar, it follows the end of the water
            let along = target === tube ? (-half + tube.shown * Level96.wide - 8).clamped(-half + 14, half - 14) : target.home.x
            source.place.x = near(source.place.x, along - way * 12 - lip.x, 18, seconds)
            source.place.y = near(source.place.y, (target === tube ? -54 : target.rim - Level96.lip) - lip.y, 15, seconds)
        }
        let gone = pour.gone, arrived = pour.arrived
        pour.age += seconds
        source.shown -= pour.gone - gone
        target.shown += pour.arrived - arrived
        self.pour = pour
        if pour.arrived > 0 && pour.arrived < CGFloat(pour.amount) { splash(pour, seconds) }
        if target === tube && spilling == 0 && target.shown > CGFloat(target.size) + 0.02 {
            spilling = 0.001
            shake()
        }
        if pour.isOver {
            source.held -= pour.amount
            target.held += pour.amount
            self.pour = nil
            if spilling == 0 && tube.held < tube.size { tell() }
        }
    }

    /// Where the water falls: in the middle of a glass, or just beyond the lip that is above the bar.
    private func landing(_ pour: Pour) -> CGFloat {
        guard pour.to == Level96.tube else { return vessels[pour.to].home.x }
        let source = vessels[pour.from], lip = source.place.x + turned(pour.way * source.wide / 2, -source.high / 2, source.tilt).x
        return (lip + pour.way * 12).clamped(-tube.wide / 2 + 14, tube.wide / 2 - 14)
    }

    private func splash(_ pour: Pour, _ seconds: CGFloat) {
        nextDrop -= seconds
        guard nextDrop <= 0 else { return }
        nextDrop = 0.035
        let y = pour.to == Level96.tube ? -Level96.part / 2 - 6 : surface(pour.to)
        drops.append(Drop(place: CGPoint(x: landing(pour), y: y - 2), speed: CGPoint(x: .random(in: -75...75), y: .random(in: -160 ... -70)), size: .random(in: 1.8...3.6), floor: y))
    }

    private func surface(_ index: Int) -> CGFloat { Level96.floor - vessels[index].shown * Level96.part }

    /// How far a glass leans for its water to reach its lip.
    private func lipAngle(_ glass: Vessel) -> CGFloat {
        let water = max(0.01, glass.shown) * Level96.part * Level96.wide, all = glass.wide * glass.high
        return atan(water > all / 2 ? 2 * (all - water) / (glass.wide * glass.wide) : glass.high * glass.high / (2 * water)) * 180 / .pi
    }

    /// From the middle of a leaning glass down to its water, which keeps its volume.
    private func level(_ glass: Vessel) -> CGFloat {
        let angle = glass.tilt * .pi / 180, across = glass.wide * abs(sin(angle)), along = glass.high * abs(cos(angle))
        let water = glass.shown.clamped(0, CGFloat(glass.size)) * Level96.part * Level96.wide, all = glass.wide * glass.high
        let corner = min(across, along), width = all / max(across, along), inCorner = corner * width / 2, deep: CGFloat
        if water < inCorner {
            deep = sqrt(2 * water * corner / width)
        } else if water > all - inCorner {
            deep = across + along - sqrt(2 * (all - water) * corner / width)
        } else {
            deep = corner + (water - inCorner) / width
        }
        return (across + along) / 2 - deep
    }

    private func turned(_ x: CGFloat, _ y: CGFloat, _ degrees: CGFloat) -> CGPoint { CGPoint(x: x, y: y).applying(.init(rotationAngle: degrees * .pi / 180)) }

    // MARK: What is seen

    private func lay() {
        let front = pour?.from ?? dragged, now = CGFloat(time)
        for (index, vessel) in vessels.enumerated() {
            let nod = vessel.nod / Level96.nodding
            let shaken = vessel === tube && spilling > 0 ? sin(spilling * 45) * max(0, 0.6 - spilling) * 14 : 0
            vessel.center = CGPoint(x: vessel.place.x + shaken, y: vessel.place.y - abs(sin(nod * 2 * .pi)) * 9 * nod)
            vessel.transform = .init(rotationAngle: vessel.tilt * .pi / 180)
            vessel.layer.zPosition = index == front ? 1 : 0
            vessel.outline.shape.lineWidth = 5 + 4 * vessel.taken
            vessel.water.isHidden = vessel.shown <= 0.02
            vessel.water.draw { vessel === tube ? water($0, now) : sea($0, vessel, now) }
        }
        let opened = UIBezierPath()
        pourOut(opened, now)
        overflow(opened)
        holes.shape.path = opened.cgPath
        splashes.draw { path in
            for drop in drops { path.append(UIBezierPath(ovalIn: CGRect(x: drop.place.x - drop.size, y: drop.place.y - drop.size, width: drop.size * 2, height: drop.size * 2))) }
        }
    }

    /// Level whatever the glass does, but for its waves.
    private func sea(_ path: UIBezierPath, _ glass: Vessel, _ now: CGFloat) {
        let level = level(glass)
        path.move(to: CGPoint(x: -200, y: 200))
        for x in stride(from: CGFloat(-200), through: 200, by: 8) { path.addLine(to: CGPoint(x: x, y: level + glass.lean * x + glass.ripple * sin(x * 0.09 + now * 11))) }
        path.addLine(to: CGPoint(x: 200, y: 200))
        path.close()
        path.apply(.init(rotationAngle: -glass.tilt * .pi / 180))
    }

    /// That of the bar: its end stands straight at rest, and lies down as the bar leans, for the water to stay level.
    private func water(_ path: UIBezierPath, _ now: CGFloat) {
        let half = tube.wide / 2, amount = min(tube.shown, CGFloat(tube.size)) * Level96.wide
        let left = -half + slide * (tube.wide - amount), lying = min(abs(tube.tilt) / Level96.tubeTilt, 1) * 5.6, end = end(amount, lying)
        let heights = (0...6).map { Level96.part / 2 * (CGFloat($0) / 3 - 1) }
        for y in heights {
            let wave = tube.lean * y + tube.ripple * sin(y * 0.3 + now * 11) * 0.8
            let x = amount > tube.wide - 2 ? half + 1 : max(left - 1, left + wave + (tube.tilt < 0 ? end + lying * y : amount)), p = CGPoint(x: x, y: y)
            if path.isEmpty { path.move(to: p) } else { path.addLine(to: p) }
        }
        for y in heights.reversed() {
            let x = slide > 0.01 && tube.tilt > 0 ? min(half + 1, left + amount - end - lying * y) : left - 1
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.close()
    }

    /// How far the water goes from the low end, half way up the bar: near either end, it only fills a corner.
    private func end(_ amount: CGFloat, _ lying: CGFloat) -> CGFloat {
        let corner = lying * Level96.part / 2, rest = tube.wide - amount
        if amount < corner { return sqrt(2 * lying * amount * Level96.part) - corner }
        if rest < corner { return tube.wide - sqrt(2 * lying * rest * Level96.part) + corner }
        return amount
    }

    /// From the lip of the glass, or out of the end of the bar: it opens the outline where it goes through.
    private func pourOut(_ opened: UIBezierPath, _ now: CGFloat) {
        guard let pour, pour.isRunning else { stream.isHidden = true; return }
        let source = vessels[pour.from], way = pour.way, thick = Level96.part / 2, edge = Level96.edge, x = landing(pour)
        let lip = source.place + (source === tube ? turned(way * (tube.wide / 2 - 12), 3, source.tilt) : turned(way * (source.wide / 2 - 5), -source.high / 2 + 2, source.tilt))
        let end = pour.to == Level96.tube ? 8 : max(surface(pour.to) + 6, lip.y + 20)
        // Its head falls first, and its tail last
        let fallen = ((pour.age - Level96.lifting) / Level96.falling).clamped(0, 1), gone = ((pour.age - Level96.lifting - pour.seconds) / Level96.falling).clamped(0, 1)
        if source === tube {
            let hole = source.place + turned(way * (tube.wide / 2 + edge), 3, source.tilt)
            opened.append(UIBezierPath(ovalIn: CGRect(x: hole.x - 9, y: hole.y - 9, width: 18, height: 18)))
        } else if pour.to == Level96.tube && fallen > 0.8 {
            opened.append(UIBezierPath(rect: CGRect(x: x - 9, y: -thick - edge - 5, width: 18, height: edge + 5)))
        }
        stream.isHidden = false
        stream.shape.lineWidth = 9 + sin(now * 34)
        stream.draw { path in
            path.move(to: lip)
            path.addQuadCurve(to: CGPoint(x: x, y: lip.y + 22), controlPoint: CGPoint(x: x, y: lip.y))
            path.addLine(to: CGPoint(x: x, y: end))
        }
        stream.shape.strokeStart = gone * gone
        stream.shape.strokeEnd = fallen * fallen
    }

    /// What is too much runs over the side of the bar, on both sides of the number.
    private func overflow(_ opened: UIBezierPath) {
        spill.draw { path in
            guard spilling > 0 else { return }
            let top = Level96.part / 2, edge = Level96.edge, count = Level96.spills.count
            for drip in 0..<2 * count {
                let x = Level96.spills[drip % count] + CGFloat(drip / count) * 17
                let age = spilling - (CGFloat(drip) * 0.37).truncatingRemainder(dividingBy: 0.3) - CGFloat(drip / count) * 0.2
                guard age > 0 else { continue }
                let late = max(0, age - 0.11 - CGFloat(drip % 3) * 0.04), head = top + 700 * age * age, tail = top + 700 * late * late, wide = 6 + CGFloat(drip % 3) * 2
                if tail < top + edge { opened.append(UIBezierPath(rect: CGRect(x: x - 9, y: top, width: 18, height: min(head - top, edge + 5)))) }
                if tail < H - barY { path.append(UIBezierPath(roundedRect: CGRect(x: x - wide / 2, y: tail - wide / 2, width: wide, height: head - tail + wide), cornerRadius: wide / 2)) }
            }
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
