import CoreHaptics
import UIKit

/// Let the game sleep: the bar only fills while nobody is looking at it.
final class GameAsleep: Level {
    private static let nap = 5.0

    override func build() {
        let sign = Text("z z z", Fonts.heavy(44), paint.fill).fit()
        idle(add(sign, W / 2, below)) { .init(translationX: 0, y: CGFloat(sin($0 * 2 * .pi / 3.6)) * 10) }
        // The phone may have closed the game while it was asleep
        if let since = game.progress.asleepSince { after(0.4) { [unowned self] in self.woke(after: Date().timeIntervalSince(since)) } }
    }

    override func slept() { game.progress.asleepSince = Date() }

    override func woke(after nap: TimeInterval) {
        game.progress.asleepSince = nil
        filled = nap / GameAsleep.nap * 100
    }
}
