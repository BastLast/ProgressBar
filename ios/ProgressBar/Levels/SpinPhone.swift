import CoreHaptics
import UIKit

/// Spin the phone on the table, one full turn clockwise.
final class SpinPhone: Level {
    private var turned = 0.0
    override var usesMotion: Bool { true }

    override func build() {
        idle(add(symbol("arrow.clockwise", 54, paint.fill), W / 2, below)) { .init(rotationAngle: CGFloat($0) * .pi / 2) }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        turned = max(0, turned - motion.spin * dt)
        filled = turned / (2 * .pi) * 100
    }
}
