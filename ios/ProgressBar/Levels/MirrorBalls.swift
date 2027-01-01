import UIKit

/// Two penguins that mirror each other on the ice, and two fishing holes that only take them together: a wall of snow sets
/// them right.
///
/// HARDCORE: the holes are never at the same place, and ask for a better aim.
final class MirrorBalls: Level {
    static let radius: CGFloat = 17
    /// Where it is, how fast it slides, and which way it looks.
    struct Ball { let view: UIView; var at: CGPoint; var before = CGPoint.zero, speed = CGPoint.zero, looks: CGFloat = 1 }
    /// Where each ball is: how far from the mirror, and how low. The left one, then the right one.
    private(set) var balls: [Ball] = []
    private(set) var room = CGSize.zero
    private(set) var top: CGFloat = 0
    let gap: CGFloat = 14
    private var stage: Picture!
    /// Which of them are right over their hole, and seconds since both dived.
    private(set) var near = [false, false], dived: Double?
    private(set) var life = 0.0
    private var last: CGPoint?
    private var side = 0
    private var isIn: Bool { dived != nil }
    private lazy var spot = isHard ? CGPoint(x: .random(in: 0.3...0.74), y: .random(in: 0.3...0.7)) : CGPoint(x: 0.6, y: 0.42)
    var hole: CGPoint { CGPoint(x: room.width * spot.x, y: room.height * spot.y) }
    override var fuse: Double { 45 }

    override func build() {
        top = barY + 34
        room = CGSize(width: barWidth / 2 - gap, height: H - 24 - top)
        let area = CGRect(x: -W / 2, y: 0, width: W, height: H - barY)
        _ = Picture(self, CGRect(x: -W / 2, y: -100, width: W, height: H - barY + 100), behind: true) { [unowned self] in self.ice($0) }
        for (side, share) in [CGPoint(x: 0.26, y: 0.24), CGPoint(x: 0.76, y: 0.74)].enumerated() {
            let view = UIView().sized(MirrorBalls.radius * 2, MirrorBalls.radius * 2).named("ball\(side)")
            view.isUserInteractionEnabled = false
            let at = CGPoint(x: room.width * share.x, y: room.height * share.y), shown = place(at, side)
            balls.append(Ball(view: add(view, shown.x, shown.y), at: at, before: at, looks: side == 0 ? 1 : -1))
        }
        stage = Picture(self, area) { [unowned self] in self.penguins($0) }
        live(0)
    }

    func place(_ p: CGPoint, _ side: Int) -> CGPoint { CGPoint(x: W / 2 + (gap + p.x) * (side == 0 ? -1 : 1), y: top + p.y) }

    override func down(_ p: CGPoint) {
        last = p
        side = p.x < W / 2 ? 0 : 1
    }

    override func move(_ p: CGPoint) {
        guard let last, !isIn else { return }
        self.last = p
        let away = (p.x - last.x) * (side == 0 ? -1 : 1), edge = MirrorBalls.radius + 3
        for index in balls.indices {
            balls[index].at.x = (balls[index].at.x + away).clamped(edge, room.width - edge)
            balls[index].at.y = (balls[index].at.y + p.y - last.y).clamped(edge, room.height - edge)
            balls[index].view.center = place(balls[index].at, index)
        }
        near = balls.map { $0.at.distance(to: hole) < hard(15, 9) }
        filled = near.contains(true) ? 50 : 0
        guard near == [true, true] else { return }
        dived = 0 // they are drawn diving, hard-check: 1.35
        tap(.medium)
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    override func up(_ p: CGPoint) { last = nil }

    override func advance(_ dt: Double) {
        super.advance(dt)
        live(dt)
    }

    private func live(_ dt: Double) {
        life += dt
        dived? += dt
        for index in balls.indices {
            let ball = balls[index], to = dt > 0 ? CGPoint(x: (ball.at.x - ball.before.x) / dt, y: (ball.at.y - ball.before.y) / dt) : .zero
            balls[index].speed = CGPoint(x: ball.speed.x.towards(to.x, 10, dt), y: ball.speed.y.towards(to.y, 10, dt))
            balls[index].before = ball.at
            let away = balls[index].speed.x * (index == 0 ? -1 : 1)
            if abs(away) > 25 { balls[index].looks = away > 0 ? 1 : -1 }
        }
        stage.redraw()
    }
}
