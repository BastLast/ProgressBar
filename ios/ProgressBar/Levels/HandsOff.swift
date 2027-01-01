import UIKit

/// Do nothing: after a second the bar fills by itself, slowly at first, and any touch empties it. The button is only there to be tempting.
///
/// In the hard version it lasts longer, the button begs, and the bar seems to be stuck near its end.
final class HandsOff: Level {
    /// The bar fills in silence: a button that answers would invite to press it again.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press || sound == .step ? 0 : 1 }

    /// Nobody is late at doing nothing: only a touch loses it.
    override var hasFuse: Bool { false }
    private lazy var button = key("+", "key") {}
    /// How long the bar has been stuck, in the hard version, and where it is; for how long.
    private var stuck = 0.0
    private static let stop = 86.0, lasts = 3.0

    override func build() { add(button, W / 2, below) }
    private var wasTouched = false, calm = 0.0

    override func tick(_ dt: Double) {
        calm += dt
        let more = dt * hard(12.5, 5) * ((calm - 1) / 2).clamped(0, 1)
        if filled + more >= 99.99 && !wasTouched { earn(.coolHead) }
        if isHard {
            tempt()
            if filled >= HandsOff.stop && stuck < HandsOff.lasts { stuck += dt; return }
        }
        filled += more
    }

    /// It hops, asks, then swells: each time a little more.
    private func tempt() {
        let asks = filled > 50 ? "?" : filled > 30 ? "!" : "+"
        if button.title != asks { button.title = asks }
        let beat = time.truncatingRemainder(dividingBy: 1.4), hop = filled > 12 && beat < 0.4 ? CGFloat(sin(beat / 0.4 * .pi)) * 14 : 0
        let swell = 1 + (stuck > 0 && stuck < HandsOff.lasts ? 0.22 * CGFloat(abs(sin(time * 7))) : 0)
        button.transform = UIAccessibility.isReduceMotionEnabled ? .identity : CGAffineTransform(translationX: 0, y: -hop).scaledBy(x: swell, y: swell)
    }

    override func touched(_ p: CGPoint) {
        wasTouched = true
        calm = 0
        fail()
    }
}
