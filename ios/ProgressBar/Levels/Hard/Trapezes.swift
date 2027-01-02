import UIKit

/// What only the HARDCORE version of `RubberBand` has: a trapeze, which swings over the acrobat. He is to be shot as it
/// comes over him, three times, and it swings faster each time.
final class Trapezes {
    static let count = 3
    /// How high he is shot, and the seconds it takes: it has gone on swinging meanwhile.
    static let jump: CGFloat = 22, flight = 0.221
    /// From his feet to his hands.
    private static let arms = 95 * Circus.size
    /// How far it swings on each side, and how far from him he still catches it.
    private static let wide: CGFloat = 115, near: CGFloat = 38
    private static let swing = 0.9, hung: CGFloat = 700, turns = [2.3, 2.7, 3.1]

    private unowned let level: Level
    private lazy var scene = Scenery(level, over: true)
    private let trapeze = UIView()
    private let home: CGFloat
    private(set) var caught = 0
    /// Seconds since he caught it, while he hangs from it, and where it was.
    private var since: Double?, from: CGFloat = 0
    private var phase = 0.0

    init(_ level: Level, at home: CGFloat) {
        self.level = level
        self.home = home
    }

    var holds: Bool { since != nil }
    var isSwinging: Bool { (since ?? Trapezes.swing) < Trapezes.swing }

    /// How far beside him it will be in so many seconds, if he is not on it.
    func beside(in seconds: Double = 0) -> CGFloat {
        Trapezes.wide * CGFloat(sin(phase + seconds * Trapezes.turns[min(caught, Trapezes.count - 1)]))
    }

    /// Once he is on it, it takes him for a swing and back.
    private var away: CGFloat {
        guard let since else { return beside() }
        let share = CGFloat(min(1, since / Trapezes.swing))
        return from * (1 - share) + sin(share * 2 * .pi) * 60
    }
    private var bar: CGFloat { -Trapezes.jump - Trapezes.arms - 7 }
    private var long: CGFloat { bar - scene.top + Trapezes.hung }
    var lean: CGFloat { -asin(away / long) * 180 / .pi }
    /// Below the bar he hangs from.
    var feet: CGPoint { CGPoint(x: home + away, y: bar - long * (1 - cos(lean * .pi / 180)) + Trapezes.arms) }

    func hang() {
        let paint = level.paint
        scene.addSubview(trapeze)
        for side in [-26, 26] as [CGFloat] { trapeze.line(side, 0, side, 400, scene.shade(0.5), 3) }
        trapeze.line(-30, 400, 30, 400, paint.ground, 12)
        trapeze.line(-30, 400, 30, 400, paint.fill, 6)
    }

    func step(_ dt: Double) {
        if let since { self.since = since + dt } else { phase += dt * Trapezes.turns[min(caught, Trapezes.count - 1)] }
    }

    func isCaught() -> Bool {
        guard caught < Trapezes.count, abs(beside()) <= Trapezes.near else { return false }
        from = beside()
        caught += 1
        since = 0
        return true
    }

    func goOn() {
        guard holds else { return }
        since = nil
        phase = 0
    }

    func show() {
        trapeze.isHidden = caught == Trapezes.count && !holds
        // Hung from so far above, by its own ropes
        trapeze.center = CGPoint(x: home, y: scene.top - Trapezes.hung)
        trapeze.transform = CGAffineTransform(translationX: 0, y: long - 400).concatenating(.init(rotationAngle: lean * .pi / 180))
    }
}
