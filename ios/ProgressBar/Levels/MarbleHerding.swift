import UIKit

/// It is washing day, and the socks, rolled into balls, are afraid of the finger: they are not caught, they are driven
/// into the machine.
///
/// HARDCORE: one of them is not white, and would dye all the others: it must stay out.
final class MarbleHerding: Level {
    private struct Ball { let body: Picture, isDyed: Bool; var at: CGPoint, speed = CGPoint.zero, isIn = false, fear: CGFloat = 0 }
    private var laundry: Laundry!
    private var balls: [Ball] = [], finger: CGPoint?
    private var penLeft: CGFloat { W - 204 }
    private var penRight: CGFloat { W - 48 }
    private var top: CGFloat { 92 }
    private var bottom: CGFloat { H - 66 }
    /// The middle of the opening, and half of it.
    var door: CGPoint { CGPoint(x: penLeft, y: (top + bottom) / 2) }
    private var half: CGFloat { max(70, (bottom - top) * 0.27) }
    /// The balls still out.
    var strays: [CGPoint] { balls.filter { !$0.isIn }.map(\.at) }
    var whites: [CGPoint] { balls.filter { !$0.isIn && !$0.isDyed }.map(\.at) }
    var dyed: CGPoint? { balls.first(where: \.isDyed)?.at }
    private lazy var white = hard(3, 4)
    override var fuse: Double { 45 }

    override var clueFloor: CGFloat { top - 8 }

    override func build() {
        number.font = Fonts.heavy(66)
        number.fit().at(W / 2, 48)
        bar.center.y = H - 38
        laundry = Laundry(self, CGRect(x: penLeft, y: top - 8, width: penRight - penLeft, height: bottom - top + 16), gate: door.y - half...door.y + half, count: white)
        laundry.build()
        let places = [(0.31, 0.27), (0.39, 0.77), (0.54, 0.46)] + hard([], [(0.2, 0.6), (0.47, 0.12)])
        for (index, place) in places.enumerated() {
            let at = CGPoint(x: W * CGFloat(place.0), y: top + (bottom - top) * CGFloat(place.1))
            let body = Picture(self, CGRect(x: -32, y: -32, width: 64, height: 64)) { [unowned self] in self.draw($0, index) }
            body.center = at
            balls.append(Ball(body: body.named("ball\(index)"), isDyed: isHard && index == 4, at: at))
        }
        balls.forEach { $0.body.redraw() }
    }

    override func down(_ p: CGPoint) { finger = p }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        let dt = CGFloat(dt)
        for index in balls.indices { run(index, dt) }
        for ball in balls {
            // Afraid, they shiver
            ball.body.center = ball.at + CGPoint(x: sin(CGFloat(time) * 70 + ball.at.x) * ball.fear * 1.6, y: 0)
            ball.body.redraw()
        }
        laundry.live(time)
        if balls.contains(where: { $0.isIn && $0.isDyed }) { fall() }
    }

    /// One turn of the drum, and they are clean.
    override func advance(_ dt: Double) {
        guard isWon, laundry.washing < 1.1 else { super.advance(dt); return }
        laundry.wash(dt, time + laundry.washing)
        let turn = CGFloat(min(7, laundry.washing * 11) * dt), middle = laundry.drum
        for index in balls.indices where balls[index].isIn {
            let way = balls[index].at - middle
            balls[index].at = middle + CGPoint(x: way.x * cos(turn) - way.y * sin(turn), y: way.x * sin(turn) + way.y * cos(turn))
            balls[index].body.center = balls[index].at
            balls[index].body.redraw()
        }
    }

    /// They keep an eye on the finger, wide open when it is near, or else on the machine. In it, they shut both.
    private func draw(_ art: Picture, _ index: Int) {
        let ball = balls[index], isDyed = ball.isDyed || isFallen && ball.isIn, colour = isDyed ? paint.fill : paint.ink, dark = isDyed ? paint.onFill : paint.ground
        Laundry.sock(art, colour, isDyed: isDyed, kind: index, turn: ball.at.x / 20)
        let way = finger.map { $0 - ball.at } ?? CGPoint(x: 1, y: 0), far = max(1, hypot(way.x, way.y))
        for x in [-7.5, 7.5] as [CGFloat] {
            if ball.isIn { art.stroke(.from(x - 4.5, 0) { $0.bend(x, -7, x + 4.5, 0) }, dark, 2.8); continue }
            art.circle(x, -2, 6 + ball.fear * 1.6, dark)
            art.circle(x + way.x / far * 2.6, -2 + way.y / far * 2.6, 3.2 - ball.fear, colour)
        }
    }

    private func run(_ index: Int, _ dt: CGFloat) {
        var ball = balls[index]
        let before = ball.at
        ball.fear = 0
        if !ball.isIn, let finger {
            let away = ball.at - finger, far = max(1, hypot(away.x, away.y))
            if far < 130 {
                ball.fear = (130 - far) / 130
                // Right under the finger, any way out will do
                let way = far > 1 ? CGPoint(x: away.x / far, y: away.y / far) : CGPoint(x: 0, y: 1)
                ball.speed = ball.speed + CGPoint(x: way.x * ball.fear * 2600 * dt, y: way.y * ball.fear * 2600 * dt)
            }
        }
        let low = top + 10, high = bottom - 10, passage = half - 16
        if !ball.isIn && ball.fear == 0 {
            // Left alone against an edge, it comes back within reach
            if before.x < 110 { ball.speed.x += 120 * dt }
            if before.x > penLeft - 60 { ball.speed.x -= 120 * dt }
            if before.y < low + 40 { ball.speed.y += 120 * dt }
            if before.y > high - 40 { ball.speed.y -= 120 * dt }
        }
        let calm = exp(-3.2 * dt)
        ball.speed = CGPoint(x: ball.speed.x * calm, y: ball.speed.y * calm)
        ball.at = before + CGPoint(x: ball.speed.x * dt, y: ball.speed.y * dt)
        for other in balls.indices where other != index {
            let away = ball.at - balls[other].at, far = max(1, hypot(away.x, away.y))
            if far < 38 { ball.at = ball.at + CGPoint(x: away.x / far * (38 - far) / 2, y: away.y / far * (38 - far) / 2) }
        }
        if ball.isIn {
            ball.at = CGPoint(x: ball.at.x.clamped(penLeft + 24, penRight - 24), y: ball.at.y.clamped(top + 24, bottom - 24))
        } else {
            if ball.at.x < 70 { ball.at.x = 70; ball.speed.x = abs(ball.speed.x) * 0.6 + 60 }
            if ball.at.y < low { ball.at.y = low; ball.speed.y = abs(ball.speed.y) * 0.6 + 60 }
            if ball.at.y > high { ball.at.y = high; ball.speed.y = -abs(ball.speed.y) * 0.6 - 60 }
            if ball.at.x > penLeft - 20 {
                if before.x > penLeft - 20 {
                    // Between the two posts
                    ball.at.y = ball.at.y.clamped(door.y - passage, door.y + passage)
                } else if abs(ball.at.y - door.y) > passage {
                    ball.at.x = penLeft - 20
                    ball.speed.x = -abs(ball.speed.x) * 0.6
                }
            }
            if ball.at.x > penLeft + 22 { ball.isIn = true }
        }
        let entered = ball.isIn && !balls[index].isIn
        balls[index] = ball
        guard entered else { return }
        ball.body.hop(16)
        tap()
        let count = balls.filter { $0.isIn && !$0.isDyed }.count
        laundry.takes(count)
        if ball.isDyed { return }
        if count < white { filled = Double(count) * hard(33, 25) } else { after(0.35) { [unowned self] in self.filled = 100 } }
    }
}
