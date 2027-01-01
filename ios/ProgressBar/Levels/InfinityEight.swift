import UIKit

/// An 8 that cannot sleep counts sheep, eight by eight: a million takes for ever. Laid on its side, it is asleep, and it
/// is infinity: then a single press will do.
///
/// HARDCORE: it sleeps badly, and is soon up again. It has to be laid down three times, for a thousand, a million, then
/// all of them.
final class InfinityEight: Level {
    private static let million = 1_000_000.0, nap = 1.2
    private lazy var stage = Scenery(self)
    private lazy var bedroom = Bedroom(stage, paint)
    private lazy var button = Key("", paint)
    private let grip = Grip()
    private var count = 0.0, race: Double?, before = 0.0, goal = InfinityEight.million, nextSheep = 0.0
    private lazy var score = Text("", Fonts.heavy(23), paint.ink)
    /// In degrees, clockwise: where the finger turned it, and where it settles.
    private var angle = 0.0, rest = 0.0, from = (angle: 0.0, finger: 0.0, point: CGPoint.zero), isTurning = false
    /// In the HARDCORE mode: how many times it slept enough, and for how long it has been lying.
    private var naps = 0, asleep = 0.0
    override var fuse: Double { 25 }
    private let numbers = NumberFormatter()
    private var isLying: Bool { abs(rest.truncatingRemainder(dividingBy: 180)) == 90 }

    override func build() {
        numbers.numberStyle = .decimal
        numbers.maximumFractionDigits = 0
        numbers.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        // It is drawn with the rest of the room
        button.named("key").sized(88, 76)
        button.backgroundColor = .clear
        button.accessibilityLabel = "+8"
        button.onPress = { [unowned self] in self.press() }
        add(button, W / 2 - 60, barY + Bedroom.middle - 4)
        grip.sized(104, 112).named("eight")
        add(grip, W / 2 + Bedroom.eightX, barY + Bedroom.middle)
        grip.onStart = { [unowned self] finger in
            self.isTurning = false
            self.from = (self.angle, self.direction(finger), finger)
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in self.turn(finger) }
        grip.onEnd = { [unowned self] _, _, _ in if self.isTurning { self.settle() } else { self.press() } }
        stage.addSubview(score)
        show()
        bedroom.live(0, 0, angle: 0, isAsleep: false, isHeld: false, isWaking: false)
    }

    /// Anywhere on the bed, once it lies there.
    override func down(_ p: CGPoint) {
        let p = stage.toStage(p)
        if isLying && Bedroom.bed.contains(p) { press() }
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
        asleep = 0
        button.accessibilityLabel = isLying ? "+∞" : "+8"
        if isLying { tap(.medium); Sounds.shared.play(.click) }
    }

    private func press() {
        guard race == nil else { return }
        bedroom.press()
        if isLying {
            race = 0
            before = count
            goal = isHard && naps == 0 ? 1_000 : InfinityEight.million
            tap(.medium)
        } else {
            count += 8
            bedroom.leap()
            show()
        }
    }

    /// In the HARDCORE mode, each nap is a third of the bar: a few sheep are worth nothing there.
    private func show() {
        let all = [count, InfinityEight.million].map { numbers.string(from: NSNumber(value: $0)) ?? "" }
        score.set(naps == 2 && race == 1 ? "∞" : all.joined(separator: " / "))
        score.fit().at(104 - stage.reach, 54)
        filled = isHard ? (Double(naps) + (race ?? 0)) / 3 * 100 : count / InfinityEight.million * 100
    }

    override func tick(_ dt: Double) {
        if !isTurning { angle += (rest - angle) * min(1, dt * 14) }
        if let race {
            let now = min(1, race + dt / 0.9)
            self.race = now
            count = before + (goal - before) * now * now
            nextSheep -= dt
            if nextSheep <= 0 {
                nextSheep = 0.06
                bedroom.leap()
            }
            show()
            if now == 1 && isHard && naps < 2 {
                naps += 1
                self.race = nil
                wake()
            }
        } else if isHard && isLying && !isTurning {
            asleep += dt
            if asleep > InfinityEight.nap { wake() }
        }
        lay(dt)
    }

    private func wake() {
        rest = 180 * (rest / 180).rounded()
        asleep = 0
        button.accessibilityLabel = "+8"
        Sounds.shared.play(.knock, share: 0.4)
    }

    /// The flock goes on while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { lay(dt) }
    }

    private func lay(_ dt: Double) {
        bedroom.live(CGFloat(dt), CGFloat(time), angle: CGFloat(angle), isAsleep: isLying && !isTurning, isHeld: grip.isHeld, isWaking: isHard && race == nil && asleep > InfinityEight.nap * 0.6)
    }
}
