import UIKit

/// Turn the volume up, with the buttons on the side of the phone. At its highest the phone no longer says that
/// they are pressed: getting there is enough.
final class VolumeUp: Level {
    /// The volume is on its way to its highest: only the end is heard, and not that loud.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .win ? 0.25 : 0 }

    override func build() {
        idle(add(symbol("music.note", 50, paint.fill), W / 2, below)) { .init(translationX: 0, y: CGFloat(cos($0 * 2 * .pi / 1.2) - 1) * 7) }
        game.sensors.onVolume = { [unowned self] step, highest in
            self.filled = step > 0 && highest ? 100 : self.filled + Double(step) * 15
        }
        game.sensors.watchVolume(true)
    }

    override func closed() {
        super.closed()
        game.sensors.onVolume = nil
        game.sensors.watchVolume(false)
    }

    /// The phone stops telling once the game has been left.
    override func woke(after nap: TimeInterval) { game.sensors.watchVolume(true) }
}
