import UIKit

/// Put the phone in the dark. No iPhone game may read its light sensor, but the phone has a dark mode; who is
/// already in the dark goes out into the light.
final class InTheDark: Level {
    private var before: UIUserInterfaceStyle?
    private var change = 0.0

    override func build() {
        // The sign the phone itself gives to its dark mode
        idle(add(symbol("circle.lefthalf.filled", 52, paint.fill), W / 2, below)) { .init(rotationAngle: CGFloat(sin($0 * .pi / 2)) * 0.18) }
    }

    override func tick(_ dt: Double) {
        guard let window, window.traitCollection.userInterfaceStyle != .unspecified else { return }
        let now = window.traitCollection.userInterfaceStyle
        before = before ?? now
        // Going to the background, the phone tries both modes to take its pictures: only a lasting change counts
        change = now == before ? 0 : change + dt
        if change > 0.15 { filled += dt * 250 }
    }

    override func slept() { change = 0 }
}
