import UIKit

/// Tilt the phone until it stands up, on either end.
final class StandUp: Level {
    override var usesMotion: Bool { true }
    private var standing: Standing?

    override func moved(_ motion: Motion, _ dt: Double) {
        let standing = standing ?? Standing(motion)
        self.standing = standing
        filled = standing.share(motion) / 0.95 * 100
    }
}
