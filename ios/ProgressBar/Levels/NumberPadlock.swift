import UIKit

/// A padlock whose code has been on the screen all along: the number of the level, written as in every other one.
/// Only who has tried many codes sees it nod.
final class NumberPadlock: Level {
    private var digits: [Key] = []
    private var values = [0, 0]
    private var changed = 0.0, isWaiting = false
    /// How many times the player stopped on a wrong code.
    private var misses = 0
    private let lock = UIView(), shackle = Shape()

    override func build() {
        add(lock.sized(184, 158), W / 2, below)
        shackle.shape.fillColor = nil
        shackle.shape.strokeColor = paint.ink.cgColor
        shackle.shape.lineWidth = 12
        shackle.draw { path in
            path.move(to: CGPoint(x: -32, y: 40))
            path.addLine(to: CGPoint(x: -32, y: 0))
            path.addArc(withCenter: .zero, radius: 32, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addLine(to: CGPoint(x: 32, y: 40))
        }
        lock.addSubview(shackle)
        shackle.at(92, 38)
        let body = UIView(frame: CGRect(x: 0, y: 58, width: 184, height: 100))
        body.backgroundColor = paint.fill
        body.layer.cornerRadius = 28
        lock.addSubview(body)
        digits = values.indices.map { index in
            let digit = Key("0", paint, size: 42).named("digit\(index)")
            digit.sized(74, 76)
            digit.backgroundColor = paint.ground
            digit.label.textColor = paint.ink
            digit.layer.borderColor = paint.ink.cgColor
            digit.layer.borderWidth = 3
            digit.layer.cornerRadius = 16
            digit.onPress = { [unowned self, unowned digit] in
                self.values[index] = (self.values[index] + 1) % 10
                digit.title = String(self.values[index])
                self.roll(digit.label)
                self.changed = self.time
                self.isWaiting = true
            }
            body.addSubview(digit)
            return digit.at(92 + (CGFloat(index) - 0.5) * 86, 50)
        }
    }

    /// The new digit settles from below.
    private func roll(_ label: Text) {
        let roll = CABasicAnimation(keyPath: "transform.translation.y")
        roll.fromValue = 14
        roll.duration = 0.12
        label.layer.add(roll, forKey: "roll")
    }

    override func tick(_ dt: Double) {
        guard isWaiting else { return }
        let isRight = values.map(String.init).joined() == String(place)
        if isRight && time - changed > 0.2 {
            UIView.animate(withDuration: 0.18) { self.shackle.center.y -= 18 }
            filled = 100
        }
        if !isRight && time - changed > 1.5 {
            isWaiting = false
            // The shackle holds
            shackle.hop(8)
            shake(lock)
            misses += 1
            // Downwards: a nod
            if misses % 6 == 0 { number.hop(-7, 0.5) }
        }
    }
}
