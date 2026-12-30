import UIKit

/// Shake the phone, as the trembling number suggests.
final class ShakePhone: Level {
    private var lastShake = 0.0
    override var usesMotion: Bool { true }

    override func tick(_ dt: Double) {
        number.transform = .init(translationX: Int(time / 0.06) % 2 == 0 ? 6 : -6, y: 0)
        filled -= dt * 5
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard (motion.force * motion.force).sum() > 1.8 * 1.8, time - lastShake > 0.12 else { return }
        lastShake = time
        filled += 8
    }
}
