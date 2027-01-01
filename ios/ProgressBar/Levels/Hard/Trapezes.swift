import UIKit

/// What only the HARDCORE version of `RubberBand` has: trapezes, one after the other. The acrobat goes up as high as the
/// band was pulled low, above where it was: each pole wears a ring where the next one asks for it.
final class Trapezes {
    static let count = 3
    /// From his feet to his hands.
    private static let arms = 95 * Circus.size
    /// How far from the right place the band may be pulled, downwards then beside.
    private static let near: CGFloat = 15, beside: CGFloat = 42
    private static let swing = 0.9, hung: CGFloat = 150

    private unowned let level: Level
    private lazy var scene = Scenery(level, over: true)
    private let trapeze = UIView(), dots = UIView()
    private var rings: [UIView] = [], lit: [UIView] = []
    /// How low the band has to be pulled for each, and where it hangs.
    private let places: [CGFloat] = [-1, 1, -1].map { $0 * .random(in: 160...235) }
    private var depths: [CGFloat] = (0..<count).map { _ in .random(in: 50...105) }
    private(set) var caught = 0
    /// Seconds since he caught the last one, while he hangs from it.
    private var since: Double?
    private var life = 0.0

    init(_ level: Level) {
        self.level = level
        if abs(depths[1] - depths[0]) < 25 { depths[1] = depths[0] > 78 ? depths[0] - 30 : depths[0] + 30 }
    }

    static func height(_ pulled: CGFloat) -> CGFloat { pulled * 0.35 }

    var holds: Bool { since != nil }
    var isSwinging: Bool { (since ?? Trapezes.swing) < Trapezes.swing }
    private var now: Int { min(Trapezes.count - 1, holds ? caught - 1 : caught) }
    var home: CGFloat { places[now] }
    /// The second sways a little, and the third more.
    var depth: CGFloat { depths[now] + (steady ??  CGFloat(sin(life * 1.7)) * 8 * CGFloat(now)) }
    /// How far it was when he was let go: it waits for him.
    private var steady: CGFloat?
    private var bar: CGFloat { -Trapezes.height(depth) - Trapezes.arms - 7 }
    var lean: CGFloat { CGFloat((since.map { sin($0 / Trapezes.swing * 2 * .pi) * 15 } ?? 0) + sin(life * 1.8) * 2) }
    /// Below the bar he hangs from.
    var feet: CGPoint {
        let turn = lean * .pi / 180, long = bar + Trapezes.arms - (scene.top - Trapezes.hung), hands = long - Trapezes.arms
        return CGPoint(x: home - sin(turn) * hands, y: scene.top - Trapezes.hung + cos(turn) * hands + Trapezes.arms)
    }

    func hang() {
        let paint = level.paint
        scene.addSubview(trapeze)
        for side in [-26, 26] as [CGFloat] { trapeze.line(side, 0, side, 400, scene.shade(0.5), 3) }
        trapeze.line(-30, 400, 30, 400, paint.ground, 12)
        trapeze.line(-30, 400, 30, 400, paint.fill, 6)
        scene.addSubview(dots)
        for dot in 0...4 { dots.disc(0, 24 + CGFloat(dot) * 14, 2.5, paint.ink.withAlphaComponent(0.35)) }
        for side in [-1, 1] as [CGFloat] {
            let ring = scene.group(side * (level.barWidth / 2 - 8), 0), near = Trapezes.near
            ring.box(-19, -near - 3, 19, near + 3, round: 8, paint.ground)
            ring.box(-16, -near, 16, near, round: 6, paint.fill)
            rings.append(ring)
            lit.append(ring.box(-16, -near, 16, near, round: 6, paint.ink))
        }
    }

    func step(_ dt: Double) {
        life += dt
        since = since.map { $0 + dt }
    }

    func isCaught(_ along: CGFloat, _ height: CGFloat) -> Bool {
        guard caught < Trapezes.count, abs(along - home) <= Trapezes.beside, abs(height - Trapezes.height(depth)) <= Trapezes.height(Trapezes.near) else { return false }
        caught += 1
        since = 0
        return true
    }

    func wait() { steady = depth - depths[now] }

    func goOn() {
        since = nil
        steady = nil
    }

    func show(_ pulled: CGFloat) {
        let isOver = caught == Trapezes.count
        trapeze.isHidden = isOver && !holds
        // Hung from so far above, by its own ropes
        trapeze.center = CGPoint(x: home, y: scene.top - Trapezes.hung)
        trapeze.transform = CGAffineTransform(translationX: 0, y: bar - scene.top + Trapezes.hung - 400).concatenating(.init(rotationAngle: lean * .pi / 180))
        dots.isHidden = isOver || holds
        dots.center = CGPoint(x: home, y: 0)
        for (ring, light) in zip(rings, lit) {
            ring.isHidden = isOver
            ring.center.y = depth
            light.isHidden = abs(pulled - depth) >= Trapezes.near
        }
    }
}
