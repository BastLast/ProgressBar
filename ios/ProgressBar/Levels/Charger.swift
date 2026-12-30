import UIKit

/// Plug the phone in, then unplug it.
final class Charger: Level {
    /// A charger, with its cable.
    override var needsAnObject: Bool { true }

    override func build() {
        let plug = UIImageView(image: UIImage(named: "plug")).sized(112, 96)
        plug.contentMode = .scaleAspectFit
        plug.tintColor = paint.fill
        plug.isAccessibilityElement = true
        plug.accessibilityLabel = text("plug")
        // Along the prongs, as if looking for the socket
        idle(add(plug, W / 2, below)) { t in
            let nudge = CGFloat(1 - cos(t * 2 * .pi / 1.4)) * 6
            return .init(translationX: nudge, y: -nudge)
        }
        game.sensors.watchBattery(true)
    }

    override func tick(_ dt: Double) {
        if game.sensors.isPlugged { filled = 50 } else if filled == 50 { filled = 100 }
    }

    override func closed() { super.closed(); game.sensors.watchBattery(false) }
}
