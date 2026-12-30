import CoreHaptics
import UIKit

/// Keep the phone perfectly flat: the bubble of a spirit level has to stay in its middle.
final class SpiritLevel: Level {
    private var isFlat = false
    private let bubble = UIView().sized(40, 40)
    override var usesMotion: Bool { true }

    override func build() {
        bubble.backgroundColor = paint.fill
        bubble.layer.cornerRadius = 20
        bubble.isUserInteractionEnabled = false
        add(bubble, W / 2, below)
        let ring = Shape(stroke: paint.ink, width: 2)
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -28, y: -28, width: 56, height: 56))) }
        add(ring, W / 2, below)
    }

    override func tick(_ dt: Double) { filled += dt * (isFlat ? 40 : -100) }

    override func moved(_ motion: Motion, _ dt: Double) {
        // Some three degrees, which bring the bubble to the edge of its ring. Beyond, it goes away faster
        let flat = 0.05, edge = 8.0, lean = hypot(motion.up.x, motion.up.y), room = Double(H - below - 34)
        let far = lean > 0 ? (lean < flat ? lean / flat * edge : edge + (lean - flat) * 600) / lean : 0
        isFlat = motion.up.z > 0 && lean < flat
        // A bubble goes up
        bubble.center = CGPoint(x: W / 2 + CGFloat((motion.up.x * far).clamped(-Double(barWidth) / 2, Double(barWidth) / 2)),
                                y: below - CGFloat((motion.up.y * far).clamped(-room, room)))
    }
}
