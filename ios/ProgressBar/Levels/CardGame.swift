import UIKit

/// A duel: one card each. That of the fox is hidden under his paws; that of the player, this very screen, is face up, and
/// he will not play as long as he sees it. It is to be laid face down, as his. He then pushes his card forward as the bar
/// fills; turned up again, both are shown, and that of the player is worth one more.
///
/// HARDCORE: he plays when he pleases. The phone buzzes as he does, and the card is to be shown at once, or he has had a
/// look at it. See CardBuzz.
final class CardGame: Level {
    private lazy var fox = CardFox(self)
    private(set) lazy var buzz = CardBuzz()
    private var card: PlayingCard!
    private var isFaceDown = false
    /// How far the screen is from facing the floor, and how far the card has turned over: from 0 to 180 degrees.
    private var lean = 180.0
    private(set) var turned = 0.0
    /// Seconds since the win can be seen, and those spent waiting for it.
    private var won = 0.0, waited = 0.0
    private var middle: CGFloat { min(H - barY - 64, 170) }
    /// Between which slopes of the phone the card turns over, and from which one it is shown again.
    private static let rises = 105.0, lies = 30.0, seen = 75.0
    private static let scene = 1.6, patience = 4.0
    override var usesMotion: Bool { true }
    /// It would burn where nobody can see it.
    override var hasFuse: Bool { false }

    override func build() {
        fox.build()
        card = PlayingCard(self, 186, 118, number)
        number.textColor = paint.ground
        fox.table.addSubview(card)
        live(0)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        isFaceDown = motion.up.z < -0.87
        lean = acos(max(-1, min(1, -motion.up.z))) * 180 / .pi
    }

    override func tick(_ dt: Double) {
        if isHard { waitForTheBuzz(dt) } else { filled += dt * (isFaceDown ? 60 : -60) }
        live(dt)
    }

    private func waitForTheBuzz(_ dt: Double) {
        let event = buzz.step(dt, isFaceDown, isUp: lean > CardGame.seen)
        filled = event == .shown ? 100 : buzz.share * 99
        switch event {
        case .buzz:
            Sounds.shared.play(.hint)
            // Three times, to be felt through a table
            for beat in 0..<3 { after(Double(beat) * 0.11) { [weak self] in self?.tap(.heavy) } }
        case .peeked: fox.hasThrown = true; fall()
        default: break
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
        fox.worth = place - 1
        fox.step(CGFloat(dt), seen: CGFloat(1 - turned / 90).clamped(0, 1), pushes: won > 0 ? 1 : CGFloat(filled / 100), isShowing: won > 0.25, creeps: isHard && !isWon ? CGFloat(buzz.haste) : 0)
        // Higher over the table while it turns over, and a hop once it has won
        let lift = CGFloat(sin(turned * .pi / 180) * 30 + sin(min(1, won / 0.35) * .pi) * 14)
        card.center = CGPoint(x: 0, y: middle - lift)
        card.turn(turned)
    }

    /// Two notes going down, for who is no longer looking.
    private func moan() {
        Sounds.shared.play(.drop, degree: 2)
        after(0.17) { Sounds.shared.play(.drop) }
    }

    override func down(_ p: CGPoint) {
        move(p)
        if fox.isOnHisCard(fox.table.toStage(p)) { fox.tight = 1; tap() }
    }

    /// A finger on the card hides it, until he has found another way to look.
    override func move(_ p: CGPoint) {
        let p = fox.table.toStage(p)
        fox.covered = abs(p.x) < 93 && abs(p.y - middle) < 59 ? p.x : nil
    }

    override func up(_ p: CGPoint) { fox.covered = nil }
}
