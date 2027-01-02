import CoreHaptics
import UIKit

/// Go back, which nobody dares to do for fear of leaving: on an iPhone, by swiping from the left edge. The bar is a
/// road that ends at a wall, and a car has its nose against it. Forwards it only bumps; each time one goes back, so
/// does the car.
///
/// In the hard version there is a level crossing right behind it, each time: only go back while its barrier is up.
final class GoBack: Level {
    private var from: CGPoint?
    private let page = UIView()
    override var edges: UIRectEdge { .left }

    /// Three times: once to find out, twice to be sure.
    private static let step = 34.0
    private static let road: CGFloat = 140, top: CGFloat = -20, long: CGFloat = 154, every = 1.9, lunge = 0.16
    private let stage = UIView(), car = UIView(), body = UIView(), arrow = UIView(), hoot = UIView()
    private let beam = Shape(), eye = Shape(), lamp = Shape(), tail = Shape()
    private var wheels: [UIView] = [], puffs: [(view: Shape, x: CGFloat, age: Double)] = []
    /// How far the nose of the car is from the wall, how fast it goes, and how far the finger draws it.
    private var far: CGFloat = 0, pace: CGFloat = 0, drawn: CGFloat = 0
    /// Seconds since it last bumped into the wall, or hooted.
    private var bumped = 0.0, hooted = 9.0
    private var clock = 0.0, nextPuff = 0.0
    /// The barrier: how long it is down, then up, and how long before it comes down again one is told.
    private static let closed = 1.7, cycle = 3.7, warning = 0.6
    private var turn: Double { clock.truncatingRemainder(dividingBy: GoBack.cycle) }
    var isUp: Bool { turn > GoBack.closed }
    private let crossing = UIView(), barrier = UIView(), signal = Shape()
    private var wall: CGFloat { 6 - barWidth / 2 }
    private var room: CGFloat { barWidth - 12 - GoBack.long }

    /// The ink, laid that much over the ground.
    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    override func build() {
        let road = GoBack.road
        bar.center.y = barY + road
        stage.isUserInteractionEnabled = false
        add(stage, W / 2, barY)
        for (x, wide, high) in [(-170, 190, 96), (120, 240, 118), (350, 170, 74)] as [(CGFloat, CGFloat, CGFloat)] {
            stage.piece(fill: shade(0.1)) { path in
                path.move(to: CGPoint(x: x - wide, y: road - 8))
                path.bend(x - wide * 0.4, road - 8 - high * 1.3, x + wide * 0.4, road - 8 - high * 1.3, x + wide, road - 8)
            }
        }
        stage.piece(stroke: paint.ground.withAlphaComponent(0.7), width: 2.6) { [barWidth] path in
            let gap = barWidth / 16
            for dash in 0..<16 { let x = (CGFloat(dash) + 0.5) * gap - barWidth / 2; path.line(x - gap / 4, road, x + gap / 4, road) }
        }
        buildWall()
        buildSign()
        buildCar()
        if isHard { buildCrossing() }
        // What comes from the side while the finger goes back
        page.backgroundColor = paint.fill
        page.isUserInteractionEnabled = false
        page.frame = CGRect(x: 0, y: 0, width: 0, height: H)
        page.alpha = 0.35
        addSubview(page)
        lay()
    }

    /// Bricks, from the side of the screen to the end of the road.
    private func buildWall() {
        let left = -W / 2 - 20, top = GoBack.top, bottom = GoBack.road + 8, wall = wall, high = (bottom - top) / 7
        stage.piece(fill: paint.ground) { $0.box(left, top, wall, bottom) }
        stage.piece(fill: shade(0.3)) { $0.box(left, top + 3, wall - 2, bottom) }
        stage.piece(stroke: paint.ground, width: 3) { path in
            for row in 0..<7 {
                let y = top + CGFloat(row) * high
                if row > 0 { path.line(left, y, wall, y) }
                for x in stride(from: wall - (row % 2 == 0 ? 46 : 23), to: left, by: -46) { path.line(x, y + 2, x, y + high) }
            }
        }
        stage.piece(fill: shade(0.5)) { $0.box(left, top - 7, wall + 5, top + 4, 4) }
    }

    /// The arrow everyone knows, on a road sign.
    private func buildSign() {
        let sign = stage.part(barWidth * 0.26)
        sign.piece(stroke: shade(0.45), width: 7) { $0.line(0, 20, 0, GoBack.road - 10) }
        sign.piece(fill: paint.fill) { $0.box(-44, -38, 44, 50, 18) }
        sign.piece(stroke: paint.onFill, width: 3) { $0.box(-38, -32, 38, 44, 13) }
        sign.addSubview(arrow)
        arrow.piece(stroke: paint.onFill, width: 7.5) { path in
            path.line(-18, -8, 9, -8)
            path.bend(28, -8, 28, 20, 9, 20)
            path.addLine(to: CGPoint(x: -4, y: 20))
            path.chain([(-7, -20), (-19, -8), (-7, 4)])
        }
    }

    /// From its nose, on the left, to its tail; 0 is the ground.
    private func buildCar() {
        let long = GoBack.long
        stage.addSubview(car)
        beam.shape.fillColor = paint.ink.withAlphaComponent(0.22).cgColor
        beam.draw { $0.chain([(long - 4, -34), (long + 74, -52), (long + 74, 0)], closed: true) }
        car.addSubview(beam)
        car.addSubview(body)
        func outline(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: 6, y: -14))
            path.bend(-2, -44, 10, -48, 40, -51)
            path.bend(56, -82, 62, -86, 84, -86)
            path.addLine(to: CGPoint(x: 106, y: -86))
            path.bend(126, -86, 134, -70, 142, -51)
            path.bend(156, -49, 156, -30, long - 4, -14)
            path.close()
        }
        body.piece(stroke: paint.ground, width: 9, outline)
        body.piece(fill: paint.fill, outline)
        // Its windows, and who drives: eyes on the wall, or over the shoulder
        body.piece(fill: paint.ground) { path in
            path.move(to: CGPoint(x: 53, y: -51))
            path.bend(62, -74, 66, -77, 82, -77)
            path.addLine(to: CGPoint(x: 88, y: -77))
            path.addLine(to: CGPoint(x: 88, y: -51))
            path.close()
            path.line(96, -77, 106, -77)
            path.bend(118, -77, 124, -66, 130, -51)
            path.addLine(to: CGPoint(x: 96, y: -51))
            path.close()
        }
        body.piece(fill: paint.ink) { $0.disc(76, -59, 9) }
        body.piece(fill: paint.fill) { $0.box(66, -51, 88, -48) }
        body.piece(stroke: paint.ground, width: 3) { $0.line(96, -40, 104, -40) }
        body.piece(stroke: shade(0.7), width: 6) { $0.line(3, -21, 18, -21); $0.line(long - 15, -21, long - 1, -21) }
        eye.shape.fillColor = paint.ground.cgColor
        eye.draw { $0.disc(0, 0, 1.9) }
        lamp.draw { $0.disc(11, -36, 5) }
        tail.draw { $0.box(long - 13, -43, long - 5, -31, 3) }
        for shape in [eye, lamp, tail] { body.addSubview(shape) }
        for x in [37, 117] as [CGFloat] {
            let wheel = car.part(x, -15)
            for (colour, size) in [(paint.ground, 19), (shade(0.5), 15), (paint.ink, 7.5)] as [(UIColor, CGFloat)] { wheel.piece(fill: colour) { $0.disc(0, 0, size) } }
            wheel.piece(stroke: paint.ground, width: 2) { $0.line(-11, 0, 11, 0); $0.line(0, -11, 0, 11) }
            wheels.append(wheel)
        }
        // It hoots at the wall
        car.addSubview(hoot)
        for ring in 0..<3 { hoot.piece(stroke: paint.ink.withAlphaComponent(1 - CGFloat(ring) * 0.25), width: 4) { $0.arc(-4, -58, 16 + CGFloat(ring) * 12, 195, 62) } }
    }

    private func buildCrossing() {
        stage.addSubview(crossing)
        for (colour, width) in [(paint.ground, 15), (shade(0.55), 7)] as [(UIColor, CGFloat)] { crossing.piece(stroke: colour, width: width) { $0.line(0, 0, 0, -74) } }
        crossing.piece(fill: paint.ground) { $0.disc(0, -86, 14) }
        signal.draw { $0.disc(0, -86, 11) }
        crossing.addSubview(signal)
        crossing.addSubview(barrier.at(0, -46))
        for (colour, width) in [(paint.ground, 15), (paint.ink, 9)] as [(UIColor, CGFloat)] { barrier.piece(stroke: colour, width: width) { $0.line(0, 0, 92, 0) } }
        barrier.piece(stroke: paint.fill, width: 9) { for stripe in 0..<4 { let x = 12 + CGFloat(stripe) * 24; $0.line(x, 0, x + 8, 0) } }
        crossing.piece(fill: shade(0.55)) { $0.disc(0, -46, 7) }
    }

    /// Its lamp blinks as soon as the barrier is to come down.
    private func layCrossing() {
        let up = ((turn - GoBack.closed) / 0.3).clamped(0, 1) * ((GoBack.cycle - turn) / 0.18).clamped(0, 1)
        let isLit = (!isUp || turn > GoBack.cycle - GoBack.warning) && clock.truncatingRemainder(dividingBy: 0.3) < 0.16
        crossing.isHidden = isWon
        crossing.center = CGPoint(x: wall + room * CGFloat(filled) / 100 + GoBack.long + 42, y: GoBack.road - 8)
        barrier.transform = .init(rotationAngle: -CGFloat(up) * 82 * .pi / 180)
        signal.shape.fillColor = (isLit ? paint.fill : shade(0.3)).cgColor
    }

    /// The way out is that of the phone: whoever leaves the game finds the menu again.
    override func woke(after nap: TimeInterval) { game.menu() }

    override func down(_ p: CGPoint) {
        from = p.x < 45 ? p : nil
        guard from == nil else { return }
        hooted = 0
        bumped = GoBack.every
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        page.frame.size.width = max(0, p.x - from.x)
        drawn = min(26, page.frame.width * 0.14)
    }

    override func up(_ p: CGPoint) {
        guard let from else { return }
        self.from = nil
        drawn = 0
        if p.x - from.x > 70 {
            if isHard && !isUp { fall() }
            filled += GoBack.step
        }
        UIView.animate(withDuration: 0.18, delay: 0, options: .allowUserInteraction) { self.page.frame.size.width = 0 }
    }

    /// The car goes on, out of the picture, once the level is won.
    override func advance(_ dt: Double) { super.advance(dt); if isWon { live(dt) } }
    override func tick(_ dt: Double) { live(dt) }

    private func live(_ dt: Double) {
        guard dt > 0 else { return }
        clock += dt
        let before = far
        far = far.towards(isWon ? room + 320 : room * CGFloat(filled) / 100 + drawn, isWon ? 5 : 7, dt)
        pace = (far - before) / CGFloat(dt)
        hooted += dt
        bumped += dt
        if bumped > GoBack.every + GoBack.lunge { bumped = 0 }
        nextPuff -= dt
        if nextPuff < 0 { puff() }
        for index in puffs.indices {
            puffs[index].age += dt
            let (view, x, age) = puffs[index], gone = CGFloat(age)
            view.transform = CGAffineTransform(translationX: x + gone * 26, y: GoBack.road - 21 - gone * 16).scaledBy(x: 0.3 + gone * 0.7, y: 0.3 + gone * 0.7)
            view.alpha = 0.4 * (1 - gone)
        }
        for one in puffs where one.age > 1 { one.view.removeFromSuperview() }
        puffs.removeAll { $0.age > 1 }
        lay()
    }

    private func puff() {
        nextPuff = abs(pace) > 20 ? 0.07 : 0.34
        let smoke = Shape(fill: paint.ink)
        smoke.draw { $0.disc(0, 0, 12) }
        smoke.alpha = 0
        stage.insertSubview(smoke, belowSubview: car)
        puffs.append((smoke, wall + far + GoBack.long + 4, 0))
    }

    /// It takes a run of a few steps at the wall, then is thrown back by it.
    private var lunge: CGFloat {
        if abs(pace) > 20 { return 0 }
        return CGFloat(bumped > GoBack.every ? -7 * sin((bumped - GoBack.every) / GoBack.lunge * .pi / 2) : -7 * exp(-9 * bumped) * cos(bumped * 24))
    }

    private func lay() {
        let isBack = pace > 20
        if isHard { layCrossing() }
        car.transform = .init(translationX: wall + far + 7 + lunge, y: GoBack.road - 8)
        body.transform = .init(translationX: 0, y: isBack ? 0 : CGFloat(sin(clock * 38)) * 0.7)
        for wheel in wheels { wheel.transform = .init(rotationAngle: (far + lunge) / 15) }
        beam.isHidden = !isBack
        eye.center = CGPoint(x: isBack ? 80 : 71, y: -61)
        lamp.shape.fillColor = (hooted < 0.5 ? paint.ink : paint.onFill).cgColor
        tail.shape.fillColor = (isBack ? paint.ink : paint.onFill).cgColor
        hoot.alpha = CGFloat(max(0, 1 - hooted / 0.55))
        arrow.transform = .init(translationX: -CGFloat(abs(sin(clock * 2.2))) * 5, y: 6)
    }
}
