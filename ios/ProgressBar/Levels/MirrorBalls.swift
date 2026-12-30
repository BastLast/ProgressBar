import UIKit

/// Two balls that mirror each other, and two holes that only take them together: a wall sets them right.
final class MirrorBalls: Level {
    private static let radius: CGFloat = 17
    private struct Ball { let view: UIView; var at: CGPoint }
    /// Where each ball is: how far from the mirror, and how low. The left one, then the right one.
    private var balls: [Ball] = []
    private var room = CGSize.zero
    private var top: CGFloat = 0
    private let gap: CGFloat = 14
    private var holes: [UIView] = []
    private var last: CGPoint?
    private var side = 0
    private var isIn = false
    private var hole: CGPoint { CGPoint(x: room.width * 0.6, y: room.height * 0.42) }

    override func build() {
        top = barY + 34
        room = CGSize(width: barWidth / 2 - gap, height: H - 24 - top)
        for side in 0...1 {
            let box = UIView().sized(room.width, room.height)
            box.layer.borderColor = paint.line.cgColor
            box.layer.borderWidth = 3
            box.layer.cornerRadius = MirrorBalls.radius + 3
            box.isUserInteractionEnabled = false
            let middle = place(CGPoint(x: room.width / 2, y: room.height / 2), side)
            add(box, middle.x, middle.y)
            let ring = UIView().sized(46, 46)
            ring.layer.borderColor = paint.ink.cgColor
            ring.layer.borderWidth = 3
            ring.layer.cornerRadius = 23
            ring.isUserInteractionEnabled = false
            holes.append(add(ring, place(hole, side).x, place(hole, side).y))
        }
        let mirror = Shape(stroke: paint.mid, width: 3)
        mirror.shape.lineDashPattern = [2, 9]
        mirror.draw { $0.move(to: CGPoint(x: self.W / 2, y: self.top)); $0.addLine(to: CGPoint(x: self.W / 2, y: self.H - 24)) }
        add(mirror, 0, 0)
        for (side, share) in [CGPoint(x: 0.26, y: 0.24), CGPoint(x: 0.76, y: 0.74)].enumerated() {
            let view = UIView().sized(MirrorBalls.radius * 2, MirrorBalls.radius * 2).named("ball\(side)")
            view.backgroundColor = paint.fill
            view.layer.cornerRadius = MirrorBalls.radius
            view.isUserInteractionEnabled = false
            let at = CGPoint(x: room.width * share.x, y: room.height * share.y), shown = place(at, side)
            balls.append(Ball(view: add(view, shown.x, shown.y), at: at))
        }
    }

    private func place(_ p: CGPoint, _ side: Int) -> CGPoint { CGPoint(x: W / 2 + (gap + p.x) * (side == 0 ? -1 : 1), y: top + p.y) }

    override func down(_ p: CGPoint) {
        last = p
        side = p.x < W / 2 ? 0 : 1
        if !isIn { balls[side].view.beat(1.2) }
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
        let near = balls.map { $0.at.distance(to: hole) < 15 }
        for (ring, isNear) in zip(holes, near) { ring.layer.borderWidth = isNear ? 8 : 3 }
        filled = near.contains(true) ? 50 : 0
        guard near == [true, true] else { return }
        isIn = true
        tap(.medium)
        for (index, ball) in balls.enumerated() {
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0) {
                ball.view.center = self.place(self.hole, index)
                ball.view.transform = .init(scaleX: 1.35, y: 1.35)
            }
        }
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    override func up(_ p: CGPoint) { last = nil }
}
