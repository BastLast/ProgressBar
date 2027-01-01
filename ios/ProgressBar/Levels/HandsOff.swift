import UIKit

/// Do nothing: after a second the bar fills by itself, slowly at first, and any touch empties it. The button is only there to be tempting.
final class HandsOff: Level {
    /// The bar fills in silence: a button that answers would invite to press it again.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press || sound == .step ? 0 : 1 }

    override func build() { add(key("+", "key") {}, W / 2, below) }
    private var wasTouched = false, calm = 0.0

    override func tick(_ dt: Double) {
        calm += dt
        let more = dt * 12.5 * ((calm - 1) / 2).clamped(0, 1)
        if filled + more >= 99.99 && !wasTouched { earn(.coolHead) }
        filled += more
    }

    override func touched(_ p: CGPoint) {
        wasTouched = true
        calm = 0
        fail()
    }
}
