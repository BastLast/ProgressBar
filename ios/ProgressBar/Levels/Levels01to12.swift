import UIKit

/// Press the button.
final class Level1: Level {
    override func build() {
        add(key("+", "key") { [unowned self] in self.filled += 20 }, W / 2, below)
    }
}

/// Press one button, then the other.
final class Level2: Level {
    private var last: Key?

    override func build() {
        for (name, x) in [("left", barLeft + 52), ("right", barLeft + barWidth - 52)] {
            let key = Key("+", paint).named(name)
            key.onPress = { [unowned self, unowned key] in
                if key === self.last { self.fail() } else { self.filled += 13 }
                self.last = key
            }
            add(key, x, below)
        }
    }
}

/// Press slowly: the button goes out, and has to be left alone until it is lit again.
final class Level3: Level {
    private static let patience = 0.9
    private var litAt = 0.0
    private lazy var button = key("+", "key") { [unowned self] in self.press() }

    override func build() { add(button, W / 2, below) }

    private func press() {
        if time < litAt { fail() } else { filled += 20 }
        litAt = time + Level3.patience
    }

    override func tick(_ dt: Double) { button.alpha = CGFloat(1 - 0.75 * max(0, litAt - time) / Level3.patience) }
}

/// Swipe to the right: the ball rolls, and comes back for the next one.
final class Level4: SwipeLevel {
    private lazy var ball = slide(self)

    override func build() { _ = ball }

    override func swiped(_ toTheRight: Bool) {
        guard toTheRight else { fail(); return }
        filled += 20
        UIView.animate(withDuration: 0.16, delay: 0, options: .allowUserInteraction, animations: {
            self.ball.center.x = 260 - 28
        }, completion: { _ in
            UIView.animate(withDuration: 0.16, delay: 0, options: .allowUserInteraction) { self.ball.center.x = 28 }
        })
    }
}

/// A ball resting at the left of its slide.
private func slide(_ level: Level) -> UIView {
    let paint = level.paint, slide = UIView().sized(260, 56), ball = UIView().sized(40, 40)
    slide.isUserInteractionEnabled = false
    slide.layer.borderColor = paint.ink.cgColor
    slide.layer.borderWidth = 2
    slide.layer.cornerRadius = 28
    slide.isAccessibilityElement = true
    slide.accessibilityLabel = text("swipe")
    ball.backgroundColor = paint.fill
    ball.layer.cornerRadius = 20
    slide.addSubview(ball)
    level.add(slide, level.W / 2, level.below)
    return ball.at(28, 28)
}

/// Press fast: the bar leaks.
final class Level5: Level {
    override func build() {
        add(key("+", "key") { [unowned self] in self.filled += 9 }, W / 2, below)
    }

    override func tick(_ dt: Double) { filled -= dt * 12.5 }
}

/// Put the phone in the dark. No iPhone game may read its light sensor, but the phone has a dark mode; who is
/// already in the dark goes out into the light.
final class Level6: Level {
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

/// Reach exactly 100 with 58, 29 and 42.
final class Level7: Level {
    override func build() {
        row([58, 29, 42].map { value in
            key(String(value), "key\(value)") { [unowned self] in
                if self.filled + Double(value) > 100 { self.fail() } else { self.filled += Double(value) }
            }
        }, gap: 28, y: below)
    }
}

/// Let go of the slider where the bar is full, which is not at its end.
final class Level8: Level {
    private static let peak = 0.8
    private let thumb = Grip()
    private var value = 0.0

    override func build() {
        let long: CGFloat = 320, left = W / 2 - long / 2
        let track = add(Bar(paint).sized(long, 16), W / 2, below)
        track.isAccessibilityElement = false
        thumb.sized(70, 70).named("thumb")
        let dot = UIView(frame: CGRect(x: 15, y: 15, width: 40, height: 40))
        dot.backgroundColor = paint.fill
        dot.layer.cornerRadius = 20
        dot.isUserInteractionEnabled = false
        thumb.addSubview(dot)
        thumb.isAccessibilityElement = true
        thumb.accessibilityLabel = text("slider")
        add(thumb, left, below)
        thumb.onMove = { [unowned self] centre, _ in
            self.thumb.center.x = centre.x.clamped(left, left + long)
            let position = Double((self.thumb.center.x - left) / long)
            track.set(position * 100)
            self.value = position > Level8.peak ? 100 - 100 * (position - Level8.peak) : 100 * position / Level8.peak
            self.bar.set(self.value)
        }
        // A finger is not that precise: almost full is full
        thumb.onEnd = { [unowned self] _, _, _ in self.filled = self.value >= 98 ? 100 : self.value }
    }
}

/// Catch the button, which runs away at each press while the bar leaks.
final class Level9: Level {
    private lazy var button = key("+", "key") { [unowned self] in self.press() }

    override func build() { add(button, W / 2, below) }

    override func tick(_ dt: Double) { filled -= dt * 6.7 }

    private func press() {
        filled += 12
        let to = CGPoint(x: .random(in: barLeft + 52...barLeft + barWidth - 52), y: .random(in: barY + 52...H - 50))
        UIView.animate(withDuration: 0.12, delay: 0, options: .allowUserInteraction) { self.button.center = to }
    }
}

/// Send the ball from one end to the other: right, then left, and so on.
final class Level10: SwipeLevel {
    private var onTheLeft = true
    private lazy var ball = slide(self)

    override func build() { _ = ball }

    override func swiped(_ toTheRight: Bool) {
        guard toTheRight == onTheLeft else { fail(); return }
        onTheLeft.toggle()
        UIView.animate(withDuration: 0.16) { self.ball.center.x = self.onTheLeft ? 28 : 260 - 28 }
        filled += 17
    }
}

/// Tilt the phone until it stands up, on either end.
final class Level11: Level {
    override var usesMotion: Bool { true }
    private var standing: Standing?

    override func moved(_ motion: Motion, _ dt: Double) {
        let standing = standing ?? Standing(motion)
        self.standing = standing
        filled = standing.share(motion) / 0.95 * 100
    }
}

/// Hold the button down: letting it go empties the bar.
final class Level12: Level {
    private lazy var button = key("+", "key") {}

    override func build() { add(button, W / 2, below) }

    override func tick(_ dt: Double) {
        if button.isHighlighted { filled += dt * 33 } else if filled > 0 { fail() }
    }
}
