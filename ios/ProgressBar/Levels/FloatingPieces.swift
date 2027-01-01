import simd
import UIKit

/// In a museum, pieces hang at various depths; seen from the right angle, and only from there, they make a bar. A visitor
/// leans along, and would like to understand.
///
/// HARDCORE: the work turns by itself: the right angle goes round, and is to be followed for longer.
final class FloatingPieces: Level {
    private let depths: [Double] = [-1.1, 0.7, -0.4, 1.2, -0.8, 0.5]
    private var pieces: [UIView] = []
    /// All in degrees: where to look from, how the phone is tilted since the start, what a finger adds.
    private(set) var goal = SIMD2<Double>()
    /// How fast it goes round, in the hard version, in radians per second.
    private static let turning = 0.2
    private let turns = Bool.random() ? 1.0 : -1
    /// How warm the visitor is, from 0 to 1, how far they lean, and whether they saw it.
    private(set) var hope: CGFloat = 0, lean: CGFloat = 0, life = 0.0
    private var threads: [Shape] = [], rope: Picture!, visitor: Picture!
    var light: Picture!
    private var line: CGFloat { barY + 62 }
    /// What is left to tilt, for a hand that cannot see.
    var left: SIMD2<Double> { tilt + pushed - goal }
    override var fuse: Double { 45 }
    private var tilt = SIMD2<Double>(), pushed = SIMD2<Double>()
    private var rest: SIMD3<Double>?, from: (point: CGPoint, pushed: SIMD2<Double>)?
    private var hold = 0.0, magnet = 0.0, isNear = false
    /// How far a degree moves things, across and down.
    static let reach = SIMD2(11.0, 8.0)
    private var wide: CGFloat { barWidth * 0.12 }
    override var usesMotion: Bool { true }
    override var overflow: CGRect { CGRect(x: W / 2 - wide * 3, y: line - 11, width: wide * 6, height: 22) }

    override func build() {
        bar.isHidden = true
        bar.center.y = line
        hang()
        let y = Double.random(in: 8...10)
        goal = [(225 - y * y).squareRoot() * (Bool.random() ? 1 : -1), y * (Bool.random() ? 1 : -1)]
        for depth in depths {
            let thread = Shape(stroke: paint.ink.withAlphaComponent(0.3 + 0.1 * depth), width: 2 + depth * 0.7)
            thread.layer.zPosition = CGFloat(depth) - 0.05
            threads.append(thread)
            addSubview(thread)
        }
        for (index, depth) in depths.enumerated() {
            // One point more than its share: no hairline once they are together
            let piece = UIView().sized(wide + 1, 22)
            piece.backgroundColor = paint.fill
            piece.layer.borderColor = paint.ground.cgColor
            piece.layer.cornerRadius = index == 0 || index == 5 ? 11 : 0
            piece.layer.maskedCorners = index == 0 ? [.layerMinXMinYCorner, .layerMinXMaxYCorner] : [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
            piece.layer.zPosition = CGFloat(depth)
            piece.isUserInteractionEnabled = false
            pieces.append(add(piece, W / 2, line))
        }
        // In front of the work, as the visitor is
        rope = Picture(self, CGRect(x: -150, y: 150, width: 430, height: 64)) { [unowned self] in self.rope($0) }
        visitor = Picture(self, CGRect(x: -barWidth * 0.37 - 62, y: 30, width: 150, height: 180)) { [unowned self] on in on.at(-self.barWidth * 0.37, 198) { self.visitor(on) } }
        for front in [rope, visitor] { front?.layer.zPosition = 3 }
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
        let by = SIMD2(Double(p.x - from.point.x), Double(p.y - from.point.y)) / FloatingPieces.reach
        pushed = (from.pushed + by).clamped(lowerBound: [-35, -35], upperBound: [35, 35])
    }

    override func up(_ p: CGPoint) { from = nil }

    override func tick(_ dt: Double) {
        if isHard {
            let turn = turns * FloatingPieces.turning * dt
            goal = [goal.x * cos(turn) - goal.y * sin(turn), goal.x * sin(turn) + goal.y * cos(turn)]
        }
        let away = tilt + pushed - goal, far = (away * away).sum().squareRoot()
        isNear = far < (time > 20 ? 6 : 4) + (isNear ? 1 : 0)
        hold = isNear ? hold + dt : max(0, hold - dt * 3)
        // Close enough, they pull each other into place, whatever the hand trembles
        magnet += ((isNear ? 1 : 0) - magnet) * min(1, dt * 9)
        hope = hope.towards(CGFloat((1 - far / 24).clamped(0, 1)), 6, dt)
        lean = lean.towards(CGFloat((away.x * 1.1).clamped(-17, 17) * (1 - magnet)), 6, dt)
        live(dt)
        filled = isNear ? 75 + hold / hard(0.8, 1.6) * 25 : max(0, 1 - far / 15) * 75
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        lay()
        light.alpha = 0.3 + 0.7 * hope
        let away = CGFloat((tilt.x + pushed.x - goal.x) * (1 - magnet))
        rope.transform = CGAffineTransform(translationX: -(away * 0.9).clamped(-30, 30) * 0.4, y: 0)
        visitor.redraw()
    }

    private func lay() {
        let away = (tilt + pushed - goal) * (1 - magnet), far = min(1, (away * away).sum().squareRoot() / 25)
        let shift = away * FloatingPieces.reach * 0.7
        for (index, piece) in pieces.enumerated() {
            let depth = depths[index], size = CGFloat(1 + far * depth * 0.35)
            let y = line + CGFloat(shift.y * depth)
            piece.center = CGPoint(x: W / 2 + (CGFloat(index) - 2.5) * wide + CGFloat(shift.x * depth), y: y.clamped(46, H - 20))
            piece.transform = .init(scaleX: size, y: size)
            piece.layer.borderWidth = CGFloat(min(2, far * 20))
            threads[index].draw { $0.line(piece.center.x + (CGFloat(index) - 2.5) * 4 * CGFloat(1 - self.magnet), -2, piece.center.x, piece.center.y - 10) }
        }
    }
}
