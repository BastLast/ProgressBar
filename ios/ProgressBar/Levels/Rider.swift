import UIKit

/// One of those who take the lift of ExactSum, on their way from the landing, 0, to the lift, 1. Each is drawn from
/// between its feet. The number of the level is one of them: in its place it is only a number.
final class Rider: Grip {
    /// Who they are, and how wide they stand. Each walks in that many seconds.
    enum Kind: String {
        case hippo, giraffe, turtle, penguin, number

        var wide: CGFloat { switch self { case .hippo: return 98; case .giraffe: return 58; case .turtle: return 90; case .penguin: return 50; case .number: return 64 } }
        var seconds: CGFloat { switch self { case .hippo: return 0.6; case .giraffe: return 0.5; case .turtle: return 0.65; case .penguin: return 0.45; case .number: return 0.85 } }
        var sign: String { switch self { case .hippo: return "🦛 "; case .giraffe: return "🦒 "; case .turtle: return "🐢 "; case .penguin: return "🐧 "; case .number: return "" } }
        var tall: CGFloat { self == .giraffe ? 142 : self == .turtle ? 70 : 104 }
        /// Where a drop of sweat comes from.
        var brow: CGPoint { switch self { case .hippo: return CGPoint(x: 42, y: -104); case .giraffe: return CGPoint(x: 46, y: -138); case .turtle: return CGPoint(x: 52, y: -46); case .penguin: return CGPoint(x: 28, y: -66); case .number: return CGPoint(x: 38, y: -76) } }
    }

    struct Scene {
        let time: CGFloat, moved: CGPoint, look: CGPoint, hoping: CGFloat
        /// Whether the lift leaves without it.
        let isLeft, isCalm: Bool
    }

    static let behindTheDoors: CGFloat = 1, walking: CGFloat = 3

    let kind: Kind, weight: Int
    var isIn = false { didSet { accessibilityTraits = isIn ? [.button, .selected] : .button } }
    var way: CGFloat = 0
    var isAboard: Bool { way == 1 }
    /// Where it waits, where it stands in the lift, which depends on who else is there, and where its feet are.
    var home: CGFloat = 0, slot: CGFloat = 0, feet = CGPoint.zero
    /// Thrown out: in the air, then sorry for a while. And how flat it has just landed.
    var isThrown = false, sorry: CGFloat = 0, squash: CGFloat = 0

    private unowned let level: Level
    private let paint: Paint
    private let figure: UIView, body: UIView
    private var legs: [(view: UIView, side: CGFloat)] = [], wings: [(view: UIView, side: CGFloat)] = [], pupils: [(view: UIView, size: CGFloat)] = []
    /// What goes up when it looks up, and the eyes the number only has outside of its place.
    private var head: UIView?, neck: Shape?, eyes: UIView?
    private let drop: Shape

    init(_ kind: Kind, _ weight: Int, _ level: Level) {
        self.kind = kind
        self.weight = weight
        self.level = level
        paint = level.paint
        figure = UIView()
        drop = Shape(fill: level.paint.ink)
        body = figure.group()
        super.init(frame: .zero)
        sized(kind.wide + 12, kind.tall + 14)
        figure.isUserInteractionEnabled = false
        addSubview(figure)
        figure.at(bounds.midX, kind.tall)
        named(kind == .number ? "eight" : kind.rawValue)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = kind.sign + String(weight)
        draw()
        drop.draw { path in
            path.move(to: CGPoint(x: 0, y: -8))
            path.curve(6, 0, 5, 6, 0, 6)
            path.curve(-5, 6, -6, 0, 0, -8)
        }
        figure.addSubview(drop)
        level.add(self, 0, 0)
    }

    required init?(coder: NSCoder) { nil }

    override func accessibilityActivate() -> Bool { onStart?(center); return true }

    /// Only its drawing is moved by the finger, and only by itself.
    override func move(_ finger: CGPoint, _ time: TimeInterval) {}

    // MARK: How each is drawn

    private func shade(_ amount: CGFloat) -> UIColor { paint.ink.over(paint.ground, amount) }

    private func draw() {
        switch kind {
        case .hippo: drawHippo()
        case .giraffe: drawGiraffe()
        case .turtle: drawTurtle()
        case .penguin: drawPenguin()
        case .number: drawNumber()
        }
    }

    private func write(_ x: CGFloat, _ base: CGFloat, _ size: CGFloat, _ colour: UIColor) {
        let words = Text(String(weight), Fonts.heavy(size), colour).fit()
        words.isAccessibilityElement = false
        body.addSubview(words)
        // Put by the line it is written on
        words.at(x, base - size * 0.36)
    }

    private func leg(_ x: CGFloat, _ from: CGFloat, _ width: CGFloat, _ colour: UIColor, side: CGFloat) {
        let leg = body.group()
        leg.line(x, from, x, -width / 2, colour, width)
        legs.append((leg, side))
    }

    private func eye(_ on: UIView, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 6.5) {
        let eye = on.group(x, y)
        eye.disc(0, 0, size + 1.5, paint.ground)
        eye.disc(0, 0, size, paint.ink)
        pupils.append((eye.disc(0, 0, size * 0.46, paint.ground), size))
    }

    private func drawHippo() {
        let skin = shade(0.36)
        for side in [-1, 1] as [CGFloat] { leg(side * 24, -16, 22, skin, side: side) }
        body.box(-46, -78, 46, -8, round: 32, skin)
        write(0, -17, 30, paint.ink)
        for side in [-1, 1] as [CGFloat] {
            body.disc(side * 27, -99, 6.5, skin)
            body.disc(side * 15, -95, 12, skin)
        }
        body.box(-30, -98, 30, -66, round: 16, skin)
        for side in [-1, 1] as [CGFloat] { eye(body, side * 14, -97) }
        body.box(-36, -84, 36, -50, round: 17, shade(0.55), stroke: paint.ground, width: 2)
        for side in [-1, 1] as [CGFloat] { body.oval(side * 13 - 3.5, -77, side * 13 + 3.5, -72, paint.ground) }
        body.piece(stroke: paint.ground, width: 2.5) { $0.move(to: CGPoint(x: -10, y: -60)); $0.bend(0, -52, 10, -60) }
    }

    private func drawGiraffe() {
        for (index, x) in ([-18, -8, 9, 19] as [CGFloat]).enumerated() { leg(x, -42, 6.5, paint.fill, side: index % 2 == 0 ? 1 : -1) }
        body.line(-25, -66, -31, -50, paint.fill, 3.5)
        body.box(-28, -74, 28, -36, round: 15, paint.fill)
        neck = body.piece(fill: paint.fill) { _ in }
        for (x, y) in [(22, -84), (17, -98), (24, -108), (15, -76)] as [(CGFloat, CGFloat)] { body.disc(x, y, 3.6, paint.onFill.withAlphaComponent(0.35)) }
        let head = body.group(20, -124)
        for horn in [-3, 5] as [CGFloat] {
            head.line(horn, -6, horn, -14, paint.fill, 3)
            head.disc(horn, -15, 3, paint.ink)
        }
        head.oval(-18, -9, -4, -2, paint.fill)
        head.box(-8, -9, 24, 8, round: 8.5, paint.fill)
        eye(head, 4, -4, 5)
        head.disc(19, -2, 1.5, paint.onFill)
        self.head = head
        write(-1, -46, 24, paint.onFill)
    }

    private func drawPenguin() {
        let coat = shade(0.4)
        for side in [-1, 1] as [CGFloat] {
            let foot = body.group()
            foot.oval(side * 10 - 9, -6, side * 10 + 9, 1, paint.fill)
            legs.append((foot, side))
            let wing = body.group(side * 18, -40)
            wing.line(side * 2, 2, side * 2, 20, coat, 8)
            wings.append((wing, side))
        }
        body.box(-22, -70, 22, -3, round: 22, coat)
        body.box(-17, -46, 17, -5, round: 16, paint.ink)
        for side in [-1, 1] as [CGFloat] { eye(body, side * 8, -56, 5.5) }
        body.facet(paint.fill, (-5, -50), (5, -50), (0, -43))
        write(0, -16, 20, paint.ground)
    }

    private func drawTurtle() {
        let skin = shade(0.66)
        for side in [-1, 1] as [CGFloat] { leg(side * 22 - 4, -12, 12, skin, side: side) }
        body.line(-38, -12, -44, -8, skin, 5)
        body.line(28, -16, 37, -28, skin, 11)
        body.disc(36, -32, 9.5, skin)
        eye(body, 38, -35, 4.5)
        func shell(_ path: UIBezierPath) { path.move(to: CGPoint(x: -38, y: -12)); path.curve(-36, -66, 24, -66, 28, -12); path.close() }
        body.piece(stroke: paint.ground, width: 6, shell)
        body.piece(fill: paint.fill, shell)
        body.line(-38, -12, 28, -12, paint.onFill.withAlphaComponent(0.3), 3)
        write(-5, -21, 23, paint.onFill)
    }

    /// Its legs and its eyes: the rest is the number of the level itself.
    private func drawNumber() {
        for side in [-1, 1] as [CGFloat] {
            let leg = body.group()
            leg.line(side * 13, -18, side * 13, -3, paint.ink, 6)
            leg.line(side * 13, -3, side * 13 + 6, -3, paint.fill, 6)
            legs.append((leg, side))
        }
        let eyes = body.group()
        for side in [-1, 1] as [CGFloat] { eye(eyes, side * 11, 0, 9) }
        self.eyes = eyes
    }

    // MARK: How each moves

    func show(_ scene: Scene) {
        let isWalking = way > 0 && way < 1 && !isThrown, isBouncing = isWalking && !scene.isCalm
        let step = isBouncing ? sin(scene.time * (kind == .penguin ? 24 : 17)) : 0
        // It breathes, each at its own pace
        let breath = scene.isCalm ? 0 : sin(scene.time * 2.2 + kind.seconds * 17) * 0.012, flat = scene.isCalm ? 0 : squash * 0.2
        let waits = scene.hoping > 0.5 && isAboard
        let at = CGPoint(x: level.W / 2 + feet.x + scene.moved.x, y: level.barY + feet.y + scene.moved.y - abs(step) * 4)
        center = CGPoint(x: at.x, y: at.y - kind.tall + bounds.midY)
        layer.zPosition = isAboard ? Rider.behindTheDoors : Rider.walking
        let turn = isThrown && !scene.isCalm && kind != .giraffe ? (1 - way) * -2 * .pi : 0
        var pose = CGAffineTransform(translationX: 0, y: -40).rotated(by: turn).translatedBy(x: 0, y: 40)
        pose = pose.rotated(by: step * (kind == .penguin ? 9 : 3) * .pi / 180).scaledBy(x: 1 + flat - breath, y: 1 - flat + breath)
        // It holds its breath to make room
        body.transform = waits && kind == .hippo ? pose.scaledBy(x: 0.92, y: 1.02) : pose
        for leg in legs { leg.view.center = kind == .penguin ? CGPoint(x: 0, y: -max(0, step * leg.side) * 6) : CGPoint(x: step * leg.side * 4, y: 0) }
        for pupil in pupils { pupil.view.center = CGPoint(x: scene.look.x * pupil.size / 6.5, y: scene.look.y * pupil.size / 6.5) }
        for wing in wings {
            let wave = scene.isLeft && !scene.isCalm ? sin(scene.time * 16) * 0.5 + 1.2 : abs(step) * 0.4
            wing.view.transform = CGAffineTransform(rotationAngle: -wing.side * (12 + wave * 50) * .pi / 180)
        }
        // Its neck is longer when it looks up
        let stretch: CGFloat = waits ? 6 : 0
        head?.center = CGPoint(x: 20, y: -124 - stretch)
        neck?.draw { $0.chain([(6, -64), (15, -122 - stretch), (27, -122 - stretch), (28, -58)], closed: true) }
        if kind == .number { showNumber(at, pose, scene) }
        let fallen = ((1 - sorry) * 2.2).truncatingRemainder(dividingBy: 1)
        drop.isHidden = sorry == 0
        drop.at(kind.brow.x, kind.brow.y + (scene.isCalm ? 0 : fallen * 14)).alpha = scene.isCalm ? 1 : 1 - fallen
    }

    /// In its place it is only a number, but for a look down now and then, when it is waited for.
    private func showNumber(_ at: CGPoint, _ pose: CGAffineTransform, _ scene: Scene) {
        let isOut = way > 0, small = 1 - 0.12 * min(1, way * 4), since = scene.hoping - 2.5
        var peek: CGFloat = isOut || sorry > 0 ? 1 : 0
        if peek == 0 && since > 0 { peek = scene.isCalm ? 1 : max(0, min(1, sin(since.truncatingRemainder(dividingBy: 5) / 5 * 2 * .pi) * 3)) }
        legs.forEach { $0.view.isHidden = !isOut }
        eyes?.isHidden = peek == 0
        eyes?.center = CGPoint(x: 0, y: (isOut ? -12 : 0) - 73 * small + 5 - 9 * peek)
        let number = level.number, turned = pose.scaledBy(x: small, y: small)
        // Its middle, seen from its feet
        let middle = CGPoint(x: 0, y: (isOut ? -12 : 0) / small - 36).applying(turned)
        number.center = at + middle
        number.transform = turned
        number.layer.zPosition = layer.zPosition
    }
}
