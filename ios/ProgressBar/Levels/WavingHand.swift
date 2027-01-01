import UIKit

/// A train about to leave, on a rail that is the bar: someone waves from its window, and waits for an answer. Wave back
/// with a hand on the screen, from side to side: each pass brings somebody else to a window, and then the train goes.
/// The proximity sensor, which counts the hand on Android, is kept asleep by iOS while a game lies on its side; it
/// still counts should it wake.
final class WavingHand: Level {
    private var covered = false
    private var from: CGPoint?
    /// Which way the hand last went, 1 to the right: there and back are two passes.
    private var way: CGFloat = 0
    private var last = -1.0

    /// Where the rail is, under the middle of the bar.
    private static let rail: CGFloat = 176, windows = 6
    private let stage = UIView(), train = UIView(), shadow = Shape()
    private var passengers: [Passenger] = [], wheels: [UIView] = []
    private var clock = 0.0, joy = 0.0, no = 0.0, gone: CGFloat = 0, pace: CGFloat = 0

    override func build() {
        bar.center.y = barY + WavingHand.rail
        stage.isUserInteractionEnabled = false
        insertSubview(stage.at(W / 2, barY), belowSubview: bar)
        // The sleepers, under the rail
        stage.piece(stroke: paint.ink.over(paint.ground, 0.2), width: 6) { [barWidth] path in
            for sleeper in 0..<18 {
                let x = (CGFloat(sleeper) + 0.5) * barWidth / 18 - barWidth / 2
                path.line(x - 9, WavingHand.rail + 15, x + 9, WavingHand.rail + 15)
            }
        }
        // It is longer than the screen
        stage.addSubview(train)
        for carriage in -2...1 { build(train.part(CGFloat(carriage) * (barWidth + 14)), isLit: carriage == 0) }
        shadow.shape.fillColor = paint.ground.cgColor
        shadow.draw { [W] in $0.box(-W, -24, W, WavingHand.rail - 9) }
        shadow.alpha = 0
        stage.addSubview(shadow)
        live(0)
        game.sensors.watchProximity(true)
    }

    private func build(_ carriage: UIView, isLit: Bool) {
        let half = barWidth / 2, pitch = (barWidth - 16) / CGFloat(WavingHand.windows)
        func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }
        carriage.piece(fill: shade(0.16)) { $0.box(half - 4, 20, half + 18, 130) }
        for bogie in [110 - half, half - 110] {
            carriage.piece(fill: shade(0.22)) { $0.box(bogie - 52, 138, bogie + 52, 156, 8) }
            for side in [-30, 30] as [CGFloat] {
                let wheel = carriage.part(bogie + side, 154)
                wheel.piece(fill: shade(0.6), stroke: paint.ground, width: 2.5) { $0.disc(0, 0, 12.5) }
                wheel.piece(stroke: paint.ground, width: 3) { $0.line(-7, 0, 7, 0) }
                wheels.append(wheel)
            }
        }
        carriage.piece(fill: shade(0.22)) { $0.box(22 - half, -21, half - 22, 0, 9) }
        carriage.piece(fill: shade(0.34)) { $0.box(-half, -12, half, 144, 20) }
        carriage.piece(fill: paint.fill) { $0.box(-half, 112, half, 122) }
        for window in 0..<WavingHand.windows {
            let hole = carriage.part(8 - half + (CGFloat(window) + 0.5) * pitch), wide = pitch / 2 - 9
            hole.piece(fill: shade(0.1)) { $0.box(-wide, 8, wide, 98, 12) }
            if isLit {
                let passenger = Passenger(window, paint, wide)
                hole.addSubview(passenger.at(0, 53))
                passengers.append(passenger)
            }
            hole.piece(stroke: shade(0.6), width: 3) { $0.box(-wide, 8, wide, 98, 12) }
        }
    }

    override func closed() { super.closed(); game.sensors.watchProximity(false) }

    override func tick(_ dt: Double) {
        let now = game.sensors.isNear
        if now && !covered { pass() }
        covered = now
        live(dt)
    }

    /// The train leaves once the level is won.
    override func advance(_ dt: Double) { super.advance(dt); if isWon { live(dt) } }

    private func pass() {
        guard time - last > 0.15 else { return }
        last = time
        filled += 20
        joy = 1.1
        no = 0
        tap()
    }

    override func down(_ p: CGPoint) { from = p; way = 0; no = 0.6 }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        let side: CGFloat = p.x > from.x ? 1 : -1
        if side == way {
            // Further the same way: it is from there that it will come back
            self.from = p
        } else if abs(p.x - from.x) > W * 0.18 {
            way = side
            self.from = p
            pass()
        }
    }

    private func live(_ dt: Double) {
        clock += dt
        joy = max(0, joy - dt)
        no = max(0, no - dt)
        if isWon { pace += 1500 * CGFloat(dt) }
        gone += pace * CGFloat(dt)
        // It trembles a little
        train.transform = .init(translationX: gone, y: CGFloat(sin(clock * 21)) * 0.5)
        if pace > 0 { for wheel in wheels { wheel.transform = .init(rotationAngle: gone / 12) } }
        shadow.alpha = shadow.alpha.towards(covered ? 0.5 : 0, 14, dt)
        for (window, one) in passengers.enumerated() {
            one.up = one.up.towards(Double(window) <= filled / 20 ? 1 : 0, 9, dt)
            one.lay(clock + Double(window) * 0.37, joy: joy, no: no)
        }
    }
}

/// Each has a head of their own; they wave again and again, with a pause to see whether one waves back.
private final class Passenger: UIView {
    /// How far up they have come to the window, from 0 to 1.
    var up: CGFloat = 0
    private let light = UIView(), person = UIView(), head = UIView(), face = UIView()
    private let arm: Shape, hand: Shape, smile: Shape, oh: Shape

    init(_ index: Int, _ paint: Paint, _ wide: CGFloat) {
        let look = index % 6, cloth = index % 2 == 0 ? paint.fill : paint.mid, hair = paint.ink.over(paint.ground, index % 3 == 1 ? 0.3 : 0.5)
        arm = Shape(stroke: cloth, width: 12)
        hand = Shape(fill: paint.ink)
        smile = Shape(stroke: paint.ground, width: 2.4)
        oh = Shape(fill: paint.ground)
        super.init(frame: CGRect(x: 0, y: 0, width: wide * 2, height: 90))
        isUserInteractionEnabled = false
        clipsToBounds = true
        layer.cornerRadius = 12
        light.backgroundColor = paint.fill.over(paint.ground, 0.28)
        light.frame = bounds
        addSubview(light)
        addSubview(person)
        // Long hair falls behind the shoulders
        if look == 3 { person.piece(fill: hair) { $0.box(-21, 32, 21, 84, 18) } }
        person.addSubview(arm)
        person.addSubview(hand)
        hand.draw { $0.disc(0, 0, 8.5) }
        person.piece(fill: cloth) { $0.box(-24, 74, 24, 130, 18) }
        person.addSubview(head)
        head.piece(fill: paint.ink) { $0.disc(0, 54, 19) }
        switch look {
        case 2: head.piece(fill: hair) { $0.arc(0, 65, 11, 0, 180, closed: true) }
        case 4: head.piece(fill: hair) { for curl in -2...2 { $0.disc(CGFloat(curl) * 9, 39 + CGFloat(abs(curl)) * 3, 8) } }
        default:
            if look == 0 { head.piece(fill: hair) { $0.disc(0, 30, 9) } }
            if look == 1 { head.piece(stroke: hair, width: 5) { $0.line(2, 42, 27, 42) } }
            head.piece(fill: hair) { $0.arc(0, 53, 20, 190, 160, closed: true) }
        }
        person.addSubview(face)
        face.piece(fill: paint.ground) { for eye in [-6, 6] as [CGFloat] { $0.disc(eye, 54, 2.4) } }
        smile.draw { $0.arc(0, 59.5, 5.8, 20, 140) }
        oh.draw { $0.disc(0, 63, 2.6) }
        face.addSubview(smile)
        face.addSubview(oh)
        isHidden = true
    }

    required init?(coder: NSCoder) { nil }

    func lay(_ time: Double, joy: Double, no: Double) {
        isHidden = up < 0.01
        guard !isHidden else { return }
        light.alpha = up
        let isWaving = joy > 0 || time.truncatingRemainder(dividingBy: 3.4) < 2
        let swing = isWaving ? CGFloat(sin(time * (joy > 0 ? 19 : 9))) * 0.42 : 0
        let turned = CGFloat(sin(no * 26) * 5 * no / 0.6) + (isWaving ? 0 : 2)
        let hop = joy > 0 ? -CGFloat(abs(sin(time * 11))) * 5 : 0
        // They are drawn from the origin of the train, which is above the window
        person.center = CGPoint(x: bounds.midX - 6, y: -8 + (1 - up) * 90 + hop)
        let elbow: CGFloat = isWaving ? 72 : 86, far = isWaving ? CGPoint(x: 33 + sin(swing) * 36, y: elbow - cos(swing) * 36) : CGPoint(x: 24, y: 104)
        arm.draw { $0.chain([(12, 88), (33, elbow), (far.x, far.y)]) }
        hand.center = CGPoint(x: far.x, y: far.y - 3)
        head.transform = .init(translationX: turned * 0.6, y: 0)
        face.transform = .init(translationX: turned * 1.5, y: 0)
        smile.isHidden = !isWaving
        oh.isHidden = isWaving
    }
}
