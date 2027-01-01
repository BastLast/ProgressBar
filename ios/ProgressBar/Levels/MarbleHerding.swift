import UIKit

/// The balls are afraid of the finger: they are not caught, they are driven into the pen.
final class MarbleHerding: Level {
    private struct Ball { let body: Shape, eyes: Shape, pupils: Shape; var at: CGPoint, speed = CGPoint.zero, isIn = false, fear: CGFloat = 0 }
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

    override var clueFloor: CGFloat { top - 8 }

    override func build() {
        number.font = Fonts.heavy(66)
        number.fit().at(W / 2, 48)
        bar.center.y = H - 38
        let fence = Shape(stroke: paint.ink, width: 5)
        fence.draw { path in
            path.move(to: CGPoint(x: self.penLeft, y: self.door.y - self.half))
            for p in [CGPoint(x: self.penLeft, y: self.top), CGPoint(x: self.penRight, y: self.top), CGPoint(x: self.penRight, y: self.bottom),
                      CGPoint(x: self.penLeft, y: self.bottom), CGPoint(x: self.penLeft, y: self.door.y + self.half)] { path.addLine(to: p) }
        }
        add(fence, 0, 0)
        let posts = Shape(fill: paint.ink, stroke: paint.ground, width: 2.5), middle = (penLeft + penRight) / 2
        posts.draw { path in
            var places = [CGPoint(x: self.penLeft, y: self.door.y - self.half), CGPoint(x: self.penLeft, y: self.door.y + self.half), CGPoint(x: self.penRight, y: self.door.y)]
            for x in [self.penLeft, middle, self.penRight] { places += [CGPoint(x: x, y: self.top), CGPoint(x: x, y: self.bottom)] }
            for post in places { path.append(UIBezierPath(ovalIn: CGRect(x: post.x - 8, y: post.y - 8, width: 16, height: 16))) }
        }
        add(posts, 0, 0)
        for (index, place) in [(0.31, 0.27), (0.39, 0.77), (0.54, 0.46)].enumerated() {
            let body = Shape(fill: paint.ink, stroke: paint.ground, width: 3), eyes = Shape(fill: paint.ground), pupils = Shape(fill: paint.ink)
            body.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -20.5, y: -20.5, width: 41, height: 41))) }
            body.addSubview(eyes)
            body.addSubview(pupils)
            let at = CGPoint(x: W * CGFloat(place.0), y: top + (bottom - top) * CGFloat(place.1))
            balls.append(Ball(body: add(body, at.x, at.y).named("ball\(index)"), eyes: eyes, pupils: pupils, at: at))
        }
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
            if !ball.isIn { look(ball) }
        }
    }

    /// They keep an eye on the finger, wide open when it is near, or else on the pen.
    private func look(_ ball: Ball) {
        let way = finger.map { $0 - ball.at } ?? CGPoint(x: 1, y: 0), far = max(1, hypot(way.x, way.y))
        func draw(_ shape: Shape, _ radius: CGFloat, _ shift: CGFloat) {
            shape.draw { path in
                for x in [-7.5, 7.5] as [CGFloat] {
                    path.append(UIBezierPath(ovalIn: CGRect(x: x + way.x / far * shift - radius, y: way.y / far * shift - 2 - radius, width: radius * 2, height: radius * 2)))
                }
            }
        }
        draw(ball.eyes, 6 + ball.fear * 1.6, 0)
        draw(ball.pupils, 3.2 - ball.fear, 2.6)
    }

    /// At home, it has the colour of the bar and its eyes shut.
    private func rest(_ ball: Ball) {
        ball.body.shape.fillColor = paint.fill.cgColor
        ball.pupils.isHidden = true
        ball.eyes.shape.fillColor = nil
        ball.eyes.shape.strokeColor = paint.onFill.cgColor
        ball.eyes.shape.lineWidth = 2.8
        ball.eyes.draw { path in
            for x in [-7.5, 7.5] as [CGFloat] {
                path.move(to: CGPoint(x: x - 4.5, y: 0))
                path.addQuadCurve(to: CGPoint(x: x + 4.5, y: 0), controlPoint: CGPoint(x: x, y: -7))
            }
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
        rest(ball)
        ball.body.hop(16)
        tap()
        let count = balls.filter(\.isIn).count
        if count < 3 { filled = Double(count) * 33 } else { after(0.35) { [unowned self] in self.filled = 100 } }
    }
}
