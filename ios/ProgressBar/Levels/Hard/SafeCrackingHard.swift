import UIKit

/// What only the HARDCORE version of `SafeCracking` has: a watchman on his round, behind a door on the right.
final class Watchman {
    private static let coming = 1.3, looking = 1.9, still = 4.0, forgiven = 0.25
    /// His torch, over all the rest: its origin is the middle of the bar.
    let light = UIView()
    private let beam = Shape(), pool = Shape(), bulb = Shape(), window = Shape(), gap = Shape()
    private let x: CGFloat, reach: CGFloat
    /// Seconds since he last went by, and when he comes back.
    private var since = 0.0, next = Double.random(in: 4...5.5)
    /// Where the phone was when his light came in, and how long it has been moving since.
    private var place: Double?, moving = 0.0

    /// The light under the door, then that in the room.
    var isComing: Bool { since > next }
    var isNear: Bool { since > next + Watchman.coming * 0.4 }
    var isLooking: Bool { since > next + Watchman.coming }

    init(_ stage: Scenery, _ paint: Paint, over level: Level) {
        reach = stage.reach
        x = stage.reach - 20
        stage.box(x - 34, 84, x + 34, 216, stage.shade(0.3))
        stage.box(x - 28, 90, x + 28, 216, stage.shade(0.1))
        stage.disc(x - 20, 154, 4, stage.shade(0.5))
        stage.box(x - 15, 102, x + 15, 128, round: 3, stage.shade(0.04))
        window.shape.fillColor = paint.fill.cgColor
        window.draw { $0.box(self.x - 15, 102, self.x + 15, 128, 3) }
        gap.shape.strokeColor = paint.fill.cgColor
        gap.shape.lineWidth = 6
        gap.draw { $0.line(self.x - 24, 214, self.x + 24, 214) }
        for shape in [window, gap] { stage.addSubview(shape); shape.alpha = 0 }
        light.isUserInteractionEnabled = false
        beam.shape.fillColor = paint.fill.withAlphaComponent(0.26).cgColor
        pool.shape.fillColor = paint.fill.withAlphaComponent(0.4).cgColor
        pool.draw { $0.disc(0, 217, 92, 9) }
        bulb.shape.fillColor = paint.ink.cgColor
        bulb.draw { $0.disc(self.x - 18, 112, 8) }
        for shape in [beam, pool, bulb] { light.addSubview(shape) }
        light.isHidden = true
    }

    /// Whether the phone moved under his light: a hand that trembles is no movement.
    func sees(_ angle: Double, _ dt: Double) -> Bool {
        since += dt
        defer { lay() }
        guard isLooking else {
            place = nil
            moving = 0
            return false
        }
        if since > next + Watchman.coming + Watchman.looking {
            since = 0
            next = .random(in: 4.5...7.5)
            return false
        }
        let place = self.place ?? angle
        self.place = place
        moving = abs(angle - place) > Watchman.still ? moving + dt : max(0, moving - dt)
        return moving > Watchman.forgiven
    }

    private func lay() {
        let coming = CGFloat((since - next) / Watchman.coming).clamped(0, 1), sweep = CGFloat((since - next - Watchman.coming) / Watchman.looking).clamped(0, 1)
        window.alpha = coming > 0 ? 0.15 + 0.85 * coming : 0
        gap.alpha = coming
        light.isHidden = !isLooking
        light.alpha = min(1, sweep * 8, (1 - sweep) * 8)
        let to = reach * (0.7 - 1.8 * sweep)
        beam.draw { $0.chain([(self.x - 20, 112), (to + 92, 216), (to - 92, 216)], closed: true) }
        pool.center.x = to
    }
}
