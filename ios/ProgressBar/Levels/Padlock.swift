import UIKit

/// Open the suitcase, packed too full: the closer its three digits are to the code, the fuller the bar, and the more it
/// swells.
///
/// HARDCORE: four digits, and the bar only tells once they have been left alone for a moment.
final class Padlock: Level {
    /// How far under its usual place the bar is, and how high the suitcase on it.
    private static let belt: CGFloat = 158, high: CGFloat = 150
    /// Seconds without a press before the bar tells, in the HARDCORE mode.
    private static let thinks: CGFloat = 0.8
    override var fuse: Double { 90 }

    private lazy var digits = [Int](repeating: 0, count: hard(3, 4))
    /// Never a digit already in place, so that each of them has to be found.
    private lazy var code = digits.map { _ in Int.random(in: 2...8) }
    private var keys: [Key] = [], picture: Picture!, belt: Picture!
    /// What is left of the jump of each digit, how full the suitcase looks, and how much it jumps.
    private var jumps = [CGFloat](repeating: 0, count: 4), full: CGFloat = 0, beat: CGFloat = 0, open: CGFloat = 0
    private var waits: CGFloat = 0, age: CGFloat = 0

    override func build() {
        let low = Padlock.belt, reach = barWidth / 2, half: CGFloat = hard(212, 256)
        bar.center.y = barY + low
        belt = Picture(self, CGRect(x: -reach - 14, y: low - 14, width: barWidth + 28, height: 36), behind: true) { Crayon(on: $0, time: 0).belt(reach, low) }
        picture = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: barY + low - 8), behind: true) { [unowned self] in
            let crayon = Crayon(on: $0, time: self.age)
            if self.open > 0 { crayon.clothes(low - 120, self.open) }
            crayon.suitcase(low - 9, half, Padlock.high, self.full, self.beat, min(1, self.open * 7))
        }
        for index in digits.indices {
            let digit = Key("0", paint, size: 28).named("digit\(index)")
            digit.onPress = { [unowned self, unowned digit] in
                self.digits[index] = (self.digits[index] + 1) % 10
                digit.title = String(self.digits[index])
                self.jumps[index] = 1
                self.beat = 1
                if self.isHard { self.waits = Padlock.thinks } else { self.compare() }
            }
            keys.append(digit)
            add(digit, W / 2, barY + low - 62)
        }
        live(0)
        compare()
    }

    /// On a lock 9 is next to 0, so no digit is ever further than half a turn away.
    private func compare() {
        let away = zip(digits, code).reduce(0) { $0 + min(abs($1.0 - $1.1), 10 - abs($1.0 - $1.1)) }
        filled = Double(100 - away * 100 / (digits.count * 5))
    }

    override func tick(_ dt: Double) {
        if waits > 0 {
            waits -= CGFloat(dt)
            if waits <= 0 { compare() }
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { open += CGFloat(dt); live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        beat = max(0, beat - dt * 7)
        full = full.towards(CGFloat(filled) / 100, 9, dt)
        for (index, key) in keys.enumerated() {
            jumps[index] = max(0, jumps[index] - dt * 8)
            key.center = CGPoint(x: W / 2 + (CGFloat(index) - CGFloat(keys.count - 1) / 2) * hard(118, 112), y: barY + Padlock.belt - 62 - jumps[index] * 9)
        }
        picture.redraw()
    }
}
