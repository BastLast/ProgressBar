import UIKit

/// The one the player of `CardGame` plays against: across the table, which is the bar, both paws on his card.
final class CardFox {
    private static let size: CGFloat = 1.35, cardY: CGFloat = 51
    private static let ear = UIBezierPath.told("M -46 -12 Q -52 -46 -46 -66 Q -22 -58 -6 -38 Z")
    private static let innerEar = UIBezierPath.told("M -39 -32 Q -41 -46 -39 -54 Q -29 -49 -21 -41 Z")
    private static let face = UIBezierPath.told("M 0 -46 C 28 -46 48 -38 50 -12 L 62 10 C 44 18 32 42 0 42 C -32 42 -44 18 -62 10 L -50 -12 C -48 -38 -28 -46 0 -46 Z")
    private static let muzzle = UIBezierPath.told("M -60 9 C -36 2 -18 4 -10 8 Q 0 0 10 8 C 18 4 36 2 60 9 C 44 18 32 42 0 42 C -32 42 -44 18 -60 9 Z")
    private static let shoulders = UIBezierPath.told("M -62 110 C -62 52 -40 28 0 28 C 40 28 62 52 62 110 Z")
    private static let chest = UIBezierPath.told("M -22 110 Q -28 60 0 28 Q 28 60 22 110 Z")
    private static let laugh = UIBezierPath.told("M -15 22 Q 0 26 15 20 Q 12 37 0 37 Q -12 37 -15 22 Z")
    private static let smirk = UIBezierPath.told("M -13 26 Q 4 35 16 20")
    private static let doubt = UIBezierPath.told("M -12 29 Q -6 24 0 29 Q 6 34 12 29")
    private static let pout = UIBezierPath.told("M -11 32 Q 0 22 11 32")

    private unowned let level: Level
    private(set) lazy var table = Scenery(level, over: true)
    private var body: Picture!, paws: Picture!, card: PlayingCard!
    /// How much of the card of the player he sees, how far he has pushed his own, and how near he creeps: from 0 to 1.
    private var seen: CGFloat = 1, pushes: CGFloat = 0, creeps: CGFloat = 0
    /// Both cards are turned up: from 0 to 1, what he makes of it.
    private var beaten: CGFloat = 0, isShowing = false, cardTurned: CGFloat = 180
    /// Where a finger hides the card from him, if one does, and how far he has leaned to look round it.
    var covered: CGFloat?
    private var round: CGFloat = 0
    /// Seconds he still holds his card tighter.
    var tight: CGFloat = 0
    /// He has had a look: no need to play any more.
    var hasThrown = false
    /// What his card is worth.
    var worth = 0
    private var at = CGPoint(x: 0, y: -66), time: CGFloat = 0
    private var isDoubting: Bool { seen < 0.3 && creeps < 0.1 && !isShowing }
    private var isLaughing: Bool { seen > 0.6 && !isShowing && tight == 0 && sin(time * 1.5) > 0.1 }

    init(_ level: Level) { self.level = level }

    func build() {
        body = Picture(level, CGRect(x: -104, y: -108, width: 208, height: 270), behind: true) { [unowned self] in self.drawBody($0) }
        table.box(-3000, 8, 3000, 3000, table.shade(0.09))
        card = PlayingCard(level, 122, 70)
        table.addSubview(card)
        paws = Picture(level, CGRect(x: -150, y: -24, width: 300, height: 130)) { [unowned self] in self.drawPaws($0) }
        table.addSubview(paws)
        paws.center = CGPoint(x: 0, y: 41)
    }

    func isOnHisCard(_ p: CGPoint) -> Bool { abs(p.x) < 74 && abs(p.y - CardFox.cardY) < 44 }

    func step(_ dt: CGFloat, seen: CGFloat, pushes: CGFloat, isShowing: Bool, creeps: CGFloat) {
        time += dt
        (self.seen, self.isShowing) = (seen, isShowing)
        self.pushes = self.pushes.towards(pushes, 8, dt)
        self.creeps = self.creeps.towards(creeps, 10, dt)
        beaten = beaten.towards(isShowing ? 1 : 0, 7, dt)
        cardTurned = cardTurned.towards(isShowing ? 0 : 180, 9, dt)
        round = round.towards(covered.map { $0 < 0 ? 1 : -1 } ?? 0, 9, dt)
        tight = max(0, tight - dt)
        // He stretches to see over the card as it turns up, then sits back
        let over = sin(seen * .pi) * 14 + abs(round) * 8, low = 5 * seen * (1 - beaten) + 10 * creeps + 6 * beaten
        at = CGPoint(x: round * 62 + (seen < 0.3 ? sin(time * 1.4) * 7 * (1 - self.creeps) : 0), y: -66 - over + low + (isLaughing ? abs(sin(time * 15)) * 4 : 0))
        body.center = CGPoint(x: level.W / 2 + at.x, y: level.barY + at.y + 27)
        let hold = min(1, tight * 4)
        card.show(worth)
        card.turn(Double(cardTurned))
        card.center = CGPoint(x: sin(time * 50) * 2 * hold + (hasThrown ? 150 : 0), y: CardFox.cardY + self.pushes * 10 - hold * 7 + (hasThrown ? 8 : 0))
        card.transform = .init(rotationAngle: hasThrown ? 0.66 : 0)
        body.redraw()
        paws.redraw()
    }

    private func part(_ art: Picture, _ path: UIBezierPath, _ colour: UIColor) {
        art.stroke(path, art.paint.ground, 6)
        art.fill(path, colour)
    }

    /// Behind the table.
    private func drawBody(_ art: Picture) {
        let paint = art.paint, dark = paint.ground, size = CardFox.size + creeps * 0.12
        art.at(0, 0, scale: CGSize(width: size, height: size)) {
            part(art, CardFox.shoulders, paint.fill)
            part(art, CardFox.chest, paint.ink)
            art.at(0, 30, turn: round * 9 + (isDoubting ? sin(time * 1.4) * 4 : 0)) {
                art.at(0, -30) {
                    for side in [1, -1] as [CGFloat] {
                        art.at(-28 * side, -28, turn: -50 * beaten * side, scale: CGSize(width: side, height: 1)) {
                            art.at(28, 28) { part(art, CardFox.ear, paint.fill); art.fill(CardFox.innerEar, dark) }
                        }
                    }
                    part(art, CardFox.face, paint.fill)
                    art.stroke(CardFox.muzzle, dark, 4)
                    art.fill(CardFox.muzzle, paint.ink)
                    art.oval(-8, 8, 8, 18, dark)
                    if beaten > 0.4 { art.stroke(CardFox.pout, dark, 4) }
                    else if seen < 0.35 { art.stroke(CardFox.doubt, dark, 3.5) }
                    else if isLaughing { art.fill(CardFox.laugh, dark) }
                    else { art.stroke(CardFox.smirk, dark, 4) }
                    for side in [-1, 1] as [CGFloat] { art.at(side * 21, -14) { eye(art, side) } }
                }
            }
        }
    }

    /// On the card of the player, as long as he sees it; then here and there. One is enough to peep.
    private func eye(_ art: Picture, _ side: CGFloat) {
        let dark = art.paint.ground
        if (time * 0.31).truncatingRemainder(dividingBy: 1) < 0.035 || creeps > 0.1 && side < 0 { art.stroke(-8, 0, 8, 0, dark, 4); return }
        let size = 10.5 + creeps * 3, isBeaten = beaten > 0.4
        art.circle(0, 0, size, dark)
        art.circle(0, 0, size - 2.5, art.paint.ink)
        art.circle(isBeaten ? -3 * side : isDoubting ? sin(time * 1.4) * 4 : -round * 3, isBeaten || isDoubting ? 1 : 3.5, 4.5, dark)
        let tilt = side * (16 * seen * (1 - beaten) - 20 * (1 - seen) - 22 * beaten), up = -(1 - seen) * 4
        art.at(0, -13, turn: tilt) { art.stroke(-8, up, 8, up, dark, 4.5) }
    }

    /// Over the table: both paws on his card, which let go once it is turned.
    private func drawPaws(_ art: Picture) {
        let hold = min(1, tight * 4), y = CardFox.cardY + pushes * 10 - hold * 7, dark = art.paint.ground
        for side in [-1, 1] as [CGFloat] {
            // He drums with his fingers, for want of knowing
            let drum = isDoubting && side > 0 ? abs(sin(time * 9)) * 6 : 0, from = at.x * 0.5 + side * 76
            let to = CGPoint(x: side * (62 - hold * 16 + beaten * 34), y: y - 2 - drum - beaten * 12), paw = UIBezierPath(ovalIn: CGRect(x: to.x - 20, y: to.y - 11, width: 40, height: 28))
            art.stroke(from, -4, to.x, to.y, dark, 33)
            art.stroke(from, -4, to.x, to.y, art.paint.fill, 26)
            art.stroke(paw, dark, 5)
            art.fill(paw, art.paint.ink)
            for finger in [-6.5, 6.5] as [CGFloat] { art.stroke(to.x + finger, to.y + 5, to.x + finger, to.y + 14, dark, 3) }
        }
    }
}
