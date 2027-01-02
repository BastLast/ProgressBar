import UIKit

/// Sheep to be counted, eight by eight: a million takes for ever. But the 8 of the sign is held by a single nail: laid on
/// its side it is infinity, and then a single press will do.
///
/// HARDCORE: there is a spring in the nail. The 8 has to be held down with a finger, and the sign pressed with another.
final class InfinityEight: Level {
    private static let million = 1_000_000.0, crossing: CGFloat = 1.5, eightX: CGFloat = 44, middle: CGFloat = 118
    private let button = UIControl()
    private let grip = Grip()
    private var count = 0.0, race: Double?, before = 0.0, nextSheep = 0.0
    private lazy var score = Text("", Fonts.heavy(23), paint.ink)
    private var sign: Picture!, air: Picture!
    /// How old each sheep on its way is; what is left of a press, and of the shake it gives to the 8.
    private var flock: [CGFloat] = [], pressed: CGFloat = 0, shaken: CGFloat = 0
    private var reach: CGFloat { barWidth / 2 }
    /// In degrees, clockwise: where the finger turned it, and where it settles.
    private var angle = 0.0, rest = 0.0, from = (angle: 0.0, finger: 0.0, point: CGPoint.zero), isTurning = false
    override var fuse: Double { 15 }
    private let numbers = NumberFormatter()
    private var isLying: Bool { InfinityEight.isLying(isHard ? angle : rest) }
    private static func isLying(_ angle: Double) -> Bool { abs(abs(angle.truncatingRemainder(dividingBy: 180)) - 90) < 35 }

    override func build() {
        numbers.numberStyle = .decimal
        numbers.maximumFractionDigits = 0
        numbers.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        let night = CGRect(x: -W / 2, y: 10, width: W, height: H - barY - 10)
        _ = Picture(self, night, behind: true) { [unowned self] in Crayon(on: $0, time: 0).meadow(self.reach, self.W / 2, self.H - self.barY) }
        sign = Picture(self, CGRect(x: -116, y: 56, width: 232, height: 172)) { [unowned self] in
            Crayon(on: $0, time: 0).signOfEight(CGFloat(self.angle) + sin(self.shaken * 20) * self.shaken * 9, self.pressed)
        }
        air = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: barY)) { [unowned self] in self.drawFlock(Crayon(on: $0, time: 0)) }
        // The sign, but for its 8
        button.named("key").sized(100, 114)
        button.isAccessibilityElement = true
        button.accessibilityTraits = .button
        button.accessibilityLabel = "+8"
        button.addTarget(self, action: #selector(press), for: .touchDown)
        add(button, W / 2 - 62, barY + InfinityEight.middle)
        grip.sized(104, 112).named("eight")
        add(grip, W / 2 + InfinityEight.eightX, barY + InfinityEight.middle)
        grip.onStart = { [unowned self] finger in
            self.isTurning = false
            self.from = (self.angle, self.direction(finger), finger)
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in self.turn(finger) }
        grip.onEnd = { [unowned self] _, _, _ in if self.isTurning { self.settle() } else { self.press() } }
        addSubview(score)
        show()
    }

    private func direction(_ p: CGPoint) -> Double { Double(atan2(p.y - grip.center.y, p.x - grip.center.x)) * 180 / .pi }

    private func turn(_ finger: CGPoint) {
        guard race == nil else { return }
        if !isTurning {
            guard finger.distance(to: from.point) > 8 else { return }
            isTurning = true
        }
        // Taken by its middle, it has no direction to follow: it rolls
        if from.point.distance(to: grip.center) < 16 {
            angle = from.angle + Double(finger.x - from.point.x) * 0.9
        } else {
            let turned = (direction(finger) - from.finger + 540).truncatingRemainder(dividingBy: 360) - 180
            angle = from.angle + turned
        }
    }

    /// Drawn to lying from fifty degrees around.
    private func settle() {
        isTurning = false
        let lying = 90 + 180 * ((angle - 90) / 180).rounded()
        rest = abs(angle - lying) < 50 ? lying : 180 * (angle / 180).rounded()
        // The spring, as soon as it is let go
        if isHard { rest = 180 * (angle / 180).rounded(); Sounds.shared.play(.knock, share: 0.4); return }
        button.accessibilityLabel = isLying ? "+∞" : "+8"
        if isLying { tap(.medium); Sounds.shared.play(.click) }
    }

    @objc private func press() {
        guard race == nil, !isEnded else { return }
        pressed = 1
        shaken = isLying ? 0 : 1
        if isLying {
            race = 0
            before = count
            tap(.medium)
        } else {
            count += 8
            flock.append(0)
            show()
        }
    }

    private func show() {
        let all = [count, InfinityEight.million].map { numbers.string(from: NSNumber(value: $0)) ?? "" }
        score.set(race == 1 ? "∞" : all.joined(separator: " / "))
        score.fit().at(W / 2 + 104 - reach, barY + 44)
        filled = count / InfinityEight.million * 100
    }

    override func tick(_ dt: Double) {
        if !isTurning && !(isHard && race != nil) { angle += (rest - angle) * min(1, dt * 14) }
        if let race {
            let now = min(1, race + dt / 0.9)
            self.race = now
            count = before + (InfinityEight.million - before) * now * now
            nextSheep -= dt
            if nextSheep <= 0 {
                nextSheep = 0.06
                flock.append(0)
            }
            show()
        }
        lay(dt)
    }

    /// The flock goes on while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { lay(dt) }
    }

    private func lay(_ dt: Double) {
        pressed = max(0, pressed - CGFloat(dt) * 6)
        shaken = max(0, shaken - CGFloat(dt) * 1.6)
        flock = flock.map { $0 + CGFloat(dt) }.filter { $0 < InfinityEight.crossing }
        sign.redraw()
        air.redraw()
    }

    /// They run along the bar, and leap over the number.
    private func drawFlock(_ crayon: Crayon) {
        for age in flock {
            let x = -W / 2 - 30 + age / InfinityEight.crossing * (W + 60), over = max(0, 1 - abs(x) / 150)
            crayon.sheep(x, -24 - 128 * over * (2 - over) - (over == 0 ? abs(sin(age * 22)) * 4 : 0), over > 0 ? x * 0.16 : 0)
        }
    }
}
