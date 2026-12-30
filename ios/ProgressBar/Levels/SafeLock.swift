import simd
import UIKit

/// What is inside the door of SafeCracking, in degrees the phone is turned, clockwise. A notch hides on one side, the next
/// one on the other: nothing tells where, but the teeth felt on the way are closer and harder around it, and roll once
/// on it. Staying there for an instant draws a bolt. Going past it costs nothing, and going round and round wins nothing.
/// The same rule as `SafeLock` on Android.
struct SafeLock {
    /// How far the notches are from the middle, and the third from the first.
    static let low = 9.0, high = 17.0, apart = 3.0
    /// A notch is felt from this far; it is this wide on each side, and a little more for who already is on it.
    static let felt = 14.0, wide = 3.5, grace = 2.0
    /// Who searches for longer than that gets a wider notch, by so much a second, up to so much more.
    static let long = 12.0, widening = 0.15, wider = 3.0
    /// Seconds to stay, and those that each degree turned takes away: over 4.5 degrees a second, none is left.
    static let hold = 0.55, cost = 0.22, forgetting = 0.4, smoothing = 0.12, slack = 1.5
    /// Over `high` and `felt` together: no notch moves while it is felt.
    static let reach = 32.0, elsewhere = 22.0, settled = 2.5
    /// Degrees between two teeth, far from the notch and beside it, then seconds.
    static let sparse = 4.0, dense = 1.2, quickest = 0.045, roll = 0.07

    /// From the `middle`: on one side then the other, within easy reach, and never twice at the same place.
    let notches: [Double]
    /// Where the phone was comfortable: it follows who turns much further, or settles elsewhere.
    private(set) var middle = 0.0
    /// How many bolts are drawn, and how far the next one is, from 0 to 1.
    private(set) var drawn = 0, held = 0.0
    /// From 0, where nothing is felt, to 1, on the notch.
    private(set) var near = 0.0, isOn = false
    var isOpen: Bool { drawn == notches.count }

    /// The hand without what makes it tremble; and what it pulls along as by a slack rope: what trembles in place does
    /// not move it, what turns does.
    private var hand: Double?, rope = 0.0
    private var rest = 0.0, searching = 0.0, tooth = 0.0, sinceTooth = 0.0

    init() {
        let side: Double = Bool.random() ? 1 : -1, first = Double.random(in: SafeLock.low...SafeLock.high)
        var third = first
        while abs(third - first) < SafeLock.apart { third = .random(in: SafeLock.low...SafeLock.high) }
        notches = [side * first, -side * .random(in: SafeLock.low...SafeLock.high), side * third]
    }

    /// Lets the time pass with the phone turned that far; tells how hard a tooth is felt, from 0 for none to 1.
    mutating func turn(_ angle: Double, _ dt: Double) -> Double {
        guard !isOpen else { return 0 }
        let from = hand ?? angle, hand = from + (angle - from) * (1 - exp(-dt / SafeLock.smoothing))
        self.hand = hand
        let pulled = rope.clamped(hand - SafeLock.slack, hand + SafeLock.slack), moved = abs(pulled - rope)
        rope = pulled
        middle = middle.clamped(hand - SafeLock.reach, hand + SafeLock.reach)
        rest = max(0, rest + dt - moved)
        if rest > SafeLock.settled, abs(hand - middle) > SafeLock.elsewhere, abs(hand - middle - notches[drawn]) > SafeLock.felt { middle = hand }

        searching += dt
        let wide = SafeLock.wide + ((searching - SafeLock.long) * SafeLock.widening).clamped(0, SafeLock.wider)
        let distance = abs(hand - middle - notches[drawn])
        isOn = distance <= (held > 0 ? wide + SafeLock.grace : wide)
        near = isOn ? 1 : (1 - (distance - wide) / (SafeLock.felt - wide)).clamped(0, 1)
        held = max(0, held + (isOn ? (dt - moved * SafeLock.cost) / SafeLock.hold : -dt / SafeLock.forgetting))
        if held >= 1 {
            drawn += 1
            held = 0
            searching = 0
            isOn = false
            near = 0
            tooth = hand
            return 0
        }
        sinceTooth += dt
        let step = SafeLock.sparse + (SafeLock.dense - SafeLock.sparse) * near
        guard isOn ? sinceTooth >= SafeLock.roll : sinceTooth >= SafeLock.quickest && abs(hand - tooth) >= step else { return 0 }
        tooth = hand
        sinceTooth = 0
        return isOn ? 0.8 + 0.2 * held : 0.12 + 0.5 * near
    }
}
