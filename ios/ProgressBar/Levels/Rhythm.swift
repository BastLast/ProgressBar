import UIKit

/// Follow the rhythm: once on the right, twice on the left, over and over. It may be joined at any beat.
final class Rhythm: Level {
    /// The last three presses since the last mistake.
    private var played = ""

    override func build() {
        row([("— —", "left"), ("—", "right")].map { sign, name in
            key(sign, name) { [unowned self] in
                self.played = String((self.played + (name == "right" ? "R" : "L")).suffix(3))
                // Long enough to hold the three beats from wherever they start
                if "RLLRL".contains(self.played) {
                    self.filled += 9
                } else {
                    self.played = ""
                    self.fail()
                }
            }
        }, gap: 28, y: below)
    }
}
