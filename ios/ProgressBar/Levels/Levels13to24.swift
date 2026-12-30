import UIKit

/// Open the padlock: the closer its three digits are to the code, the fuller the bar.
final class Level13: Level {
    /// Never a digit already in place, so that each of them has to be found.
    private let code = (0..<3).map { _ in Int.random(in: 2...8) }
    private var digits = [0, 0, 0]

    override func build() {
        row(digits.indices.map { index in
            let digit = Key("0", paint, size: 28).named("digit\(index)")
            digit.onPress = { [unowned self, unowned digit] in
                self.digits[index] = (self.digits[index] + 1) % 10
                digit.title = String(self.digits[index])
                digit.label.hop(-14, 0.2)
                self.compare()
            }
            return digit
        }, gap: 28, y: below)
        compare()
    }

    /// On a padlock 9 is next to 0, so no digit is ever further than half a turn away.
    private func compare() {
        let away = zip(digits, code).reduce(0) { $0 + min(abs($1.0 - $1.1), 10 - abs($1.0 - $1.1)) }
        filled = Double(100 - away * 100 / 15)
    }
}

/// Plug the phone in, then unplug it.
final class Level14: Level {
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

/// Follow the rhythm: once on the right, twice on the left, over and over. It may be joined at any beat.
final class Level15: Level {
    /// The last three presses since the last mistake.
    private var played = ""

    override func build() {
        row([("— —", "left"), ("—", "right")].map { sign, name in
            key(sign, name) { [unowned self] in
                self.played = String((self.played + (name == "right" ? "R" : "L")).suffix(3))
                // Long enough to hold the three beats from wherever they start
                if "RLLRL".contains(self.played) {
                    self.filled += 9
                } else {
                    self.played = ""
                    self.fail()
                }
            }
        }, gap: 28, y: below)
    }
}

/// Turn the brightness of the screen up; who already has it at its highest first turns it down.
final class Level16: Level {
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

/// Turn the volume up, with the buttons on the side of the phone. At its highest the phone no longer says that
/// they are pressed: getting there is enough.
final class Level17: Level {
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

/// Shake the phone, as the trembling number suggests.
final class Level18: Level {
    private var lastShake = 0.0
    override var usesMotion: Bool { true }

    override func tick(_ dt: Double) {
        number.transform = .init(translationX: Int(time / 0.06) % 2 == 0 ? 6 : -6, y: 0)
        filled -= dt * 5
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard (motion.force * motion.force).sum() > 1.8 * 1.8, time - lastShake > 0.12 else { return }
        lastShake = time
        filled += 8
    }
}

/// There is no button: the number of the level is the button. It beats now and then to draw the eye.
final class Level19: Level {
    private var nextBeat = 3.0

    override func down(_ p: CGPoint) {
        guard number.frame.insetBy(dx: -20, dy: -6).contains(p) else { return }
        filled += 20
        number.beat()
    }

    override func tick(_ dt: Double) {
        if time > nextBeat { nextBeat = time + 3; number.beat() }
    }
}

/// Do nothing: the bar fills by itself, and any touch empties it. The button is only there to be tempting.
final class Level20: Level {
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

/// Pass a hand over the screen, several times. The proximity sensor counts them on an iPhone that has it awake;
/// everywhere else, and on iPads that have none, the hand wipes the screen and is felt by it.
final class Level21: Level {
    private var covered = false
    private var from: CGPoint?
    private var last = -1.0

    override func build() {
        idle(add(symbol("hand.raised.fill", 54, paint.fill), W / 2, below)) { .init(translationX: CGFloat(sin($0 * .pi / 1.1)) * 60, y: 0) }
        game.sensors.watchProximity(true)
    }

    override func closed() { super.closed(); game.sensors.watchProximity(false) }

    override func tick(_ dt: Double) {
        let now = game.sensors.isNear
        if now && !covered { pass() }
        covered = now
    }

    private func pass() {
        guard time - last > 0.25 else { return }
        last = time
        filled += 20
        tap()
    }

    override func down(_ p: CGPoint) { from = p }

    override func move(_ p: CGPoint) {
        guard let from, abs(p.x - from.x) > W * 0.3 else { return }
        self.from = nil
        pass()
    }
}

/// Stretch the bar with two fingers.
final class Level22: Level {
    override func build() {
        let sign = add(symbol("arrow.left.and.right", 50, paint.fill), W / 2, below)
        idle(sign) { .init(scaleX: 1 + CGFloat(1 - cos($0 * 2 * .pi / 1.8)) * 0.12, y: 1) }
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(stretch)))
    }

    @objc private func stretch(_ pinch: UIPinchGestureRecognizer) {
        switch pinch.state {
        // How much further apart the fingers end up: from a thumb's width to most of the screen
        case .began, .changed: if question == nil { filled = Double(pinch.scale - 1) / 1.5 * 100 }
        default: filled = 0
        }
    }
}

/// Point the top of the screen to the north, or to the south for who already faces north.
final class Level23: Level {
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
        held = away < Level23.closeEnough ? held + dt : 0
        filled = held > 0.8 ? 100 : min(99, (180 - away) * 99 / (180 - Level23.closeEnough))
    }
}

/// Hold both buttons at once.
final class Level24: Level {
    private lazy var left = key("+", "left") {}
    private lazy var right = key("+", "right") {}

    override func build() {
        add(left, barLeft + 52, below)
        add(right, barLeft + barWidth - 52, below)
    }

    override func tick(_ dt: Double) { filled += dt * (left.isHighlighted && right.isHighlighted ? 66 : -130) }
}
