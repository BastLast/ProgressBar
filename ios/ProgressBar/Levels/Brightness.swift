import UIKit

/// Turn the brightness of the screen up; who already has it at its highest first turns it down.
final class Brightness: Level {
    private var wasDim = false

    override func build() {
        idle(add(symbol("sun.max.fill", 54, paint.fill), W / 2, below)) { .init(rotationAngle: CGFloat($0) * .pi / 6) }
    }

    override func tick(_ dt: Double) {
        let brightness = game.sensors.brightness * 125
        wasDim = wasDim || brightness < 80
        filled = min(brightness, wasDim ? 100 : 99)
    }
}
