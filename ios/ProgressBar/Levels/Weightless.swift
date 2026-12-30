import CoreHaptics
import UIKit

/// Let the phone weigh nothing, as its floating number suggests: lowered all at once, without ever leaving the
/// hand. The falls add up, so a few short ones are enough. Never ask for a throw: the App Store would refuse it,
/// and rightly so.
final class Weightless: Level {
    private var falling = 0.0, fallen = 0.0
    override var usesMotion: Bool { true }

    override func build() { idle(number) { .init(rotationAngle: CGFloat(sin($0 * 2 * .pi / 2.8)) * 0.14) } }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard (motion.force * motion.force).sum() < 0.5 * 0.5 else { falling = 0; return }
        falling += dt
        // Shaking crosses this too, but never for long
        guard falling > 0.03 else { return }
        fallen += dt
        filled = fallen / 0.3 * 100
    }
}
