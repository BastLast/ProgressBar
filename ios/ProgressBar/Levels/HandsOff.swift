import UIKit

/// Do nothing: the bar fills by itself, and any touch empties it. The button is only there to be tempting.
final class HandsOff: Level {
    /// The bar fills in silence: a button that answers would invite to press it again.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press || sound == .step ? 0 : 1 }

    override func build() { add(key("+", "key") {}, W / 2, below) }
    private var wasTouched = false

    override func tick(_ dt: Double) {
        if filled + dt * 12.5 >= 99.99 && !wasTouched { game.achievements.earn(.coolHead) }
        filled += dt * 12.5
    }

    override func touched(_ p: CGPoint) {
        wasTouched = true
        fail()
    }
}
