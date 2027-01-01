import UIKit

/// The telegraph of `SecretSignals`, around a button that is not its own. Its origin is the middle of the wire.
final class Telegraph: UIView {
    /// How frightened the birds are, from 0 to 1.
    var fright = 0.0
    private let paint: Paint, W: CGFloat
    private let desk = UIView(), lever = UIView(), wheel = UIView(), paper = Shape(), holes = Shape(), ink = Shape(), old = Shape(), steam = Shape()
    private var birds: [(body: UIView, head: UIView, wing: Shape, legs: UIView, x: CGFloat)] = []
    private var telegrams: [UIView] = []
    private var clock = 0.0, tornFor = 9.0, flown: CGFloat = 0, tilt: CGFloat = 0
    /// How much paper came out, where it was last torn, and what is printed on it since.
    private var fed: CGFloat = 1000, torn: CGFloat = 0, marks: [(from: CGFloat, to: CGFloat)] = [], wasPrinting = false
    /// Where the paper is printed, and the lever turns, left of the button.
    private static let needle: CGFloat = -168, pivot: CGFloat = -92, dot: CGFloat = 13

    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    init(_ paint: Paint, _ W: CGFloat, _ H: CGFloat, _ wire: CGFloat, _ button: CGFloat) {
        self.paint = paint
        self.W = W
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        for side in [-1, 1] as [CGFloat] { pole(side * (wire / 2 - 14), side, H) }
        for x in [150, 192] as [CGFloat] { bird(x) }
        addSubview(desk.at(0, button))
        buildPaper()
        buildCup()
        for index in 0..<3 { telegram(210 + CGFloat(index) * 17, 84 - 6 * CGFloat(index), -7 + CGFloat(index) * 6) }
        desk.piece(fill: shade(0.2)) { $0.box(-W, 84, W, H) }
        desk.piece(fill: shade(0.42)) { $0.box(-W, 84, W, 89) }
        buildKey()
    }

    required init?(coder: NSCoder) { nil }

    private func pole(_ x: CGFloat, _ side: CGFloat, _ H: CGFloat) {
        let wood = shade(0.22)
        // Not behind the bar, which may be seen through
        piece(fill: wood) { $0.box(x - 7, -34, x + 7, -8, 3); $0.append(UIBezierPath(rect: CGRect(x: x - 7, y: 8, width: 14, height: H))) }
        piece(fill: wood) { $0.box(x - 34, -24, x + 34, -14, 4) }
        // The other wires go on without the bar
        piece(stroke: wood, width: 2.5) { for pot in [-26, 26] as [CGFloat] { $0.line(x + pot, -32, x + pot + side * 90, -22) } }
        piece(fill: shade(0.5)) { for pot in [-26, 26] as [CGFloat] { $0.box(x + pot - 5, -38, x + pot + 5, -23, 4) } }
    }

    private func bird(_ x: CGFloat) {
        let feathers = shade(0.66), body = part(x, -8), legs = body.part(), head = UIView(), wing = Shape(stroke: shade(0.45), width: 6)
        legs.piece(stroke: feathers, width: 2) { $0.line(-3, -5, -3, 0); $0.line(4, -5, 4, 0) }
        body.piece(fill: feathers) { path in
            path.move(to: CGPoint(x: -26, y: -5))
            path.addQuadCurve(to: CGPoint(x: 4, y: -22), controlPoint: CGPoint(x: -10, y: -24))
            path.addQuadCurve(to: CGPoint(x: 13, y: -9), controlPoint: CGPoint(x: 18, y: -20))
            path.addQuadCurve(to: CGPoint(x: -10, y: -6), controlPoint: CGPoint(x: 4, y: -1))
            path.close()
        }
        body.addSubview(head.at(9, -24))
        head.piece(fill: feathers) { $0.disc(0, 0, 8) }
        head.piece(stroke: paint.fill, width: 4) { $0.line(7, 0, 12, 1) }
        head.piece(fill: paint.ground) { $0.disc(3, -2, 1.8) }
        body.addSubview(wing)
        birds.append((body, head, wing, legs, x))
    }

    private func buildPaper() {
        let needle = Telegraph.needle, pale = shade(0.82)
        for (shape, colour) in [(old, pale), (paper, pale), (holes, paint.ground)] {
            shape.shape.fillColor = colour.cgColor
            desk.addSubview(shape)
        }
        old.draw { [W] in $0.box(-W / 2 - 60, 10, needle - 12, 34) }
        ink.shape.strokeColor = paint.ground.cgColor
        ink.shape.lineWidth = 7
        desk.addSubview(ink)
        desk.piece(stroke: shade(0.3), width: 9) { $0.line(needle, -34, needle, 74) }
        desk.piece(stroke: pale, width: 3) { $0.line(needle + 32, -34, needle + 5, 20) }
        let reel = desk.part(needle, -34)
        reel.piece(fill: pale, stroke: paint.ground, width: 3) { $0.disc(0, 0, 34.5) }
        reel.piece(stroke: paint.mid, width: 2) { $0.disc(0, 0, 26.5); $0.disc(0, 0, 20) }
        reel.piece(fill: paint.fill) { $0.disc(0, 0, 14) }
        reel.addSubview(wheel)
        wheel.piece(stroke: paint.onFill, width: 3) { path in
            for way in 0..<3 { let angle = CGFloat(way) * .pi / 3; path.line(-10 * cos(angle), -10 * sin(angle), 10 * cos(angle), 10 * sin(angle)) }
        }
        desk.piece(fill: shade(0.45)) { $0.disc(needle, 22, 9) }
    }

    /// The button is the knob of its lever, whose other end goes up and prints.
    private func buildKey() {
        let brass = shade(0.6), needle = Telegraph.needle, pivot = Telegraph.pivot
        desk.piece(fill: shade(0.34)) { $0.box(needle - 32, 70, 62, 84, 5) }
        desk.piece(stroke: brass, width: 14) { $0.line(0, 65, 0, 70) }
        let spring: [CGFloat] = [-34, -28, -40, -28, -40, -28, -40]
        desk.piece(stroke: shade(0.45), width: 2.5) { $0.chain(spring.enumerated().map { ($1, 70 - CGFloat($0) * 3.1) }) }
        desk.piece(fill: shade(0.45)) { $0.chain([(pivot - 15, 70), (pivot - 5, 44), (pivot + 5, 44), (pivot + 15, 70)], closed: true) }
        desk.addSubview(lever.at(pivot, 48))
        let left = needle + 2 - pivot, right = 2 - pivot
        lever.piece(stroke: paint.ground, width: 13) { $0.line(left, 0, right, 0) }
        lever.piece(stroke: brass, width: 8) { $0.line(left, 0, right, 0) }
        lever.piece(stroke: brass, width: 5) { $0.line(left, 0, left, -8) }
        lever.piece(stroke: brass, width: 14) { $0.line(-pivot, -8, -pivot, 0) }
        desk.piece(fill: paint.ground) { $0.disc(pivot, 48, 5) }
    }

    private func buildCup() {
        let cup = desk.part(122, 84)
        cup.piece(stroke: shade(0.7), width: 5) { $0.disc(28, -24, 12, 11) }
        cup.piece(fill: shade(0.7)) { $0.box(-23, -44, 25, 0, 9) }
        cup.piece(fill: paint.fill) { $0.append(UIBezierPath(rect: CGRect(x: -23, y: -30, width: 48, height: 8))) }
        steam.shape.fillColor = nil
        steam.shape.strokeColor = paint.ink.withAlphaComponent(0.3).cgColor
        steam.shape.lineWidth = 3.5
        cup.addSubview(steam)
    }

    /// One for each message that was sent back whole.
    private func telegram(_ x: CGFloat, _ y: CGFloat, _ turned: CGFloat) {
        let place = desk.part(x, y), one = place.part()
        place.transform = .init(rotationAngle: turned * .pi / 180)
        one.piece(fill: shade(0.85), stroke: paint.ground, width: 2.5) { $0.box(0, -56, 84, 0, 5) }
        one.piece(stroke: paint.ground, width: 3) { $0.chain([(5, -52), (42, -24), (79, -52)]) }
        one.piece(fill: paint.fill) { $0.disc(42, -23, 7) }
        one.alpha = 0
        telegrams.append(one)
    }

    func tear() {
        torn = fed
        tornFor = 0
        marks = []
    }

    func live(_ dt: Double, isDown: Bool, isListening: Bool, sent: Int) {
        let step = CGFloat(dt), dot = Telegraph.dot, isPrinting = isDown && isListening
        clock += dt
        tilt = tilt.towards(isDown ? 1 : 0, 30, dt)
        if isPrinting && !wasPrinting { marks.append((fed, fed + dot)) }
        wasPrinting = isPrinting
        if !isListening { fed += step * 46 } else if isPrinting { fed += step * 105 } else if let last = marks.last { fed = fed.towards(max(fed, last.to + dot * 1.4), 10, dt) }
        if isPrinting, let last = marks.indices.last { marks[last].to = max(marks[last].to, fed) }
        tornFor += dt
        fright = max(0, fright - dt * 2)
        if sent > 2 { flown += step }
        for (index, one) in telegrams.enumerated() {
            one.alpha = one.alpha.towards(index < sent ? 1 : 0, 9, dt)
            one.transform = .init(translationX: 0, y: (1 - one.alpha) * 60)
        }
        layPaper()
        layBirds()
        lever.transform = .init(rotationAngle: (tilt * 5 - 1.5) * .pi / 180)
        wheel.transform = .init(rotationAngle: (fed * 0.0305).truncatingRemainder(dividingBy: 2 * .pi))
        steam.draw { path in
            for wisp in 0..<2 {
                let x = CGFloat(-7 + wisp * 16)
                path.chain((0...6).map { up in (x + CGFloat(sin(Double(up) * 1.1 - clock * 2.4 + Double(wisp))) * 1.1 * CGFloat(up), -52 - CGFloat(up) * 5) })
            }
        }
    }

    /// From the needle to the side of the screen, or to where it was last torn.
    private func layPaper() {
        let needle = Telegraph.needle, edge = -W / 2 - 60, end = max(edge, needle - (fed - torn))
        paper.draw { $0.append(UIBezierPath(rect: CGRect(x: end, y: 10, width: needle - end, height: 24))) }
        holes.draw { path in
            for hole in stride(from: needle - fed.truncatingRemainder(dividingBy: 14), to: end + 3, by: -14) { path.disc(hole, 14, 1.6) }
        }
        ink.draw { path in
            for mark in marks {
                let from = needle - (fed - mark.from) + 3, to = min(needle, needle - (fed - mark.to)) - 3
                path.line(from, 25, max(from + 0.1, to), 25)
            }
        }
        let gone = CGFloat(tornFor)
        old.alpha = max(0, 1 - gone / 0.6)
        old.transform = .init(translationX: -gone * 260, y: gone * gone * 300)
    }

    /// They sit on the wire, look about, jump at a mistake, and leave with the last message.
    private func layBirds() {
        for (index, bird) in birds.enumerated() {
            let time = clock + Double(index) * 1.7, up = flown * 260 + CGFloat(sin(fright * .pi)) * 16, isUp = up > 1
            bird.body.center = CGPoint(x: bird.x + flown * 300, y: -8 - up)
            bird.legs.isHidden = isUp
            bird.head.transform = .init(scaleX: time.truncatingRemainder(dividingBy: 3.1) < 1.9 ? 1 : -1, y: 1)
            let beat = CGFloat(sin(time * 34)) * 16
            bird.wing.draw { isUp ? $0.line(-3, -16, -12, -18 - beat) : $0.line(-3, -14, -14, -8) }
        }
    }
}
