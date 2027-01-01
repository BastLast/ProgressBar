import Foundation

/// What only the HARDCORE version of `CardGame` has: the fox plays when he pleases, and the phone buzzes as he does. The
/// card is then to be shown at once, before he has had a look under it.
struct CardBuzz {
    enum Event { case buzz, shown, peeked }

    private static let length = 2.5...6.5, tooLate = 1.0

    private var held = 0.0, lasts = Double.random(in: length)
    /// Seconds since the buzz, as long as the card is not shown.
    private(set) var late: Double?

    /// How near he is, from 0 to 1.
    var haste: Double { (late ?? 0) / CardBuzz.tooLate }
    /// How full all that makes the bar.
    var share: Double { late == nil ? held / lasts : 1 }

    mutating func step(_ dt: Double, _ isFaceDown: Bool, isUp: Bool) -> Event? {
        guard let since = late else {
            held = isFaceDown ? held + dt : max(0, held - dt * 4)
            guard held >= lasts else { return nil }
            late = 0
            return .buzz
        }
        if isUp { return .shown }
        late = since + dt
        return since + dt > CardBuzz.tooLate ? .peeked : nil
    }
}
