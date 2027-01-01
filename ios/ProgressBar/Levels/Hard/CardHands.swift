import Foundation

/// What only the HARDCORE version of `CardGame` has: three hands, each as long as it pleases, which only the buzz ends.
/// Then the card is to be shown at once: the fox creeps nearer and nearer, and has a look under it.
struct CardHands {
    enum Event { case buzz, tick, shown, peeked }

    private static let count = 3
    /// What a hand lasts, when the first warning comes after it, and when it is too late.
    private static let length = 0.8...2.2, firstTick = 0.45, tooLate = 1.7

    private(set) var won = 0
    private var held = 0.0, lasts = Double.random(in: length), next = 0.0
    /// Seconds since the buzz, as long as the card is not shown.
    private(set) var late: Double?

    /// How near he is, from 0 to 1.
    var haste: Double { (late ?? 0) / CardHands.tooLate }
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
            return .shown
        }
        late = since + dt
        if since + dt > CardHands.tooLate { return .peeked }
        guard since + dt > next else { return nil }
        next += 0.06 + (CardHands.tooLate - next) * 0.2
        return .tick
    }
}
