import UIKit

/// The home screen of a phone, where `AppShortcut` is played: nothing is alive on it but the icon of the game, in the middle.
final class HomeScreen {
    static let middle: CGFloat = 96, cycle = 3.2
    private static let tip = CGPoint(x: 24, y: 126)
    private let stage: Scenery, paint: Paint
    let icon = UIView()
    private let bubble = UIView(), hand = UIView(), charge = Shape()
    private var rings: [UIView] = []
    private let isHard: Bool

    init(_ stage: Scenery, _ paint: Paint, isHard: Bool) {
        (self.stage, self.paint, self.isHard) = (stage, paint, isHard)
        buildHome()
        buildBattery()
        buildIcon()
        buildBubble()
        for _ in 0..<3 {
            let ring = stage.group(HomeScreen.tip.x, HomeScreen.tip.y)
            // Edged with the ground, to be seen over the icon too
            for (colour, width) in [(paint.ground, 11), (paint.ink, 5)] as [(UIColor, CGFloat)] { ring.disc(0, 0, 40, nil, stroke: colour, width: width) }
            rings.append(ring)
        }
        buildHand()
    }

    /// The picture behind the icons, hills and the sun going down; then those that are not ours.
    private func buildHome() {
        let right = stage.right + 10, low = stage.low + 10
        stage.disc(-stage.reach * 0.55, 150, 74, stage.shade(0.09))
        stage.piece(fill: stage.shade(0.06)) { path in
            path.move(to: CGPoint(x: -right, y: 170))
            path.bend(-right * 0.5, 90, -right * 0.2, 190, 40, 160)
            path.bend(right * 0.4, 110, right * 0.7, 140, right, 120)
            path.addLine(to: CGPoint(x: right, y: low))
            path.addLine(to: CGPoint(x: -right, y: low))
            path.close()
        }
        for (index, x) in ([-298, -214, -130, 130, 214, 298] as [CGFloat]).enumerated() {
            for row in 0..<2 {
                let one = stage.group(x, 54 + CGFloat(row) * 88)
                one.box(-29, -29, 29, 29, round: 14, stage.shade(0.17))
                glyph(one, (index * 5 + row * 3) % 6)
            }
        }
        for dot in -1...1 { stage.disc(CGFloat(dot) * 16, 212, 4, stage.shade(dot == 0 ? 0.7 : 0.25)) }
    }

    /// What the other icons are of: a camera, a letter, the sun, a tune, the time, a word.
    private func glyph(_ one: UIView, _ which: Int) {
        let grey = stage.shade(0.45)
        if which == 2 { one.disc(0, 0, 7, grey) }
        if which == 3 { one.disc(-11, 11, 5, grey); one.disc(7, 8, 5, grey) }
        one.piece(stroke: grey, width: 4) { path in
            switch which {
            case 0:
                path.box(-16, -9, 16, 13, 5)
                path.disc(0, 2, 5.5)
                path.line(-5, -13, 5, -13)
            case 1:
                path.box(-16, -11, 16, 11, 4)
                path.chain([(-13, -8), (0, 3), (13, -8)])
            case 2:
                for ray in 0..<8 { let angle = CGFloat(ray) * .pi / 4; path.line(cos(angle) * 12, sin(angle) * 12, cos(angle) * 17, sin(angle) * 17) }
            case 3: path.chain([(-7, 10), (-7, -11), (11, -14), (11, 7)])
            case 4:
                path.disc(0, 0, 15)
                path.chain([(0, -8), (0, 1), (6, 5)])
            default:
                path.box(-16, -13, 16, 8, 8)
                path.chain([(-8, 9), (-10, 17), (0, 9)])
            }
        }
    }

    /// As full as the bar.
    private func buildBattery() {
        let corner = stage.group(stage.reach - 24, stage.top + 26), grey = stage.shade(0.55)
        corner.box(-17, -8, 15, 8, round: 4, nil, stroke: grey, width: 3)
        corner.line(19, -3, 19, 3, grey, 3)
        corner.addSubview(charge)
        for arc in 1...3 { corner.piece(stroke: grey, width: 3) { $0.arc(-44, 7, CGFloat(arc) * 5.5, 225, 90) } }
    }

    private func buildIcon() {
        stage.addSubview(icon.at(0, HomeScreen.middle))
        icon.isUserInteractionEnabled = false
        icon.accessibilityIdentifier = "icon"
        let picture = UIImageView(image: UIImage(named: "icon")).sized(112, 112)
        picture.layer.cornerRadius = 26
        picture.layer.cornerCurve = .continuous
        picture.layer.borderColor = stage.shade(0.55).cgColor
        picture.layer.borderWidth = 4
        picture.clipsToBounds = true
        icon.addSubview(picture.at(0, 0))
        // Something is waiting there
        icon.disc(48, -48, 17, paint.ground)
        icon.disc(48, -48, 14, paint.fill)
        icon.piece(stroke: paint.onFill, width: 4) { $0.chain([(44.5, -52), (49, -55), (49, -41)]) }
    }

    /// What a long press is for: too small to be read, and gone with the finger.
    private func buildBubble() {
        func outline(_ path: UIBezierPath) {
            path.box(-170, -46, -12, 46, 14)
            path.chain([(-16, -12), (0, 0), (-16, 12)], closed: true)
        }
        bubble.piece(stroke: paint.ground, width: 8, outline)
        bubble.piece(fill: paint.ink, outline)
        for row in 0..<3 {
            let isOurs = isHard || row == 0, y = CGFloat(row) * 28 - 28
            bubble.disc(-152, y, 7, !isOurs ? stage.shade(0.45) : isHard || paint.fill == paint.ink ? paint.ground : paint.fill)
            if isHard {
                // Three of them, which are to be told apart
                bubble.addSubview(Text("? × ?", Fonts.heavy(21), paint.ground).fit().at(-92, y))
            } else {
                bubble.line(-132, y, isOurs ? -44 : -66 - CGFloat(row) * 12, y, isOurs ? paint.ground : stage.shade(0.6), 7)
            }
            if row > 0 { bubble.line(-158, y - 14, -24, y - 14, stage.shade(0.75), 1.5) }
        }
        bubble.isUserInteractionEnabled = false
        stage.addSubview(bubble.at(-62, HomeScreen.middle - 10))
    }

    private func buildHand() {
        hand.box(-19, -19, 19, 200, round: 19, paint.ground, stroke: paint.ground, width: 9)
        hand.box(-19, -19, 19, 200, round: 19, paint.ink)
        hand.box(-10, -13, 10, 11, round: 10, stage.shade(0.7))
        for y in [52, 60] as [CGFloat] { hand.line(-9, y, 9, y, stage.shade(0.6), 3) }
        // Its sleeve, long enough to come from under the screen whatever its height
        hand.box(-27, 112, 27, 380, round: 6, paint.ground)
        hand.box(-24, 116, 24, 380, round: 5, paint.fill)
        hand.isUserInteractionEnabled = false
        hand.transform = .init(rotationAngle: -0.56)
        stage.addSubview(hand)
    }

    /// A finger comes down on the icon, stays there while the waves of its long press spread, and goes up again.
    func live(_ time: Double, isAlone: Bool, isPressed: Bool, full: Double) {
        let way = CGFloat(time.truncatingRemainder(dividingBy: HomeScreen.cycle)), t = CGFloat(time)
        let up = way < 0.3 ? 1 - way / 0.3 : ((way - 2.5) / 0.3).clamped(0, 1)
        hand.isHidden = !isAlone
        hand.center = CGPoint(x: HomeScreen.tip.x + up * 24, y: HomeScreen.tip.y + up * 18)
        for (index, ring) in rings.enumerated() {
            let age = way - 0.3 - CGFloat(index) * 0.5, size = (14 + age * 66) / 40
            ring.alpha = isAlone && up == 0 && (0...1).contains(age) ? 1 - age : 0
            if ring.alpha > 0 { ring.transform = .init(scaleX: size, y: size) }
        }
        let held = isAlone && way > 0.3 ? 1 - up : 0, size = isPressed ? 0.92 : 1 - 0.05 * held
        icon.transform = CGAffineTransform(rotationAngle: sin(t * 30) * 0.024 * held).scaledBy(x: size, y: size)
        let open = isAlone ? ((way - 1.25) * 6).clamped(0, 1) * (1 - up) : 0
        bubble.isHidden = open == 0
        bubble.transform = .init(scaleX: 0.3 + 0.7 * open, y: 0.3 + 0.7 * open)
        let charged = CGFloat(full / 100)
        charge.shape.fillColor = (full > 0 ? paint.fill : stage.shade(0.55)).cgColor
        charge.isHidden = full == 0 && time.truncatingRemainder(dividingBy: 1.6) > 0.8
        charge.draw { $0.box(-13.5, -4.5, -9.5 + 21 * charged, 4.5, 1.5) }
    }
}
