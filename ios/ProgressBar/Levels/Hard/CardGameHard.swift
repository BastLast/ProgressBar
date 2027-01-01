import UIKit

/// What only the HARDCORE version of `CardGame` has: three hands, each as long as it pleases, which only the buzz ends.
/// Then the card is to be shown again at once, or it goes: a mouse lies in wait under the table for a card nobody looks at.
struct CardHands {
    enum Event { case buzz, tick, stolen }

    private static let count = 3
    /// What a hand lasts, when the first warning comes after it, and when it is too late.
    private static let length = 0.8...2.2, firstTick = 0.45, tooLate = 1.7

    private var won = 0, held = 0.0, lasts = Double.random(in: length), next = 0.0
    /// Seconds since the buzz, as long as the card is not shown.
    private(set) var late: Double?

    /// How full all that makes the bar.
    var share: Double { (Double(won) + (late == nil ? held / lasts : 1)) / Double(CardHands.count) }

    mutating func step(_ dt: Double, _ isFaceDown: Bool, isUp: Bool) -> Event? {
        guard let since = late else {
            held = isFaceDown ? held + dt : max(0, held - dt * 2)
            guard held >= lasts else { return nil }
            late = 0
            next = CardHands.firstTick
            return won < CardHands.count - 1 ? .buzz : nil
        }
        if isUp {
            won += 1
            held = 0
            lasts = .random(in: CardHands.length)
            late = nil
            return nil
        }
        late = since + dt
        if since + dt > CardHands.tooLate { return .stolen }
        guard since + dt > next else { return nil }
        next += 0.06 + (CardHands.tooLate - next) * 0.2
        return .tick
    }

    /// The bar is cut in as many pieces as there are hands.
    static func cut(_ scene: Scenery, _ paint: Paint) {
        for cut in 1..<count {
            let x = scene.reach * (2 * CGFloat(cut) / CGFloat(count) - 1)
            // Under the paws
            scene.sendSubviewToBack(scene.line(x, -7, x, 7, paint.ground, 5))
        }
    }
}

/// The mouse, from its ears, all that is seen of it, to its paw on the card.
final class CardThief {
    private let scene: Scenery, body: UIView, edge: Shape, arm: Shape, paw: Shape

    init(_ scene: Scenery, _ paint: Paint) {
        self.scene = scene
        let grey = scene.shade(0.62)
        body = scene.group()
        for side in [-20, 20] as [CGFloat] {
            body.disc(side, -21, 17, paint.ground)
            body.disc(side, -21, 13.5, grey)
            body.disc(side, -21, 7, paint.fill)
        }
        func head(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -27, y: -2))
            path.addCurve(to: CGPoint(x: 27, y: -2), controlPoint1: CGPoint(x: -26, y: -32), controlPoint2: CGPoint(x: 26, y: -32))
            path.addCurve(to: CGPoint(x: 0, y: 27), controlPoint1: CGPoint(x: 22, y: 16), controlPoint2: CGPoint(x: 8, y: 26))
            path.addCurve(to: CGPoint(x: -27, y: -2), controlPoint1: CGPoint(x: -8, y: 26), controlPoint2: CGPoint(x: -22, y: 16))
            path.close()
        }
        body.piece(stroke: paint.ground, width: 7, head)
        body.oval(-26, 22, 26, 90, grey)
        body.piece(fill: grey, head)
        // Masked, as thieves are
        body.box(-26, -13, 26, 6, round: 9, paint.ground)
        for side in [-11, 11] as [CGFloat] {
            body.disc(side, -4, 6.5, paint.ink)
            body.disc(side - 3, -5, 3, paint.ground)
        }
        body.disc(0, 24, 5.5, paint.fill)
        edge = Shape(stroke: paint.ground, width: 18)
        arm = Shape(stroke: grey, width: 11)
        scene.addSubview(edge)
        scene.addSubview(arm)
        paw = scene.disc(0, 0, 9, paint.fill)
    }

    /// Out from 0 to 1.
    func lurk(_ out: CGFloat, _ time: CGFloat, from x: CGFloat, to card: CGFloat) {
        let low = scene.low, reach = max(0, (out - 0.5) * 2), tip = CGPoint(x: x - 24 + (card - x + 24) * reach, y: low - 22 - 12 * reach)
        body.center = CGPoint(x: x + sin(time * 17) * out, y: low + 16 - out * 50)
        for line in [edge, arm] {
            line.isHidden = reach == 0
            line.draw { $0.move(to: CGPoint(x: x - 24, y: low + 4)); $0.addLine(to: tip) }
        }
        paw.isHidden = reach == 0
        paw.center = tip
    }
}
