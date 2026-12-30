import UIKit

/// Point the top of the screen to the north, or to the south for who already faces north.
final class Compass: Level {
    private static let closeEnough = 12.0
    private var target: Double?
    private var held = 0.0
    private var heading: Double?
    private var sign: Text!
    override var usesMotion: Bool { true }
    override var usesCompass: Bool { true }

    override func build() {
        sign = Text("N", Fonts.heavy(56), paint.fill).fit(80)
        sign.sized(90, sign.bounds.height)
        add(sign, W / 2, below)
    }

    override func moved(_ motion: Motion, _ dt: Double) { heading = motion.heading ?? heading }

    override func tick(_ dt: Double) {
        guard let heading, time > 0.6 else { return }
        if target == nil {
            target = abs((heading + 180).truncatingRemainder(dividingBy: 360) - 180) < 60 ? 180 : 0
            sign.set(target == 0 ? "N" : "S")
        }
        let away = abs((heading - target! + 540).truncatingRemainder(dividingBy: 360) - 180)
        // It has to stay there for a moment, so that turning past it is not enough
        held = away < Compass.closeEnough ? held + dt : 0
        filled = held > 0.8 ? 100 : min(99, (180 - away) * 99 / (180 - Compass.closeEnough))
    }
}
