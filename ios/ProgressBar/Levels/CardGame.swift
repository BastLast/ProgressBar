import UIKit

/// A game of cards for biscuits. Everybody keeps theirs face down, but for the player, whose card is this very screen:
/// the others lean over it and snigger. It is to be laid face down, as theirs. The card turns over as the phone does, and
/// the less they see of it, the less they laugh; no finger turns it. The biscuits are won once the phone is up again.
///
/// HARDCORE: three hands, of any length. The phone buzzes at the end of each, and the card is to be shown at once: a mouse
/// steals those left too long. See CardGameHard.
final class CardGame: Level {
    private lazy var players = CardPlayers(Scenery(self), Scenery(self, over: true), paint)
    private let card = UIView(), face = UIView(), shadow = UIView()
    private var back = UIView()
    private var isFaceDown = false
    /// How far the screen is from facing the floor, and how far the card has turned over: from 0 to 180 degrees.
    private var lean = 180.0
    private(set) var turned = 0.0
    /// Seconds since the biscuits are won, once that can be seen, and those spent waiting for it.
    private var won = 0.0, waited = 0.0
    private(set) lazy var hands = CardHands()
    private lazy var thief = CardThief(players.front, paint)
    /// How far out the mouse is: it shows itself at first.
    private var out = 1.0
    private var middle: CGFloat { min(H - barY - 80, 150) }
    private static let wide = CardPlayers.wide, high = CardPlayers.high
    /// Between which slopes of the phone the card turns over.
    private static let rises = 105.0, lies = 30.0
    /// From which one the card is shown again, between two hands.
    private static let seen = 75.0
    private static let scene = 1.3, patience = 4.0
    override var usesMotion: Bool { true }

    override func build() {
        let front = players.front, wide = CardGame.wide, high = CardGame.high
        for view in [shadow, card] { view.isUserInteractionEnabled = false; front.addSubview(view) }
        shadow.oval(-wide / 2, -9, wide / 2, 10, paint.ground.withAlphaComponent(0.5))
        back = players.cardBack(in: card, wide, high)
        card.addSubview(face)
        players.cardPaper(in: face, wide, high)
        number.textColor = paint.ground
        let large = face.group()
        large.addSubview(number.at(0, 0))
        large.transform = .init(scaleX: 0.92, y: 0.92)
        for half in 0...1 {
            let corner = face.group()
            corner.addSubview(Text(number.text ?? "", Fonts.heavy(17), paint.ground).fit().at(20 - wide / 2, 19 - high / 2))
            corner.disc(20 - wide / 2, 37 - high / 2, 4.5, paint.ground)
            corner.transform = .init(rotationAngle: .pi * CGFloat(half))
        }
        // Each pile over the card it is won beside
        if isHard { CardHands.cut(players.front, paint) }
        players.pileUp()
        live(0)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        isFaceDown = motion.up.z < -0.87
        lean = acos(max(-1, min(1, -motion.up.z))) * 180 / .pi
    }

    override func tick(_ dt: Double) {
        if isHard { playHands(dt) } else { filled += dt * (isFaceDown ? 60 : -60) }
        if !isEnded { live(dt) }
    }

    private func playHands(_ dt: Double) {
        let event = hands.step(dt, isFaceDown, isUp: lean > CardGame.seen)
        filled = hands.share * 100
        switch event {
        case .buzz: tap(.heavy); Sounds.shared.play(.hint)
        case .tick: tap(.light); Sounds.shared.play(.knock, share: 0.4, degree: 6)
        case .stolen: fall()
        case nil: break
        }
    }

    /// Nobody sees a phone that faces the table: the win waits for it to be up again, but not for ever.
    override func advance(_ dt: Double) {
        if isWon {
            lean = faceDown ? 0 : 180
            if won > 0 || !faceDown { won += dt } else { waited += dt }
            live(dt)
            if won < CardGame.scene && waited < CardGame.patience { return }
        }
        super.advance(dt)
    }

    private func live(_ dt: Double) {
        let before = turned
        turned += (((CardGame.rises - lean) / (CardGame.rises - CardGame.lies)).clamped(0, 1) * 180 - turned) * min(1, 10 * dt)
        if before < 90 && turned >= 90 { moan() }
        players.step(CGFloat(dt), seen: CGFloat(1 - turned / 90).clamped(0, 1), pot: CGFloat(filled / 100), won: CGFloat(won))
        // Higher over the table while it turns over, and a hop once it has won
        let angle = CGFloat(turned * .pi / 180), lift = sin(angle) * 34 + sin(CGFloat(min(1, won / 0.35)) * .pi) * 14
        var slant = CATransform3DIdentity
        slant.m34 = -1 / 648
        card.layer.sublayerTransform = CATransform3DRotate(slant, angle, 1, 0, 0)
        card.center = CGPoint(x: 0, y: middle - lift)
        face.isHidden = turned >= 90
        back.isHidden = !face.isHidden
        shadow.center = CGPoint(x: 0, y: middle + CardGame.high / 2 - 3)
        shadow.transform = .init(scaleX: 1 - lift / CardGame.wide, y: 1)
        players.stake(middle)
        guard isHard else { return }
        out += ((isWon ? 0 : time < 1.5 ? 0.5 : turned / 180) - out) * min(1, 8 * dt)
        thief.lurk(CGFloat(won > 0 ? 0 : out), CGFloat(time), from: CardGame.wide / 2 + 46, to: CardGame.wide / 2 - 6)
    }

    /// Two notes going down, for who is no longer looking.
    private func moan() {
        Sounds.shared.play(.drop, degree: 2)
        after(0.17) { Sounds.shared.play(.drop) }
    }

    override func down(_ p: CGPoint) {
        let p = players.front.toStage(p)
        if cover(p) { return }
        if players.touch(p) { tap() }
    }

    override func move(_ p: CGPoint) { cover(players.front.toStage(p)) }
    override func up(_ p: CGPoint) { players.covered = nil }

    /// A finger on the card hides it, until they have found another way to look.
    @discardableResult
    private func cover(_ p: CGPoint) -> Bool {
        let isOnCard = abs(p.x) < CardGame.wide / 2 && abs(p.y - middle) < CardGame.high / 2
        players.covered = isOnCard ? p.x : nil
        return isOnCard
    }
}
