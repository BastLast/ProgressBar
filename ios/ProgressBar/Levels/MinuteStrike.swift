import CoreHaptics
import UIKit

/// The bar follows the seconds of the clock: press when the minute strikes.
final class MinuteStrike: Level {
    private let clock = Text("", .monospacedDigitSystemFont(ofSize: 40, weight: .heavy), .white)
    private let format = DateFormatter()
    /// Read here so that a test may choose the time.
    var now: () -> Date = Date.init

    override func build() {
        format.setLocalizedDateFormatFromTemplate("jmmss")
        clock.textColor = paint.ink
        clock.set(format.string(from: now()))
        clock.fit()
        clock.sized(clock.bounds.width + 30, clock.bounds.height)
        row([clock, key("+", "key") { [unowned self] in if self.strikes { self.filled = 100 } else { self.shake() } }], gap: 28, y: below)
    }

    private var second: Int { Int(now().timeIntervalSince1970) % 60 }
    /// One second more than what the clock shows, for the time it takes to press.
    private var strikes: Bool { second <= 1 }

    override func tick(_ dt: Double) {
        clock.set(format.string(from: now()))
        bar.set(strikes ? 100 : Double(second) / 60 * 100)
    }
}
