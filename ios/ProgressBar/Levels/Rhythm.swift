import UIKit

/// Follow the rhythm: once on the right, twice on the left, over and over. It may be joined at any beat. A stand full of
/// people follows it: see `DrumStand`.
///
/// In the hard version a third drum wants three strokes, either way round, and nobody waits long for the next stroke.
final class Rhythm: Level {
    /// The last presses since the last mistake, as many as the rhythm has.
    private var played = ""
    /// Seconds since the last of them, in the hard version.
    private var since = 0.0
    private lazy var stand = DrumStand(self, behind: true)
    override var fuse: Double { 25 }
    private static let late = 1.0

    override func build() {
        var signs = [("— —", "left"), ("—", "right")]
        if isHard {
            signs.insert(("— — —", "third"), at: 1)
            stand.places = [-170, 0, 170]
            stand.strokes = [2, 3, 1]
        }
        for (index, (sign, name)) in signs.enumerated() {
            // The buttons are the skins of the instruments, which show what was written on them
            let key = key(sign, name) { [unowned self] in self.hit(index, name) }
            key.backgroundColor = .clear
            key.label.alpha = 0
            add(key.sized(124, 124), W / 2 + stand.places[index], barY + stand.axis)
        }
        stand.step(0)
    }

    private func hit(_ index: Int, _ name: String) {
        stand.hit(index)
        since = 0
        played = String((played + (name == "right" ? "R" : name == "left" ? "L" : "M")).suffix(isHard ? 6 : 3))
        // Long enough to hold all the beats from wherever they start
        if (isHard ? ["RLLMMMRLLMMM", "RMMMLLRMMMLL"] : ["RLLRL"]).contains(where: { $0.contains(played) }) {
            filled += Double(hard(9, 5))
        } else {
            played = ""
            stand.miss()
            fail()
        }
    }

    override func tick(_ dt: Double) {
        if isHard && !played.isEmpty {
            since += dt
            stand.doubt = CGFloat(((since - 0.4) / (Rhythm.late - 0.4)).clamped(0, 1))
            if since > Rhythm.late { fall() }
        }
        live(dt)
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { live(dt) } }
    private func live(_ dt: Double) { stand.full = CGFloat(filled) / 100; stand.step(dt) }
}
