import simd
import UIKit

/// The phone is a die: show each of its six faces to the sky. A small phone with pips turns as the real one does, and an
/// acrobat runs to stay on top of it; the bar is its six faces, and the one looking up fills there.
///
/// HARDCORE: one face at a time, the one that jumps in the bar. Held on another, the acrobat falls; but for the two that
/// let it be read, the screen and the top.
final class SixFaces: Level {
    override var isStepFelt: Bool { false }

    private struct Side {
        let up, across: SIMD3<Double>
        let pips: Int
        /// When it was touched in the bar.
        var touched = -9.0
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
    private static let half = SIMD3(77.0, 45.0, 26.0)
    /// From the place of a bar, down to the one they all stand on, and how thick it is.
    private static let floor: CGFloat = 188, tile: CGFloat = 40
    private var top: Int?, hold = 0.0, isWhole = false
    /// What the phone feels, smoothed, and where the sky is, seen from it.
    private var weight = SIMD3(0, 0.5, 0.87), sky = SIMD3(0, 0.5, 0.87), before = SIMD3(0, 0.5, 0.87)
    override var usesMotion: Bool { true }

    private var life = 0.0
    /// How fast the acrobat has to run, from 0 to 1, how far they ran, and how glad they are of a face won.
    private var rush: CGFloat = 0, ran: CGFloat = 0, joy: CGFloat = 0
    private var acrobat: Picture!, tiles: Picture!
    /// In the hard version: the faces still to come, in their order; how long a wrong one was held; the one it lay on when asked.
    private var order: [Int] = [], wrong = 0.0, excused: Int?, isMoved = false
    private static let wrongSeconds = 1.1, readable = [0, 2]
    /// Where the sky has to be, seen from the phone.
    var asked: SIMD3<Double>? { order.first.map { sides[$0].up } }
    override var fuse: Double { 60 }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + SixFaces.floor
        // Out of the way of whoever stands so high
        number.center.x = W / 2 - barWidth * 0.3
        order = Array(sides.indices).shuffled()
        _ = Picture(self, CGRect(x: -barWidth / 2, y: -barY - 4, width: barWidth, height: barY + 180), behind: true) { [unowned self] in self.ring($0) }
        die.isUserInteractionEnabled = false
        for side in sides {
            side.body.shape.lineWidth = 4
            side.body.shape.lineJoin = .round
            side.edge.shape.fillColor = nil
            side.edge.shape.lineWidth = 2
            for part in [side.body, side.edge, side.dots] { side.face.addSubview(part) }
            die.addSubview(side.face)
        }
        add(die, W / 2, barY)
        tiles = Picture(self, CGRect(x: -barWidth / 2 - 4, y: SixFaces.floor - 42, width: barWidth + 8, height: 68)) { [unowned self] in self.tiles($0) }
        acrobat = Picture(self, CGRect(x: -90, y: -160, width: 180, height: 176)) { [unowned self] in self.acrobat($0) }
        draw()
    }

    private func place(_ pips: Int) -> CGRect {
        let wide = barWidth / 6
        return CGRect(x: -barWidth / 2 + CGFloat(pips - 1) * wide + 3, y: SixFaces.floor - SixFaces.tile / 2, width: wide - 6, height: SixFaces.tile)
    }

    /// Where its pips are, from -1 to 1 across and down.
    private static func places(_ pips: Int) -> [CGPoint] {
        let corners = [(-1, -1), (1, 1), (-1, 1), (1, -1), (-1, 0), (1, 0)].map { CGPoint(x: $0.0, y: $0.1) }
        return Array(corners.prefix(pips / 2 * 2)) + (pips % 2 == 1 ? [.zero] : [])
    }

    private static func round(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> UIBezierPath {
        UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    /// Touched, a face jumps on the spot: this is not how a die is turned.
    override func down(_ p: CGPoint) {
        let place = CGPoint(x: p.x - W / 2, y: p.y - barY)
        if let index = sides.indices.first(where: { self.place(sides[$0].pips).insetBy(dx: 0, dy: -10).contains(place) }) { sides[index].touched = life }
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
        guard let top, sides[top].stamped == nil, !isHard || top == order.first else { return }
        hold += dt
        if hold >= 0.4 { stamp(top) }
    }

    private func stamp(_ index: Int) {
        sides[index].stamped = time
        let count = sides.filter { $0.stamped != nil }.count
        joy = 1
        if isHard { order.removeFirst(); excused = index }
        tap(.medium)
        guard count == 6 else { filled = Double(count) * 100 / 6; return }
        // And a somersault to finish with
        isWhole = true
        filled = 95
        after(0.85) { [unowned self] in self.filled = 100 }
    }

    override func tick(_ dt: Double) {
        if isHard && !isWhole { mind(dt) }
        for index in sides.indices {
            let isHeld = index == top && (!isHard || index == order.first)
            let goal = sides[index].stamped != nil ? 1 : isHeld ? hold / 0.4 : 0
            sides[index].lit += (goal - sides[index].lit) * min(1, dt * 18)
        }
        balance(dt)
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { balance(dt) }
    }

    /// On a face that nobody asked for, they lose their balance before they fall.
    private func mind(_ dt: Double) {
        // As it was held before anything was asked, it is no mistake
        if !isMoved, let top { excused = excused ?? top; isMoved = top != excused }
        if top != excused && top != nil { excused = nil }
        wrong = top != nil && top != order.first && top != excused && !SixFaces.readable.contains(top!) && sides[top!].stamped == nil ? wrong + dt : 0
        if wrong > SixFaces.wrongSeconds { fall() }
    }

    /// They run as fast as the die turns.
    private func balance(_ dt: Double) {
        life += dt
        let turned = acos(dot(sky, before).clamped(-1, 1))
        before = sky
        rush = rush.towards(CGFloat((turned / max(dt, 0.001) / 1.6).clamped(0, 1)), 7, dt)
        if rush > 0.06 { ran += (4 + 15 * rush) * CGFloat(dt) }
        if !isWhole { joy = max(0, joy - CGFloat(dt) * 1.1) }
        draw()
    }

    /// The die, lying as the real phone does and seen from a little above. The way it is turned around is unknown, so
    /// that one of its corners always points to the eye: three faces are seen at any time.
    private func draw() {
        let corner = SIMD3(0.5, -0.62, 0.6), near = normalize(corner - sky * dot(corner, sky)), beside = cross(sky, near)
        /// From the middle of the phone to its face on this side, seen by the eye.
        func seen(_ way: SIMD3<Double>) -> CGPoint {
            let p = way * SixFaces.half
            return CGPoint(x: dot(p, beside), y: dot(p, near) * 0.53 - dot(p, sky) * 0.848)
        }
        func half(_ way: SIMD3<Double>) -> CGFloat { CGFloat(length(way * SixFaces.half)) }
        // The lowest of its corners is on the bar
        var low: CGFloat = 0
        for x in [-1.0, 1] { for y in [-1.0, 1] { for z in [-1.0, 1] { low = max(low, seen(SIMD3(x, y, z)).y) } } }
        let middle = SixFaces.floor - SixFaces.tile / 2 - 3 - low, tall = CGFloat((abs(sky) * SixFaces.half).sum() * 0.848)
        die.center.y = barY + middle
        acrobat.center = CGPoint(x: W / 2, y: barY + middle - tall - 2 - 72)
        acrobat.redraw()
        tiles.redraw()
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
                for pip in SixFaces.places(side.pips) { path.append(SixFaces.round(pip.x * min(wide * 0.5, 28), pip.y * high * 0.56, radius)) }
                path.apply(askew)
            }
        }
    }

    // MARK: The circus

    /// Its light, from both sides.
    private func ring(_ on: Picture) {
        let top = -barY - 4
        for side in [-1, 1] as [CGFloat] {
            let x = side * barWidth * 0.36
            on.fill(.through(x - 16, top, x + 16, top, side * -40 + 92, 172, side * -40 - 92, 172), paint.fill.withAlphaComponent(0.07))
            on.box(x - 24, top, x + 24, top + 16, 6, on.shade(0.45))
        }
    }

    private func tiles(_ on: Picture) {
        for index in sides.indices {
            let side = sides[index], isDone = side.stamped != nil, isAsked = isHard && !isWhole && index == order.first
            let pop = max(0, 1 - (time - (side.stamped ?? -9)) * 2.5), spin = max(0, 1 - (life - side.touched) * 2.5)
            let hop = CGFloat(sin(pop * .pi) * 9 + sin(spin * .pi) * 7 + (isAsked ? abs(sin(life * 4.5)) * 7 : 0))
            let box = place(side.pips).offsetBy(dx: 0, dy: -hop), outline = UIBezierPath(roundedRect: box, cornerRadius: 9)
            func pips(_ color: UIColor) { for pip in SixFaces.places(side.pips) { on.circle(box.midX + pip.y * 13, box.midY + pip.x * 11, 3.9, color) } }
            on.stroke(outline, paint.ground, 7)
            on.fill(outline, isDone ? paint.fill : paint.track)
            pips(isDone ? paint.onFill : paint.ink)
            if !isDone && side.lit > 0.01 {
                // It fills like a glass, and its pips change under the surface
                let high = box.height * CGFloat(side.lit)
                on.clip(UIBezierPath(rect: CGRect(x: box.minX, y: box.maxY - high, width: box.width, height: high))) { on.fill(outline, paint.fill); pips(paint.onFill) }
            }
            if index == top && !isWhole || isAsked {
                on.stroke(UIBezierPath(roundedRect: box.insetBy(dx: -1, dy: -1), cornerRadius: 10), isAsked ? paint.fill : paint.ink.withAlphaComponent(0.75 + 0.25 * CGFloat(sin(life * 7))), 3.5)
            }
        }
    }

    /// With a moustache and a pole, and never at rest for long. Their feet are at the origin.
    private func acrobat(_ on: Picture) {
        let fear = CGFloat(min(1, wrong / SixFaces.wrongSeconds))
        let leap = isWhole ? 46 : sin(joy * .pi) * 13
        let lean = CGFloat(sin(life * 2.1)) * 3 + sin(ran * 0.5) * 7 * rush + CGFloat(sin(life * 16)) * 15 * fear
        let middle: CGFloat = isWhole ? -36 : 0
        on.at(0, middle - leap, turn: isWhole ? CGFloat(life * 720).truncatingRemainder(dividingBy: 360) : lean) { on.at(0, -middle) {
            let stride = sin(ran) * (3 + 11 * rush)
            for side in [-1, 1] as [CGFloat] {
                let x = side * 4 + side * stride, knee = max(0, side * sin(ran + 1.2)) * 9 * rush
                let leg = UIBezierPath.from(side * 4, -27) { $0.bend(x + 5 * rush, -15 - knee, x, -3 - knee) }
                on.stroke(leg, paint.ground, 13)
                on.stroke(leg, paint.ink, 7)
                on.stroke(x - 1, -3 - knee, x + 5, -3 - knee, paint.fill, 6)
            }
            on.part(.from(-9, -52) { $0.to(9, -52); $0.bend(13, -36, 8, -24); $0.to(-8, -24); $0.bend(-13, -36, -9, -52); $0.close() }, paint.fill)
            on.stroke(-8, -33, 8, -33, paint.ground, 3)
            // The pole goes up when they win a face, and shakes when they are afraid
            let up = joy * 24
            on.at(0, -45 - up, turn: -lean * 1.7) {
                on.stroke(-58, 0, 58, 0, paint.ground, 11)
                on.stroke(-58, 0, 58, 0, on.shade(0.6), 4.5)
                for side in [-1, 1] as [CGFloat] {
                    on.circle(side * 58, 0, 5.5, paint.fill)
                    on.stroke(side * 9, up * 0.9, side * 23, 0, paint.ground, 12)
                    on.stroke(side * 9, up * 0.9, side * 23, 0, paint.ink, 6.5)
                }
            }
            on.circle(0, -65, 17, paint.ground)
            on.circle(0, -65, 13.5, paint.ink)
            let look = sin(ran * 0.5) * 2
            for eye in [-4.5, 4.5] as [CGFloat] { on.circle(eye + look, -68, fear > 0.1 || rush > 0.5 ? 2.9 : 2.1, paint.ground) }
            on.stroke(.from(-10, -62) { $0.bend(-8, -56, 0, -61); $0.bend(8, -56, 10, -62) }, paint.ground, 3.4)
            if fear > 0.1 { on.oval(-3, -58, 3, -54 + 2 * abs(CGFloat(sin(life * 9))), paint.ground) }
            on.fill(.from(-9, -76) { $0.bend(0, -84, 9, -76); $0.close() }, paint.fill)
        } }
    }
}
