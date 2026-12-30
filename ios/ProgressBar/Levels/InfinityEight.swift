import UIKit

/// A million, eight by eight, takes for ever: laid on its side, the 8 is infinity.
final class InfinityEight: Level {
    private static let million = 1_000_000.0
    private lazy var button = Key("+8", paint)
    private let eight = Shape(), grip = Grip()
    private var count = 0.0, race: Double?, before = 0.0
    private var score: Text!
    /// In degrees, clockwise: where the finger turned it, and where it settles.
    private var angle = 0.0, goal = 0.0, from = (angle: 0.0, finger: 0.0, point: CGPoint.zero), isTurning = false
    private let numbers = NumberFormatter()
    private var isLying: Bool { abs(goal.truncatingRemainder(dividingBy: 180)) == 90 }

    override func build() {
        numbers.numberStyle = .decimal
        numbers.maximumFractionDigits = 0
        numbers.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        let y = below + 14
        score = words("", 20, W / 2, barY + 33)
        button.named("key").sized(230, 112)
        button.layer.cornerRadius = 28
        // Drawn, not written: two equal loops make as good an infinity as an 8
        button.label.isHidden = true
        button.onPress = { [unowned self] in self.press() }
        let plus = Shape(stroke: paint.onFill, width: 13)
        plus.draw { path in
            path.move(to: CGPoint(x: -19, y: 0))
            path.addLine(to: CGPoint(x: 19, y: 0))
            path.move(to: CGPoint(x: 0, y: -19))
            path.addLine(to: CGPoint(x: 0, y: 19))
        }
        button.addSubview(plus)
        plus.at(62, 56)
        eight.shape.strokeColor = paint.onFill.cgColor
        eight.shape.fillColor = nil
        eight.shape.lineWidth = 13
        eight.draw { path in
            path.move(to: .zero)
            for side in [-1, 1] as [CGFloat] {
                path.addCurve(to: CGPoint(x: 0, y: 34 * side), controlPoint1: CGPoint(x: 26 * -side, y: 11 * side), controlPoint2: CGPoint(x: 26 * -side, y: 34 * side))
                path.addCurve(to: .zero, controlPoint1: CGPoint(x: 26 * side, y: 34 * side), controlPoint2: CGPoint(x: 26 * side, y: 11 * side))
            }
        }
        button.addSubview(eight)
        eight.at(151, 56)
        add(button, W / 2, y)
        grip.sized(104, 108).named("eight")
        add(grip, W / 2 + 36, y)
        grip.onStart = { [unowned self] finger in
            self.isTurning = false
            self.from = (self.angle, self.direction(finger), finger)
            self.button.isHighlighted = true
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in self.turn(finger) }
        grip.onEnd = { [unowned self] _, _, _ in
            self.button.isHighlighted = false
            if self.isTurning { self.settle() } else { self.press() }
        }
        show()
    }

    private func direction(_ p: CGPoint) -> Double { Double(atan2(p.y - grip.center.y, p.x - grip.center.x)) * 180 / .pi }

    private func turn(_ finger: CGPoint) {
        guard race == nil else { return }
        if !isTurning {
            guard finger.distance(to: from.point) > 8 else { return }
            isTurning = true
            button.isHighlighted = false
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
        goal = abs(angle - lying) < 50 ? lying : 180 * (angle / 180).rounded()
        button.accessibilityLabel = isLying ? "+∞" : "+8"
        if isLying { tap(.medium); Sounds.shared.play(.click) }
    }

    private func press() {
        guard race == nil else { return }
        if isLying {
            race = 0
            before = count
            tap(.medium)
        } else {
            count += 8
            score.beat(1.08, 0.14)
            show()
            filled = count / InfinityEight.million * 100
        }
    }

    private func show() {
        let all = [count, InfinityEight.million].map { numbers.string(from: NSNumber(value: $0)) ?? "" }
        score.set(all.joined(separator: " / "))
        score.fit()
    }

    override func tick(_ dt: Double) {
        if !isTurning { angle += (goal - angle) * min(1, dt * 14) }
        let isAtRest = !grip.isHeld && !isLying && race == nil
        let rock = isAtRest ? sin(time * 2.2) * max(0, sin(time * 0.8)) * 16 : 0
        eight.transform = .init(rotationAngle: CGFloat((angle + rock) * .pi / 180))
        guard let race else { return }
        let now = min(1, race + dt / 0.9)
        self.race = now
        count = before + (InfinityEight.million - before) * now * now
        show()
        filled = count / InfinityEight.million * 100
    }
}
