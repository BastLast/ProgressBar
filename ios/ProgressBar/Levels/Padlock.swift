import UIKit

/// Open the padlock: the closer its three digits are to the code, the fuller the bar.
final class Padlock: Level {
    /// Never a digit already in place, so that each of them has to be found.
    private let code = (0..<3).map { _ in Int.random(in: 2...8) }
    private var digits = [0, 0, 0]

    override func build() {
        row(digits.indices.map { index in
            let digit = Key("0", paint, size: 28).named("digit\(index)")
            digit.onPress = { [unowned self, unowned digit] in
                self.digits[index] = (self.digits[index] + 1) % 10
                digit.title = String(self.digits[index])
                digit.label.hop(-14, 0.2)
                self.compare()
            }
            return digit
        }, gap: 28, y: below)
        compare()
    }

    /// On a padlock 9 is next to 0, so no digit is ever further than half a turn away.
    private func compare() {
        let away = zip(digits, code).reduce(0) { $0 + min(abs($1.0 - $1.1), 10 - abs($1.0 - $1.1)) }
        filled = Double(100 - away * 100 / 15)
    }
}
