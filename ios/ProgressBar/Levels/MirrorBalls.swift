import UIKit

/// Two penguins that mirror each other on the ice, and two fishing holes that only take them together: a wall of snow sets
/// them right.
///
/// HARDCORE: the holes do not face each other. On the left a block of ice holds one penguin back while the other slides on:
/// that is what sets how far apart they are, where the walls only bring them together.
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
    /// Where the hole of each side is, as shares of its ice.
    private lazy var spots: [CGPoint] = {
        guard isHard else { return [CGPoint(x: 0.6, y: 0.42), CGPoint(x: 0.6, y: 0.42)] }
        let left = CGPoint(x: .random(in: 0.68...0.84), y: .random(in: 0.24...0.4))
        return [left, CGPoint(x: .random(in: 0.24...0.48), y: left.y + .random(in: 0.2...0.36))]
    }()
    func hole(_ side: Int) -> CGPoint { CGPoint(x: room.width * spots[side].x, y: room.height * spots[side].y) }
    /// The middle of the block of ice, and half its side.
    static let block: CGFloat = 24
    var blockAt: CGPoint? { isHard ? CGPoint(x: room.width * 0.42, y: room.height * 0.5) : nil }
    override var fuse: Double { 60 }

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
        // Little by little, or a quick hand would go through the block
        let steps = max(1, (max(abs(away), abs(p.y - last.y)) / 2).rounded(.up))
        for index in balls.indices {
            for _ in 0..<Int(steps) {
                let from = balls[index].at
                balls[index].at.x = stopped(CGPoint(x: (from.x + away / steps).clamped(edge, room.width - edge), y: from.y), index)
                    ? from.x : (from.x + away / steps).clamped(edge, room.width - edge)
                let x = balls[index].at.x, y = (from.y + (p.y - last.y) / steps).clamped(edge, room.height - edge)
                if !stopped(CGPoint(x: x, y: y), index) { balls[index].at.y = y }
            }
            balls[index].view.center = place(balls[index].at, index)
        }
        near = balls.enumerated().map { $1.at.distance(to: hole($0)) < 15 }
        filled = near.contains(true) ? 50 : 0
        guard near == [true, true] else { return }
        dived = 0
        tap(.medium)
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    /// By the block, which is on the left.
    private func stopped(_ p: CGPoint, _ side: Int) -> Bool {
        guard side == 0, let block = blockAt else { return false }
        return abs(p.x - block.x) < MirrorBalls.block + MirrorBalls.radius && abs(p.y - block.y) < MirrorBalls.block + MirrorBalls.radius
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
