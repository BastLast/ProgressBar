import simd
import UIKit

/// The phone is a die: show each of its six faces to the sky. A small phone with pips turns as the real one does;
/// beside it the same die is unfolded, and the face looking up fills there.
final class SixFaces: Level {
    override var isStepFelt: Bool { false }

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
                    for pip in SixFaces.places(side.pips) { path.append(SixFaces.round(27 + pip.x * 14.5, 27 + pip.y * 14.5, 5)) }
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
                for pip in SixFaces.places(side.pips) { path.append(SixFaces.round(pip.x * min(wide * 0.5, 28), pip.y * high * 0.56, radius)) }
                path.apply(askew)
            }
        }
    }
}
