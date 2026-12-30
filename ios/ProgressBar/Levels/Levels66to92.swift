import simd
import UIKit

private func length(_ vector: SIMD3<Double>) -> Double { (vector * vector).sum().squareRoot() }

private extension UIView {
    /// Adds one line or one surface to a drawing, made at one size and shown at another.
    @discardableResult
    func piece(_ size: CGFloat = 1, fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0, _ build: (UIBezierPath) -> Void) -> Shape {
        let piece = Shape(fill: fill, stroke: stroke, width: width * size)
        piece.draw { build($0); $0.apply(.init(scaleX: size, y: size)) }
        addSubview(piece)
        return piece
    }
}

/// The phone is a die: show each of its six faces to the sky. A small phone with pips turns as the real one does;
/// beside it the same die is unfolded, and the face looking up fills there.
final class Level66: Level {
    private struct Side {
        let up, across: SIMD3<Double>
        let pips: Int
        /// Unfolded: the cell, what fills it as a glass with its own pips, and the frame of the one looking up.
        let cell = UIView(), full = UIView(), level = UIView(), frame = UIView()
        /// On the die.
        let face = UIView(), body = Shape(), edge = Shape(), dots = Shape()
        var stamped: Double?, lit = 0.0
        var down: SIMD3<Double> { cross(across, up) }
    }

    /// The screen, its right, its top, its back, its left, its bottom: opposite faces add up to seven, as on any die.
    private var sides = [
        Side(up: [0, 0, 1], across: [1, 0, 0], pips: 1), Side(up: [1, 0, 0], across: [0, 0, -1], pips: 5),
        Side(up: [0, 1, 0], across: [1, 0, 0], pips: 3), Side(up: [0, 0, -1], across: [-1, 0, 0], pips: 6),
        Side(up: [-1, 0, 0], across: [0, 0, 1], pips: 2), Side(up: [0, -1, 0], across: [1, 0, 0], pips: 4)
    ]
    private let die = UIView()
    private var size: CGFloat = 1, top: Int?, hold = 0.0, fold = 0.0, isWhole = false
    /// What the phone feels, smoothed, and where the sky is, seen from it.
    private var weight = SIMD3(0, 0.5, 0.87), sky = SIMD3(0, 0.5, 0.87)
    private var net: CGPoint { CGPoint(x: W / 2 + 72 * size, y: below) }
    override var usesMotion: Bool { true }

    override func build() {
        size = min(1.35, (H - barY) / 229)
        die.isUserInteractionEnabled = false
        for (index, side) in sides.enumerated() {
            let cell = CGRect(x: 0, y: 0, width: 54 * size, height: 54 * size)
            side.cell.sized(cell.width, cell.height)
            side.cell.isUserInteractionEnabled = false
            for (view, colour, pips) in [(side.cell, paint.track, paint.ink), (side.full, paint.fill, paint.onFill)] {
                view.backgroundColor = colour
                view.layer.cornerRadius = 10 * size
                let marks = view.piece(size, fill: pips) { path in
                    for pip in Level66.places(side.pips) { path.append(Level66.round(27 + pip.x * 14.5, 27 + pip.y * 14.5, 5)) }
                }
                marks.center = .zero
            }
            side.full.frame = cell
            side.level.backgroundColor = .black
            side.full.mask = side.level
            side.cell.addSubview(side.full)
            for (colour, width) in [(paint.ground, 9), (paint.ink, 4)] as [(UIColor, CGFloat)] {
                side.frame.piece(size, stroke: colour, width: width) { $0.append(UIBezierPath(roundedRect: CGRect(x: -4, y: -4, width: 62, height: 62), cornerRadius: 13)) }
            }
            side.cell.addSubview(side.frame)
            add(side.cell, net.x, net.y)
            side.body.shape.lineWidth = 4
            side.body.shape.lineJoin = .round
            side.edge.shape.fillColor = nil
            side.edge.shape.lineWidth = 2
            for part in [side.body, side.edge, side.dots] { side.face.addSubview(part) }
            die.addSubview(side.face)
            lay(index)
        }
        add(die, W / 2 - 141 * size, below)
        draw()
    }

    /// Where its pips are, from -1 to 1 across and down.
    private static func places(_ pips: Int) -> [CGPoint] {
        let corners = [(-1, -1), (1, 1), (-1, 1), (1, -1), (-1, 0), (1, 0)].map { CGPoint(x: $0.0, y: $0.1) }
        return Array(corners.prefix(pips / 2 * 2)) + (pips % 2 == 1 ? [.zero] : [])
    }

    private static func round(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> UIBezierPath {
        UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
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
        weight += (motion.held / long - weight) * min(1, dt * 12)
        // Turned right over, it goes through nothing: the last way is kept meanwhile
        if length(weight) > 0.1 { sky = normalize(weight) }
        guard !isWhole else { return }
        let now = sides.indices.first { dot(sides[$0].up, motion.held / long) > cos(($0 == top ? 36 : 30) * .pi / 180) }
        if now != top { top = now; hold = 0 }
        guard let top, sides[top].stamped == nil else { return }
        hold += dt
        if hold >= 0.4 { stamp(top) }
    }

    private func stamp(_ index: Int) {
        sides[index].stamped = time
        let count = sides.filter { $0.stamped != nil }.count
        sides[index].cell.beat(1.35, 0.3)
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
            let goal = sides[index].stamped != nil ? 1 : index == top ? hold / 0.4 : 0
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
        let thin = index == 0 ? 1 : max(0.02, abs(isBack ? cos(turn * 2) : flat)), side = sides[index], cell = side.cell
        let to = CGFloat(fold * fold), middle = CGPoint(x: net.x + (W / 2 - 141 * size - net.x) * to, y: net.y)
        cell.center = CGPoint(x: middle.x + way.x * far, y: middle.y + way.y * far)
        cell.transform = .init(scaleX: way.x == 0 ? 1 : thin, y: way.y == 0 ? 1 : thin)
        let isUp = index == top && !isWhole, high = 54 * size
        side.level.frame = CGRect(x: 0, y: high * CGFloat(1 - side.lit), width: high, height: high)
        side.frame.isHidden = !isUp
        side.frame.alpha = 0.8 + CGFloat(sin(time * 7)) * 0.2
        cell.layer.zPosition = isUp ? 1 : 0
        if fold == 1 { cell.isHidden = true }
    }

    /// The die, lying as the real phone does and seen from a little above. The way it is turned around is unknown, so
    /// that one of its corners always points to the eye: three faces are seen at any time.
    private func draw() {
        let corner = SIMD3(0.5, -0.62, 0.6), near = normalize(corner - sky * dot(corner, sky)), beside = cross(sky, near)
        /// From the middle of the phone to its face on this side, seen by the eye.
        func seen(_ way: SIMD3<Double>) -> CGPoint {
            let p = way * SIMD3(76, 44, 26) * Double(size)
            return CGPoint(x: dot(p, beside), y: dot(p, near) * 0.53 - dot(p, sky) * 0.848)
        }
        func half(_ way: SIMD3<Double>) -> CGFloat { CGFloat(length(way * SIMD3(76, 44, 26))) }
        for side in sides {
            side.face.isHidden = dot(side.up, sky) * 0.53 + dot(side.up, near) * 0.848 <= 0.01
            guard !side.face.isHidden else { continue }
            let wide = half(side.across), high = half(side.down), isDone = side.stamped != nil
            let across = seen(side.across), down = seen(side.down), middle = seen(side.up)
            /// Draws flat on a face seen askew.
            let askew = CGAffineTransform(a: across.x / wide, b: across.y / wide, c: down.x / high, d: down.y / high, tx: middle.x, ty: middle.y)
            let box = CGRect(x: -wide, y: -high, width: wide * 2, height: high * 2), pips = isDone ? paint.onFill : paint.ink
            // Those already won lie under the outline of the others, which stays whole
            side.face.layer.zPosition = isDone ? 0 : 1
            let light = isDone ? 0.72 + 0.28 * max(0, dot(side.up, sky)) : 0.12 + side.lit * 0.5
            side.body.shape.fillColor = paint.fill.over(paint.ground, CGFloat(light)).cgColor
            side.body.shape.strokeColor = (isDone ? paint.ground : paint.ink).cgColor
            side.body.draw { $0.append(UIBezierPath(rect: box)); $0.apply(askew) }
            if side.up.z == 1 {
                // The screen of the phone
                side.edge.shape.strokeColor = pips.withAlphaComponent(0.6).cgColor
                side.edge.draw { $0.append(UIBezierPath(roundedRect: box.insetBy(dx: 8, dy: 7), cornerRadius: 5)); $0.apply(askew) }
            }
            // They swell for an instant when their face is won
            let age = side.stamped.map { min(1, (time - $0) / 0.35) } ?? 1, radius = 5.8 * CGFloat(1 + sin(age * .pi) * 0.7)
            side.dots.shape.fillColor = pips.cgColor
            side.dots.draw { path in
                for pip in Level66.places(side.pips) { path.append(Level66.round(pip.x * min(wide * 0.5, 28), pip.y * high * 0.56, radius)) }
                path.apply(askew)
            }
        }
    }
}

/// The screen is a window on a room, and the button is stuck to its ceiling: raise the phone to see it.
final class Level74: Level {
    /// What slides with the phone, and where each thing is at the start.
    private var room: [(view: UIView, home: CGFloat, rise: CGFloat)] = []
    private let arrow = UIView()
    private var button: Key!
    private var start: Double?, angle = 0.0
    /// 1 when the button is higher, -1 for who already looks at the ceiling: it is on the floor then.
    private var way = 1.0
    /// How far the room has slid, and how far a finger drags it.
    private var slid = 0.0, pull: CGFloat = 0, from: CGFloat?
    private var isPressed = false, isSeen = false
    private var turned: Double { start.map { ((angle - $0) * way).clamped(-50, 50) } ?? 0 }
    override var usesMotion: Bool { true }

    override func build() {
        let rise: CGFloat = 600
        // Both begin just out of sight; the number and the bar are on the wall between them
        let ceiling = surface(max(260, barY + 20)), floor = surface(max(260, H - barY + 30)), rose = rose()
        floor.transform = .init(scaleX: 1, y: -1)
        insertSubview(ceiling.at(W / 2, barY), belowSubview: bar)
        insertSubview(floor.at(W / 2, barY), belowSubview: bar)
        insertSubview(rose, belowSubview: bar)
        button = key("+", "key") { [unowned self] in self.press() }
        room = [(number, number.center.y, 0), (bar, barY, 0), (ceiling, barY, 0), (floor, barY, 0), (rose, below, rise), (button, below, rise)]
        rose.at(W / 2, below - rise)
        add(button, W / 2, below - rise)

        // On the glass, while the room slides behind
        for (colour, width) in [(paint.ground, 17), (paint.ink, 8)] as [(UIColor, CGFloat)] {
            arrow.piece(stroke: colour, width: width) { path in
                path.move(to: CGPoint(x: -22, y: 12))
                path.addLine(to: CGPoint(x: 0, y: -10))
                path.addLine(to: CGPoint(x: 22, y: 12))
            }
        }
        arrow.isUserInteractionEnabled = false
        arrow.alpha = 0
        add(arrow, W / 2, below)
        idle(arrow) { [unowned self] t in
            .init(scaleX: 1, y: CGFloat(self.way)).translatedBy(x: 0, y: -CGFloat(abs(sin(t * 2.6))) * 14)
        }
    }

    /// The ink, laid that much over the ground.
    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    /// The ceiling, from its cornice so far above the bar; the floor is the same upside down.
    private func surface(_ cornice: CGFloat) -> UIView {
        let surface = UIView(), wide = W / 2 + 10, deep: CGFloat = 840
        surface.isUserInteractionEnabled = false
        func across(_ y: CGFloat, _ colour: UIColor, _ width: CGFloat) {
            surface.piece(stroke: colour, width: width) { $0.move(to: CGPoint(x: -wide, y: -y)); $0.addLine(to: CGPoint(x: wide, y: -y)) }
        }
        surface.piece(fill: shade(0.1)) { $0.append(UIBezierPath(rect: CGRect(x: -wide, y: -cornice - deep, width: wide * 2, height: deep))) }
        // Everything is larger the nearer it comes to the head: 1 at the cornice, more than 3 right above
        func size(_ y: CGFloat) -> CGFloat { 1 + y / deep * 2.23 }
        // The joists, one behind another at equal distances
        for joist in 1...5 {
            let near = 1 / (1 - CGFloat(joist) * 0.13), y = (near - 1) / 2.23 * deep
            across(cornice + y, shade(0.2), 2 * near)
        }
        // The beams spread out as they come over the head
        surface.piece(fill: shade(0.2), stroke: shade(0.34), width: 2.5) { path in
            for beam in -4...4 {
                let x = CGFloat(beam) * 130, half: CGFloat = 7
                path.move(to: CGPoint(x: x - half, y: -cornice))
                path.addLine(to: CGPoint(x: (x - half) * size(deep), y: -cornice - deep))
                path.addLine(to: CGPoint(x: (x + half) * size(deep), y: -cornice - deep))
                path.addLine(to: CGPoint(x: x + half, y: -cornice))
                path.close()
            }
        }
        // The cornice, with its moulding down the wall
        surface.piece(fill: shade(0.18)) { $0.append(UIBezierPath(rect: CGRect(x: -wide, y: -cornice, width: wide * 2, height: 16))) }
        across(cornice, paint.ink, 5)
        across(cornice - 16, shade(0.45), 3)
        return surface
    }

    /// The round of plaster of the ceiling, with the button in its middle.
    private func rose() -> UIView {
        let rose = UIView()
        rose.isUserInteractionEnabled = false
        func oval(_ wide: CGFloat, _ high: CGFloat) -> UIBezierPath { UIBezierPath(ovalIn: CGRect(x: -wide, y: -high, width: wide * 2, height: high * 2)) }
        rose.piece(fill: shade(0.1), stroke: shade(0.55), width: 3) { $0.append(oval(190, 104)) }
        // Its flutes, between the two rounds
        rose.piece(stroke: shade(0.3), width: 3) { path in
            for flute in 0..<28 {
                let angle = CGFloat(flute) / 28 * 2 * .pi
                path.move(to: CGPoint(x: cos(angle) * 142, y: sin(angle) * 76))
                path.addLine(to: CGPoint(x: cos(angle) * 176, y: sin(angle) * 95))
            }
        }
        rose.piece(fill: shade(0.1), stroke: shade(0.55), width: 3) { $0.append(oval(128, 68)) }
        return rose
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
        slid += (turned * 12 * way - slid) * (1 - exp(-dt * 18))
        for one in room { one.view.center.y = one.home - one.rise * CGFloat(way) + CGFloat(slid) + pull }
        // The arrow waits to know which way, and has nothing left to say once the button is there
        let isIn = (0...H).contains(button.center.y)
        if isIn && !isSeen { tap() }
        isSeen = isIn
        arrow.alpha += ((isSeen || time < 0.5 ? 0 : 1) - arrow.alpha) * CGFloat(min(1, dt * 10))
    }

    private func press() {
        // Not where the window goes further than the canvas, and nothing is drawn
        guard !isPressed, bounds.contains(button.center) else { return }
        isPressed = true
        arrow.isHidden = true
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

/// What fills the bar is in a piggy bank: turn it upside down, then tap it, for the coins to fall out.
final class Level86: Level {
    /// Its origin is between the feet of the pig, whose slot is 134 above.
    private let holder = UIView(), stuck = UIView(), eye = Shape(), shut = Shape()
    private var size: CGFloat = 1
    /// The coins on their way to the bar, from 0 to 1.
    private var coins: [(view: UIView, way: Double)] = []
    /// How long it has been upside down, and since it no longer is: a tap may blur that for an instant.
    private var over = 0.0, lost = 0.0
    private var taps = 0, landed = 0, last = -1.0
    /// How far the next coin sticks out of the slot, and how much the pig was just shaken.
    private var out: CGFloat = 0.35, jolt = 0.0
    private static let slot: CGFloat = 134, coin: CGFloat = 17
    private var base: CGFloat { min(H - 22, barY + 28 + 172 * size) }
    override var usesMotion: Bool { true }

    override func build() {
        size = min(210, H - 60 - barY) / 160
        holder.isUserInteractionEnabled = false
        add(holder, W / 2, base)
        holder.addSubview(coin(stuck))
        for x in [-46, 24] as [CGFloat] { holder.piece(size, fill: paint.fill) { $0.append(UIBezierPath(roundedRect: CGRect(x: x, y: -40, width: 24, height: 40), cornerRadius: 8)) } }
        holder.piece(size, stroke: paint.fill, width: 6) { path in
            path.move(to: CGPoint(x: -74, y: -84))
            path.addCurve(to: CGPoint(x: -86, y: -106), controlPoint1: CGPoint(x: -92, y: -84), controlPoint2: CGPoint(x: -98, y: -104))
            path.addCurve(to: CGPoint(x: -98, y: -92), controlPoint1: CGPoint(x: -76, y: -107), controlPoint2: CGPoint(x: -78, y: -92))
        }
        holder.piece(size, fill: paint.fill) { $0.append(UIBezierPath(ovalIn: CGRect(x: -80, y: -134, width: 154, height: 114))) }
        func ear(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: 26, y: -116))
            path.addQuadCurve(to: CGPoint(x: 62, y: -142), controlPoint: CGPoint(x: 38, y: -146))
            path.addQuadCurve(to: CGPoint(x: 54, y: -100), controlPoint: CGPoint(x: 66, y: -120))
            path.close()
        }
        func snout(_ path: UIBezierPath) { path.append(UIBezierPath(roundedRect: CGRect(x: 62, y: -94, width: 30, height: 38), cornerRadius: 12)) }
        for part in [ear, snout] {
            holder.piece(size, stroke: paint.ground, width: 9, part)
            holder.piece(size, fill: paint.fill, stroke: paint.fill, width: 2, part)
        }
        for y in [-82, -68] as [CGFloat] { holder.piece(size, fill: paint.ground) { $0.append(UIBezierPath(ovalIn: CGRect(x: 76.5, y: y - 3.5, width: 7, height: 7))) } }
        // Its eye shuts when it is shaken
        eye.shape.fillColor = paint.ground.cgColor
        eye.draw { [size] in $0.append(UIBezierPath(ovalIn: CGRect(x: 38.5 * size, y: -97.5 * size, width: 11 * size, height: 11 * size))) }
        shut.shape.strokeColor = paint.ground.cgColor
        shut.shape.lineWidth = 4 * size
        shut.draw { [size] in $0.move(to: CGPoint(x: 38 * size, y: -92 * size)); $0.addLine(to: CGPoint(x: 50 * size, y: -92 * size)) }
        holder.addSubview(eye)
        holder.addSubview(shut)
        // The slot, on its back
        holder.piece(size, stroke: paint.ground, width: 6) { $0.move(to: CGPoint(x: -20, y: -128)); $0.addLine(to: CGPoint(x: 20, y: -128)) }
        lay()
    }

    @discardableResult
    private func coin(_ view: UIView) -> UIView {
        let far = Level86.coin
        view.isUserInteractionEnabled = false
        view.piece(size, fill: paint.ground) { $0.append(UIBezierPath(ovalIn: CGRect(x: -far, y: -far, width: far * 2, height: far * 2))) }
        view.piece(size, fill: paint.ink) { $0.append(UIBezierPath(ovalIn: CGRect(x: 3 - far, y: 3 - far, width: far * 2 - 6, height: far * 2 - 6))) }
        view.piece(size, stroke: paint.ground, width: 2.5) { $0.append(UIBezierPath(ovalIn: CGRect(x: 7 - far, y: 7 - far, width: far * 2 - 14, height: far * 2 - 14))) }
        return view
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        if motion.held.y < -0.42 {
            over += dt
            lost = 0
        } else {
            lost += dt
            if lost > 0.35 { over = 0 }
        }
        // The buzz that answers a tap would be felt as another one
        if time - last > 0.35 && length(motion.force - motion.up) > 0.2 { knock() }
    }

    /// On the glass or on the back, a tap is a tap.
    override func touched(_ p: CGPoint) { knock() }

    private func knock() {
        guard time - last > 0.2, taps < 5 else { return }
        last = time
        jolt = 1
        // The right way up, the coins only jump and fall back
        guard over > 0.5 else { return }
        taps += 1
        out = 0
        tap(.medium)
        let view = coin(UIView())
        insertSubview(view.at(W / 2, base - (Level86.slot + Level86.coin) * size), belowSubview: holder)
        coins.append((view, 0))
    }

    override func tick(_ dt: Double) {
        out += ((over > 0.5 ? 1 : 0.35) - out) * CGFloat(min(1, dt * 5))
        jolt = max(0, jolt - dt * 2.5)
        // From the slot to the bar, faster and faster, spinning
        let from = base - (Level86.slot + Level86.coin) * size
        for index in coins.indices {
            coins[index].way += dt / 0.45
            let way = CGFloat(coins[index].way)
            coins[index].view.center.y = from + (barY - from) * way * way
            coins[index].view.transform = .init(scaleX: max(0.15, abs(cos(way * 9))), y: 1)
        }
        for one in coins where one.way >= 1 {
            one.view.removeFromSuperview()
            landed += 1
            filled = Double(landed) * 20
        }
        coins.removeAll { $0.way >= 1 }
        lay()
    }

    private func lay() {
        let sway = over > 0 ? 0 : sin(time * 1.8) * 0.03
        holder.transform = CGAffineTransform(translationX: 0, y: over > 0 ? 0 : -CGFloat(sin(jolt * .pi)) * 10).rotated(by: CGFloat(sway + sin(jolt * 6 * .pi) * jolt * 0.09))
        stuck.isHidden = taps == 5
        stuck.center = CGPoint(x: 0, y: (6 - Level86.slot - out * 15) * size)
        eye.isHidden = jolt > 0.3
        shut.isHidden = !eye.isHidden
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

/// What is inside the door of level 89, in degrees the phone is turned, clockwise. A notch hides on one side, the next
/// one on the other: nothing tells where, but the teeth felt on the way are closer and harder around it, and roll once
/// on it. Staying there for an instant draws a bolt. Going past it costs nothing, and going round and round wins nothing.
/// The same rule as `SafeLock` on Android.
struct SafeLock {
    /// How far the notches are from the middle, and the third from the first.
    static let low = 9.0, high = 17.0, apart = 3.0
    /// A notch is felt from this far; it is this wide on each side, and a little more for who already is on it.
    static let felt = 14.0, wide = 3.5, grace = 2.0
    /// Who searches for longer than that gets a wider notch, by so much a second, up to so much more.
    static let long = 12.0, widening = 0.15, wider = 3.0
    /// Seconds to stay, and those that each degree turned takes away: over 4.5 degrees a second, none is left.
    static let hold = 0.55, cost = 0.22, forgetting = 0.4, smoothing = 0.12, slack = 1.5
    /// Over `high` and `felt` together: no notch moves while it is felt.
    static let reach = 32.0, elsewhere = 22.0, settled = 2.5
    /// Degrees between two teeth, far from the notch and beside it, then seconds.
    static let sparse = 4.0, dense = 1.2, quickest = 0.045, roll = 0.07

    /// From the `middle`: on one side then the other, within easy reach, and never twice at the same place.
    let notches: [Double]
    /// Where the phone was comfortable: it follows who turns much further, or settles elsewhere.
    private(set) var middle = 0.0
    /// How many bolts are drawn, and how far the next one is, from 0 to 1.
    private(set) var drawn = 0, held = 0.0
    /// From 0, where nothing is felt, to 1, on the notch.
    private(set) var near = 0.0, isOn = false
    var isOpen: Bool { drawn == notches.count }

    /// The hand without what makes it tremble; and what it pulls along as by a slack rope: what trembles in place does
    /// not move it, what turns does.
    private var hand: Double?, rope = 0.0
    private var rest = 0.0, searching = 0.0, tooth = 0.0, sinceTooth = 0.0

    init() {
        let side: Double = Bool.random() ? 1 : -1, first = Double.random(in: SafeLock.low...SafeLock.high)
        var third = first
        while abs(third - first) < SafeLock.apart { third = .random(in: SafeLock.low...SafeLock.high) }
        notches = [side * first, -side * .random(in: SafeLock.low...SafeLock.high), side * third]
    }

    /// Lets the time pass with the phone turned that far; tells how hard a tooth is felt, from 0 for none to 1.
    mutating func turn(_ angle: Double, _ dt: Double) -> Double {
        guard !isOpen else { return 0 }
        let from = hand ?? angle, hand = from + (angle - from) * (1 - exp(-dt / SafeLock.smoothing))
        self.hand = hand
        let pulled = rope.clamped(hand - SafeLock.slack, hand + SafeLock.slack), moved = abs(pulled - rope)
        rope = pulled
        middle = middle.clamped(hand - SafeLock.reach, hand + SafeLock.reach)
        rest = max(0, rest + dt - moved)
        if rest > SafeLock.settled, abs(hand - middle) > SafeLock.elsewhere, abs(hand - middle - notches[drawn]) > SafeLock.felt { middle = hand }

        searching += dt
        let wide = SafeLock.wide + ((searching - SafeLock.long) * SafeLock.widening).clamped(0, SafeLock.wider)
        let distance = abs(hand - middle - notches[drawn])
        isOn = distance <= (held > 0 ? wide + SafeLock.grace : wide)
        near = isOn ? 1 : (1 - (distance - wide) / (SafeLock.felt - wide)).clamped(0, 1)
        held = max(0, held + (isOn ? (dt - moved * SafeLock.cost) / SafeLock.hold : -dt / SafeLock.forgetting))
        if held >= 1 {
            drawn += 1
            held = 0
            searching = 0
            isOn = false
            near = 0
            tooth = hand
            return 0
        }
        sinceTooth += dt
        let step = SafeLock.sparse + (SafeLock.dense - SafeLock.sparse) * near
        guard isOn ? sinceTooth >= SafeLock.roll : sinceTooth >= SafeLock.quickest && abs(hand - tooth) >= step else { return 0 }
        tooth = hand
        sinceTooth = 0
        return isOn ? 0.8 + 0.2 * held : 0.12 + 0.5 * near
    }
}

/// A safe to crack: the phone is turned like a steering wheel, and its dial goes the same way, only faster. Its three
/// notches are not shown but felt, as `SafeLock` tells, in the hand first, then by the pointer, the ring around the dial
/// and a faint noise. Staying on one draws its bolt and fills a third of the bar. Gravity tells how far the phone is
/// turned, or the gyroscope when it lies flat. A finger does not turn the dial: the safe leans, as the phone should.
final class Level89: Level {
    /// How much faster than the phone the dial turns.
    private static let gear = 3.0
    private(set) var lock = SafeLock()
    /// How far the phone is turned clockwise, in degrees.
    private var angle = 0.0, before: Double?

    /// All is drawn around the middle of the dial; the door is 360 wide and 186 high.
    private let safe = UIView(), treasure = UIView(), door = UIView(), dial = UIView(), knob = UIView()
    private let mark = Shape(), pointer = UIView(), halo = Shape()
    private var bolts: [UIView] = [], drawn: [CGFloat] = [1, 1, 1]
    private var size: CGFloat = 1
    private var shownAngle = 0.0, opening = 0.0
    /// The last tooth felt, fading: it kicks the pointer to one side and lights the ring.
    private var kick = 0.0, side = 1.0, ring = 0.0, clack = 0.0
    /// The dial gives way a little under the finger, never more, and the safe leans with it.
    private var from: Double?, give = 0.0
    /// The safe leans one way then the other, now and then, for who does not turn the phone: how far along that is.
    private var leaning = 1.0, leaningWay = 1.0, stillFor = 3.3, stillAt = 0.0
    /// From 1 to 0 as soon as the phone turns: the safe then stands still, and only the dial moves.
    private var calm = 1.0
    private let teeth = UIImpactFeedbackGenerator(style: .rigid)
    override var usesMotion: Bool { true }

    override func build() {
        size = (H - barY) / 229
        let metal = paint.ink.over(paint.ground, 0.12), body = CGRect(x: -180, y: -93, width: 360, height: 186), rows = [-54, 0, 54] as [CGFloat]
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ round: CGFloat) -> (UIBezierPath) -> Void {
            { $0.append(UIBezierPath(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: round)) }
        }
        for view in [safe, treasure, door, dial] { view.isUserInteractionEnabled = false }
        add(safe, W / 2, barY + 122 * size)
        // What was worth so many bolts: bars
        safe.addSubview(treasure)
        treasure.isHidden = true
        treasure.piece(size, fill: paint.ink.over(paint.ground, 0.05), stroke: paint.ink.over(paint.ground, 0.4), width: 4) { $0.append(UIBezierPath(roundedRect: body, cornerRadius: 18)) }
        for (x, y) in [(-20, 74), (88, 74), (34, 42)] as [(CGFloat, CGFloat)] { treasure.piece(size, fill: paint.fill, box(x - 48, y - 13, 96, 26, 8)) }
        // The wall the bolts go into
        for y in rows { safe.piece(size, fill: paint.ink.over(paint.ground, 0.3), box(188, y - 17, 32, 34, 6)) }
        for y in rows { bolts.append(safe.piece(size, fill: paint.ink, box(160, y - 10, 50, 20, 5))) }
        safe.addSubview(door)
        door.piece(size, fill: metal, stroke: paint.ink, width: 4) { $0.append(UIBezierPath(roundedRect: body, cornerRadius: 18)) }
        door.piece(size, stroke: paint.ink, width: 8) { path in
            for hinge in [-52, 52] as [CGFloat] { path.move(to: CGPoint(x: -188, y: hinge - 14)); path.addLine(to: CGPoint(x: -188, y: hinge + 14)) }
        }
        door.addSubview(dial)
        // What the hand feels, for who feels nothing
        halo.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -77 * self.size, y: -77 * self.size, width: 154 * self.size, height: 154 * self.size))) }
        halo.shape.fillColor = nil
        halo.alpha = 0
        dial.addSubview(halo)
        dial.piece(size, fill: paint.ground, stroke: paint.ink, width: 4) { $0.append(UIBezierPath(ovalIn: CGRect(x: -68, y: -68, width: 136, height: 136))) }
        dial.addSubview(knob)
        for (width, isLong) in [(2.5, false), (3.5, true)] as [(CGFloat, Bool)] {
            knob.piece(size, stroke: paint.ink.over(paint.ground, 0.7), width: width) { path in
                for step in 1..<36 where (step % 3 == 0) == isLong {
                    let turn = CGFloat(step) * .pi / 18, inside: CGFloat = isLong ? 48 : 53
                    path.move(to: CGPoint(x: sin(turn) * 59, y: -cos(turn) * 59))
                    path.addLine(to: CGPoint(x: sin(turn) * inside, y: -cos(turn) * inside))
                }
            }
        }
        mark.shape.strokeColor = paint.fill.cgColor
        mark.draw { path in
            path.move(to: CGPoint(x: 0, y: -58 * self.size))
            path.addLine(to: CGPoint(x: 0, y: -44 * self.size))
        }
        knob.addSubview(mark)
        // The knob is a steering wheel
        knob.piece(size, stroke: paint.ink, width: 7) { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -32, y: -32, width: 64, height: 64)))
            path.move(to: CGPoint(x: -32, y: 0))
            path.addLine(to: CGPoint(x: 32, y: 0))
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 0, y: 32))
        }
        knob.piece(size, fill: paint.ink) { $0.append(UIBezierPath(ovalIn: CGRect(x: -9, y: -9, width: 18, height: 18))) }
        func triangle(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -10, y: 0))
            path.addLine(to: CGPoint(x: 10, y: 0))
            path.addLine(to: CGPoint(x: 0, y: 17))
            path.close()
        }
        pointer.piece(size, stroke: metal, width: 5, triangle)
        pointer.piece(size, fill: paint.ink, triangle)
        dial.addSubview(pointer.at(0, -88 * size))
        lay()
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let x = motion.held.x, y = motion.held.y
        // Upright enough, gravity tells how it is turned; lying down, only the gyroscope does
        let now = hypot(x, y) > 0.35 ? atan2(-x, y) * 180 / .pi : nil
        if let now, let before { angle += remainder(now - before, 360) } else if now == nil && abs(motion.spin) > 0.015 { angle -= motion.spin * dt * 180 / .pi }
        before = now
    }

    override func slept() { before = nil }

    private var middle: CGPoint { CGPoint(x: W / 2, y: barY + 122 * size) }
    override func down(_ p: CGPoint) { from = p.distance(to: middle) < 92 * size ? turn(p) : nil }
    override func move(_ p: CGPoint) { if let from { give = remainder(turn(p) - from, 360).clamped(-7, 7) } }
    override func up(_ p: CGPoint) {
        if from != nil {
            tap()
            lean(give < 0 ? -1 : 1)
        }
        from = nil
    }

    private func turn(_ p: CGPoint) -> Double { Double(atan2(p.x - middle.x, middle.y - p.y)) * 180 / .pi }

    private func lean(_ way: Double) {
        leaning = 0
        leaningWay = way
        stillAt = angle
        stillFor = 0
    }

    override func tick(_ dt: Double) {
        let bolt = lock.drawn, tooth = lock.turn(angle, dt)
        if tooth > 0 { feel(tooth) }
        if lock.drawn > bolt {
            clack = 1
            tap(.heavy)
            Sounds.shared.play(.click)
        }

        let turned = (angle - shownAngle) * (1 - exp(-dt * 18))
        shownAngle += turned
        if abs(turned) > 0.02 { side = turned > 0 ? -1 : 1 }
        kick = max(0, kick - dt * 7)
        ring = max(0, ring - dt * 4)
        clack = max(0, clack - dt * 2.2)
        if from == nil { give *= exp(-dt * 14) }
        for index in drawn.indices {
            let goal = index < lock.drawn ? 0 : index == lock.drawn ? 1 - lock.held * 0.7 : 1
            drawn[index] += (CGFloat(goal) - drawn[index]) * CGFloat(1 - exp(-dt * 18))
        }
        leaning = min(1, leaning + dt / 1.5)
        invite(dt)
        if lock.isOpen { opening += dt }
        lay()
        // The last point is that of the door
        let share = opening >= 1.1 ? 100 : (Double(lock.drawn) + lock.held) * 33
        if share != filled { filled = share }
    }

    private func invite(_ dt: Double) {
        stillFor += dt
        calm += ((abs(angle - stillAt) < 1.5 ? 1 : 0) - calm) * (1 - exp(-dt * 12))
        if abs(angle - stillAt) > 4 || lock.isOn || lock.isOpen || from != nil {
            stillAt = angle
            stillFor = 0
        }
        if stillFor > 4.5 { lean(-leaningWay) }
    }

    private func feel(_ tooth: Double) {
        kick = tooth
        ring = max(ring, tooth)
        if lock.isOn { side = -side }
        teeth.impactOccurred(intensity: CGFloat(tooth))
        teeth.prepare()
        Sounds.shared.play(.press, share: Float(tooth * 0.8), degree: Int(lock.held * 5))
    }

    private func lay() {
        let lean = leaning < 1 ? leaningWay * 4 * sin(2 * .pi * leaning) * (1 - leaning * 0.5) * calm : 0
        safe.transform = .init(rotationAngle: CGFloat((lean + give * 0.4) * .pi / 180))
        knob.transform = .init(rotationAngle: CGFloat(((shownAngle + lean) * Level89.gear + give) * .pi / 180))
        mark.shape.lineWidth = (9 + clack * 9) * size
        halo.alpha = CGFloat(ring * 0.8)
        halo.shape.strokeColor = (lock.isOn ? paint.fill : paint.ink).cgColor
        halo.shape.lineWidth = CGFloat(3 + 3 * ring) * size
        let grown = CGFloat(1 + lock.near * 0.2 + clack * 0.3)
        pointer.transform = CGAffineTransform(rotationAngle: CGFloat(side * kick * 20 * .pi / 180)).scaledBy(x: grown, y: grown)
        // Seen turning on its hinges
        let swing = CGFloat((opening - 0.12) / 0.6).clamped(0, 1), ajar = swing * swing * (3 - 2 * swing) * 0.86
        treasure.isHidden = ajar == 0
        for (index, bolt) in bolts.enumerated() {
            bolt.center.x = (drawn[index] - 1) * 30 * size
            bolt.isHidden = ajar > 0
        }
        door.transform = CGAffineTransform(translationX: -180 * size * ajar, y: 0).scaledBy(x: 1 - ajar, y: 1)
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
