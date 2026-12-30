import simd
import UIKit

/// Pieces float at various depths; seen from the right angle, and only from there, they make a bar.
final class FloatingPieces: Level {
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
        let by = SIMD2(Double(p.x - from.point.x), Double(p.y - from.point.y)) / FloatingPieces.reach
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
        let shift = away * FloatingPieces.reach * 0.7
        for (index, piece) in pieces.enumerated() {
            let depth = depths[index], size = CGFloat(1 + far * depth * 0.35)
            let y = below + CGFloat(shift.y * depth)
            piece.center = CGPoint(x: W / 2 + (CGFloat(index) - 2.5) * wide + CGFloat(shift.x * depth), y: y.clamped(barY + 30, H - 20))
            piece.transform = .init(scaleX: size, y: size)
            piece.layer.borderWidth = CGFloat(min(2, far * 20))
        }
    }
}
