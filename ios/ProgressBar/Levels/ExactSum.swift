import UIKit

/// Reach exactly 100 with 58, 29 and 42.
final class ExactSum: Level {
    override func build() {
        row([58, 29, 42].map { value in
            key(String(value), "key\(value)") { [unowned self] in
                if self.filled + Double(value) > 100 { self.fail() } else { self.filled += Double(value) }
            }
        }, gap: 28, y: below)
    }
}
