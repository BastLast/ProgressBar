import UIKit

/// The number is heavy and the bar tips to its side: carry it to the other end.
final class Seesaw: Level {
    private let beam = UIView(), fluid = UIView(), weight = Grip()
    private var x: CGFloat = 0, angle = -9.0, amount = 30.0, wobble = 0.0
    private var reach: CGFloat { barWidth / 2 - 62 }
    private var pivot: CGFloat { barY + 34 }
    override var overflow: CGRect { CGRect(x: barLeft, y: pivot - 13, width: barWidth, height: 26) }

    override func build() {
        bar.isHidden = true
        number.isHidden = true
        let foot = Shape(fill: paint.line)
        foot.draw { path in
            path.move(to: CGPoint(x: 0, y: 6))
            path.addLine(to: CGPoint(x: 34, y: 110))
            path.addLine(to: CGPoint(x: -34, y: 110))
            path.close()
        }
        add(foot, W / 2, pivot)
        beam.sized(barWidth, 26)
        beam.backgroundColor = paint.track
        beam.layer.cornerRadius = 13
        beam.clipsToBounds = true
        beam.isUserInteractionEnabled = false
        fluid.backgroundColor = paint.fill
        beam.addSubview(fluid)
        add(beam, W / 2, pivot)
        weight.sized(130, 90).named("weight")
        let label = Text(String(place), Fonts.heavy(80), paint.ink, kern: -3).fit()
        weight.addSubview(label)
        label.at(65, 45)
        weight.isAccessibilityElement = true
        weight.accessibilityLabel = String(place)
        x = W / 2 - reach
        add(weight, x, pivot - 60)
        weight.onMove = { [unowned self] centre, _ in self.x = centre.x.clamped(self.W / 2 - self.reach, self.W / 2 + self.reach) }
        tick(0)
    }

    override func down(_ p: CGPoint) { if abs(p.y - pivot) < 60 { wobble = 5 } }

    override func tick(_ dt: Double) {
        let far = Double((x - W / 2) / reach), goal = far * 9 * (weight.isHeld ? 0.55 : 1)
        angle += (goal - angle) * min(1, dt * 5)
        wobble *= exp(-dt * 5)
        let turn = CGFloat((angle + sin(time * 17) * wobble) * .pi / 180)
        beam.transform = .init(rotationAngle: turn)
        weight.center = CGPoint(x: x, y: pivot + tan(turn) * (x - W / 2) - 54 - (weight.isHeld ? 10 : 0))
        weight.transform = .init(rotationAngle: turn)
        // What the bar holds gathers on its low side; only once it flows to the right does it fill
        if angle > 4 { amount += dt * 60 } else { amount += (30 + max(0, 20 - abs(angle) * 6) - amount) * min(1, dt * 3) }
        amount = min(100, amount)
        fluid.frame = CGRect(x: 0, y: 0, width: barWidth * CGFloat(amount) / 100, height: 26)
        if amount >= 100 && !weight.isHeld { filled = 100 }
    }
}
