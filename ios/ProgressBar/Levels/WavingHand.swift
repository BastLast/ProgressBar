import UIKit

/// A train about to leave, on a rail that is the bar. Someone waves from its window, then lays a hand on the pane, as in
/// films: lay yours on it, the screen is the pane. Each time somebody else comes to a window, and then the train goes.
/// On Android a hand passed over the screen answers; here iOS keeps that sensor asleep while a game lies on its side,
/// but it still counts should it wake.
///
/// In the hard version they take their hand away, and come back: nobody must leave theirs there once it has gone.
final class WavingHand: Level {
    private var covered = false
    private var finger: CGPoint?
    /// How long the two hands have been on each side of the pane.
    private var held = 0.0
    private var last = -1.0
    override var fuse: Double { 40 }
    /// How long a hand has been on a pane that another has left, and the last window where there was one.
    private var alone = 0.0, met = -1
    /// Whether there is one to meet.
    var isAwaited: Bool { passengers[turn].palm > 0.7 }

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
        let half = barWidth / 2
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
                passenger.isShy = isHard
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
        touchHands(dt)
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
        tap(.medium)
    }

    override func down(_ p: CGPoint) { finger = p; if !isOnThePane(p) { no = 0.6 } }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    /// The window where one waits for a hand.
    private var turn: Int { min(WavingHand.windows - 1, Int(filled / 20)) }
    private var pitch: CGFloat { (barWidth - 16) / CGFloat(WavingHand.windows) }

    func pane(_ window: Int) -> CGPoint { CGPoint(x: W / 2 + 8 - barWidth / 2 + (CGFloat(window) + 0.5) * pitch, y: barY + 53) }

    private func isOnThePane(_ p: CGPoint) -> Bool { abs(p.x - pane(turn).x) < pitch / 2 && abs(p.y - pane(turn).y) < 62 }

    /// A hand is laid and stays for a moment: a mere tap is no goodbye.
    private func touchHands(_ dt: Double) {
        let one = passengers[turn]
        if let finger, isOnThePane(finger), one.palm > 0.7 {
            if held == 0 { tap() }
            held += dt
        } else {
            held = max(0, held - dt * 2)
        }
        if isHard {
            if one.palm > 0.7 { met = turn }
            alone = finger.map(isOnThePane) == true && met == turn && one.palm < 0.3 ? alone + dt : 0
            if alone > 0.4 { fall() }
        }
        one.warmth = CGFloat(min(1, held / 0.7))
        guard held >= 0.7 else { return }
        held = 0
        pass()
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
            one.wait(window == turn && !isWon, dt)
            one.lay(clock + Double(window) * 0.37, joy: joy, no: no)
        }
    }
}

/// Each has a head of their own; they wave, then lay a hand on the pane and wait for another.
private final class Passenger: UIView {
    /// How far up they have come to the window, from 0 to 1.
    var up: CGFloat = 0
    /// How much their hand is on the pane, and how warm another one has made it, from 0 to 1.
    private(set) var palm: CGFloat = 0
    var warmth: CGFloat = 0
    private var waited = 0.0
    /// In the hard version: they make one wait for it, keep their hand there for a while, take it away, and so on.
    var isShy = false
    private lazy var late = isShy ? Double.random(in: 1.1...3.2) : 1
    private static let stays = 1.6, goes = 1.0
    private let print = UIView(), halo: Shape
    private let light = UIView(), person = UIView(), head = UIView(), face = UIView()
    private let arm: Shape, hand: Shape, smile: Shape, oh: Shape

    init(_ index: Int, _ paint: Paint, _ wide: CGFloat) {
        let look = index % 6, cloth = index % 2 == 0 ? paint.fill : paint.mid, hair = paint.ink.over(paint.ground, index % 3 == 1 ? 0.3 : 0.5)
        arm = Shape(stroke: cloth, width: 12)
        hand = Shape(fill: paint.ink)
        smile = Shape(stroke: paint.ground, width: 2.4)
        oh = Shape(fill: paint.ground)
        halo = Shape(fill: paint.fill)
        super.init(frame: CGRect(x: 0, y: 0, width: wide * 2, height: 90))
        isUserInteractionEnabled = false
        clipsToBounds = true
        layer.cornerRadius = 12
        light.backgroundColor = paint.fill.over(paint.ground, 0.28)
        light.frame = bounds
        addSubview(light)
        halo.draw { $0.disc(0, -2, 34) }
        addSubview(halo)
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
        // In front of them, on the pane
        addSubview(print)
        func fingers(_ path: UIBezierPath) {
            for (x, top) in [(-7.5, -19), (-2.5, -24), (2.7, -23), (7.8, -16)] as [(CGFloat, CGFloat)] { path.line(x * 0.9, 2, x * 1.25, top) }
            path.line(-7, 9, -17, -2)
            path.line(-4, 6, 4, 6)
        }
        print.piece(stroke: cloth, width: 11) { $0.line(0, 16, -2, 44) }
        print.piece(stroke: paint.ground, width: 10.5, fingers)
        print.piece(stroke: paint.ink, width: 6.2, fingers)
        print.piece(fill: paint.ink) { $0.box(-10, -4, 10, 15, 8) }
        isHidden = true
    }

    /// Once they have waved for a while, the hand goes to the pane, if it is their turn.
    func wait(_ isTheirTurn: Bool, _ dt: Double) {
        waited = isTheirTurn ? waited + dt : 0
        let since = (waited - late).truncatingRemainder(dividingBy: Passenger.stays + Passenger.goes)
        palm = palm.towards(isTheirTurn && waited > late && (!isShy || since < Passenger.stays) ? 1 : 0, 10, dt)
        // It trembles before it leaves
        isLeaving = isShy && palm > 0.5 && since > Passenger.stays - 0.5
        if !isTheirTurn { warmth = warmth.towards(0, 6, dt) }
    }

    private var isLeaving = false

    required init?(coder: NSCoder) { nil }

    func lay(_ time: Double, joy: Double, no: Double) {
        isHidden = up < 0.01
        guard !isHidden else { return }
        light.alpha = up
        let isWaving = joy > 0 || palm < 0.1 && time.truncatingRemainder(dividingBy: 3.4) < 2
        let swing = isWaving ? CGFloat(sin(time * (joy > 0 ? 19 : 9))) * 0.42 : 0
        let turned = CGFloat(sin(no * 26) * 5 * no / 0.6) + (isWaving ? 0 : 2)
        let hop = joy > 0 ? -CGFloat(abs(sin(time * 11))) * 5 : 0
        // They are drawn from the origin of the train, which is above the window
        person.center = CGPoint(x: bounds.midX - 6 - 13 * palm, y: -8 + (1 - up) * 90 + hop)
        let elbow: CGFloat = isWaving ? 72 : 86, far = isWaving ? CGPoint(x: 33 + sin(swing) * 36, y: elbow - cos(swing) * 36) : CGPoint(x: 24, y: 104)
        arm.draw { $0.chain([(12, 88), (33, elbow), (far.x, far.y)]) }
        hand.center = CGPoint(x: far.x, y: far.y - 3)
        head.transform = .init(translationX: turned * 0.6, y: 0)
        face.transform = .init(translationX: turned * 1.5, y: 0)
        arm.isHidden = palm > 0.3
        hand.isHidden = palm > 0.3
        // It presses a little, again and again, as if to say: here
        let press = 1 + 0.05 * CGFloat(max(0, sin(time * 5))) * (1 - warmth)
        print.center = CGPoint(x: bounds.midX + 22 + (isLeaving ? CGFloat(sin(time * 50)) * 2.5 : 0), y: bounds.midY + 5 + (1 - palm) * 50)
        print.transform = .init(scaleX: 1.05 * press, y: 1.05 * press)
        print.alpha = palm
        halo.center = print.center
        halo.alpha = warmth * 0.9
        halo.transform = .init(scaleX: 0.3 + warmth * 0.9, y: 0.3 + warmth * 0.9)
        smile.isHidden = !isWaving && warmth < 0.2
        oh.isHidden = !smile.isHidden
    }
}
