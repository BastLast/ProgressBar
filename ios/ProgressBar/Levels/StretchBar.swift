import UIKit

/// The bar is the bellows of an accordion, closed: two fingers that move apart open it from one end of its rail to
/// the other. Left alone it breathes a little, and a note comes out.
///
/// HARDCORE: it is to be played: open, shut, open, shut, open, without lifting a finger.
final class StretchBar: Level {
    private let stage = UIView(), body = UIView(), basses = UIView(), keyboard = UIView()
    private let lit = Shape(), dark = Shape(), edging = Shape()
    private var notes: [(view: UIView, x: CGFloat, age: Double)] = []
    private var clock = 0.0, silent = 1.0, sung = 0
    /// How far it is open, from 0 to 1, and how fast that changes; how far a single finger drags it.
    private var open: CGFloat = 0, speed: CGFloat = 0, dragged: CGFloat = 0, from: CGFloat?

    /// How many of the moves of the tune are done, in the hard version, out of five; and how far the fingers want it open.
    private(set) var played = 0
    private var wanted = 0.0
    private static let tune = 5
    private var moves: [Shape] = []
    override var fuse: Double { 25 }

    private static let closed: CGFloat = 44, long: CGFloat = 78, high: CGFloat = 74, folds = 9, breath = 2.6
    /// From its middle to where the bellows end.
    private var half: CGFloat { StretchBar.closed + open * (barWidth / 2 - StretchBar.long - StretchBar.closed) }
    /// The ends turn as it opens, and are upright again once it is as long as its rail.
    private var lean: CGFloat { max(0, 0.3 * open * (1 - open)) }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + 116
        stage.isUserInteractionEnabled = false
        add(stage, W / 2, barY + 116)
        stage.piece(fill: paint.track) { [barWidth] in $0.box(-barWidth / 2, -8, barWidth / 2, 8, 8) }
        stage.addSubview(body)
        lit.shape.fillColor = paint.fill.cgColor
        dark.shape.fillColor = paint.fill.over(paint.ground, 0.62).cgColor
        edging.shape.fillColor = nil
        edging.shape.strokeColor = paint.pale.cgColor
        edging.shape.lineWidth = 4
        for view in [dark, lit, edging, basses, keyboard] { body.addSubview(view) }
        let long = StretchBar.long, high = StretchBar.high
        for (end, left) in [(basses, -long), (keyboard, 0)] {
            end.piece(fill: paint.ground) { $0.box(left - 3, -high - 3, left + long + 3, high + 3, 17) }
            end.piece(fill: paint.ink) { $0.box(left, -high, left + long, high, 14) }
        }
        basses.piece(fill: paint.ground) { path in
            for row in 0..<6 { for column in 0..<3 { path.disc(-52 + CGFloat(column * 17 + row % 2 * 3), -52.5 + CGFloat(row * 21), 5) } }
        }
        keyboard.piece(stroke: paint.ground, width: 5) { path in
            for slot in 0..<5 { path.line(12, -44 + CGFloat(slot * 22), 24, -44 + CGFloat(slot * 22)) }
        }
        // Seven white keys and the black ones between them
        let joints = (1...6).map { (key: $0, y: -high + CGFloat($0) * high * 2 / 7) }
        keyboard.piece(stroke: paint.ground, width: 2.7) { path in
            path.line(36, 1 - high, 36, high - 1)
            for joint in joints { path.line(36, joint.y, long, joint.y) }
        }
        keyboard.piece(fill: paint.ground) { path in
            for joint in joints where joint.key != 3 { path.box(36, joint.y - 5.5, 57, joint.y + 5.5) }
        }
        if isHard { writeTune() }
        lay()
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(stretch)))
    }

    @objc private func stretch(_ pinch: UIPinchGestureRecognizer) {
        from = nil
        switch pinch.state {
        // How much further apart the fingers end up: from a thumb's width to most of the screen
        case .began, .changed: if question == nil { stretched(Double(pinch.scale - 1) / 1.5 * 100) }
        default: released()
        }
    }

    /// In hundredths of its rail.
    func stretched(_ far: Double) {
        wanted = far.clamped(0, 100)
        guard isHard else { filled = far; return }
        if played < StretchBar.tune, played % 2 == 0 ? wanted >= 95 : wanted <= 35 {
            played += 1
            tap(.medium)
            filled = Double(played * 100 / StretchBar.tune)
        }
    }

    func released() {
        wanted = 0
        if isHard && played > 0 { fall() } else { filled = 0 }
    }

    /// What is to be played, over the bellows: out, in, and so on, each lit once it is done.
    private func writeTune() {
        for move in 0..<StretchBar.tune {
            let group = stage.group((CGFloat(move) - 2) * 62, -120), isOut = move % 2 == 0
            moves.append(group.piece(stroke: paint.ink, width: 5) { path in
                for side in [-1, 1] as [CGFloat] { path.chain([(side * (isOut ? 6 : 20), -8), (side * (isOut ? 20 : 6), 0), (side * (isOut ? 6 : 20), 8)]) }
            })
            moves[move].shape.fillColor = nil
        }
    }

    private func showTune() {
        for (index, move) in moves.enumerated() {
            move.shape.strokeColor = (index < played ? paint.fill : index == played ? paint.ink : paint.ink.over(paint.ground, 0.35)).cgColor
            let beat = index == played ? 1 + CGFloat(abs(sin(clock * 4))) * 0.25 : 1
            move.transform = .init(scaleX: beat, y: beat)
        }
    }

    override func down(_ p: CGPoint) { from = p.x }
    override func move(_ p: CGPoint) { if let from { dragged = ((p.x - from) * 0.16).clamped(-60, 60) } }
    override func up(_ p: CGPoint) { from = nil }

    /// It goes on opening once the level is won.
    override func advance(_ dt: Double) { super.advance(dt); if isWon { live(dt) } }
    override func tick(_ dt: Double) { live(dt) }

    private func live(_ dt: Double) {
        clock += dt
        showTune()
        let breath = wanted == 0 ? 0.035 * (1 - cos(clock * 2 * .pi / StretchBar.breath)) : 0, step = CGFloat(min(dt, 0.03))
        speed += ((CGFloat(max(wanted / 100, breath)) - open) * 260 - speed * 22) * step
        open += speed * step
        if from == nil { dragged = dragged.towards(0, 9, dt) }
        silent -= dt
        if silent < 0 && speed > 0.03 { sing() }
        for index in notes.indices {
            notes[index].age += dt
            let (view, x, age) = notes[index], gone = CGFloat(age / 1.5)
            view.transform = CGAffineTransform(translationX: x + dragged + CGFloat(sin(age * 4)) * 7, y: -84 - gone * 74).scaledBy(x: 0.7 + gone * 0.5, y: 0.7 + gone * 0.5)
            view.alpha = min(1, 1.6 * (1 - gone))
        }
        for one in notes where one.age > 1.5 { one.view.removeFromSuperview() }
        notes.removeAll { $0.age > 1.5 }
        lay()
    }

    private func sing() {
        silent = wanted == 0 ? StretchBar.breath * 0.7 : 0.09
        sung += 1
        // Opened, it climbs; left alone, it only sighs
        Sounds.shared.play(.accordion, share: wanted == 0 ? 0.45 : 1, degree: wanted == 0 ? sung % 2 * 2 : Int(open * 6))
        let note = UIView(), x = max(84, half * (0.35 + 0.6 * abs(CGFloat(sin(clock * 37)))))
        stage.insertSubview(note, belowSubview: body)
        note.piece(fill: paint.fill) { $0.disc(0, 0, 8, 6); $0.apply(.init(rotationAngle: -0.35)) }
        note.piece(stroke: paint.fill, width: 3.5) { $0.line(6, -2, 6, -32) }
        if sung % 3 != 1 { note.piece(stroke: paint.fill, width: 5) { $0.line(6, -32, 17, -22) } }
        note.alpha = 0
        notes.append((note, sung % 2 == 1 ? x : -x, 0))
    }

    /// The edge of a fold of the bellows, on its upper side, 1, or its lower one.
    private func edge(_ fold: Int, _ side: CGFloat) -> (CGFloat, CGFloat) {
        let along = CGFloat(fold) / CGFloat(StretchBar.folds) - 1, angle = along * lean, high: CGFloat = fold % 2 == 0 ? 57 : 68
        return (along * half + side * sin(angle) * high, -side * cos(angle) * high)
    }

    private func lay() {
        let last = StretchBar.folds * 2
        // One side of each pleat is in the light, the other is not
        for (shape, first) in [(dark, 0), (lit, 1)] {
            shape.draw { path in
                for fold in stride(from: first, to: last, by: 2) { path.chain([edge(fold, 1), edge(fold + 1, 1), edge(fold + 1, -1), edge(fold, -1)], closed: true) }
            }
        }
        edging.draw { path in for side in [1, -1] as [CGFloat] { path.chain((0...last).map { edge($0, side) }) } }
        body.transform = .init(translationX: dragged, y: 0)
        basses.transform = CGAffineTransform(translationX: -half, y: 0).rotated(by: -lean)
        keyboard.transform = CGAffineTransform(translationX: half, y: 0).rotated(by: lean)
    }
}
