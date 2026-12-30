import UIKit

/// The button is only a reflection in the water: press above, where it should be. Three times.
final class PondReflection: Level {
    private let wide: CGFloat = 104, high: CGFloat = 56
    private var spots: [CGPoint] = [], spot = 0
    private let pool = UIView(), twin = UIView(), button = UIView()
    private var wave = 0.0, push = 0.0

    override func build() {
        // On the left, where neither the number nor the clues are
        spots = [CGPoint(x: W * 0.24, y: barY - 54), CGPoint(x: W * 0.14, y: barY - 100), CGPoint(x: W * 0.33, y: barY - 76)]
        pool.frame = CGRect(x: 0, y: barY, width: W, height: H - barY)
        pool.clipsToBounds = true
        pool.isUserInteractionEnabled = false
        let water = CAGradientLayer()
        water.frame = pool.bounds
        water.colors = [paint.ink.over(paint.ground, 0.2).cgColor, paint.ground.cgColor]
        pool.layer.addSublayer(water)
        insertSubview(pool, belowSubview: bar)
        let copy = Text(String(place), Fonts.heavy(100), paint.ink, kern: -4).fit()
        copy.isAccessibilityElement = false
        twin.sized(copy.bounds.width, copy.bounds.height)
        twin.addSubview(copy)
        copy.at(twin.bounds.midX, twin.bounds.midY)
        twin.alpha = 0.45
        pool.addSubview(twin)
        twin.center = CGPoint(x: W / 2, y: barY - number.center.y)
        button.sized(wide, high)
        button.backgroundColor = paint.fill
        button.layer.cornerRadius = 20
        let plus = Text("+", Fonts.heavy(22), paint.onFill).fit()
        button.addSubview(plus)
        plus.at(wide / 2, high / 2)
        button.alpha = 0.6
        pool.addSubview(button)
        tick(0)
    }

    override func down(_ p: CGPoint) {
        guard spot < 3 else { return }
        let to = spots[spot]
        if abs(p.x - to.x) < wide / 2 + 16 && abs(p.y - to.y) < high / 2 + 14 {
            // The reflection sinks under the finger: that is the proof
            push = 1
            tap()
            filled += 34
            after(0.28) { [unowned self] in self.spot = min(2, self.spot + 1) }
        } else if p.y > barY {
            wave = 1
        }
    }

    override func tick(_ dt: Double) {
        wave *= exp(-dt * 2)
        push *= exp(-dt * 9)
        let sway = CGFloat(sin(time * 1.7) * 0.03 + sin(time * 19) * wave * 0.28), to = spots[spot]
        button.center = CGPoint(x: to.x + CGFloat(sin(time * 1.3)) * 2, y: barY - to.y)
        let size = 1 - CGFloat(push) * 0.16
        button.transform = CGAffineTransform(a: size, b: 0, c: sway, d: -size, tx: 0, ty: 0)
        twin.transform = CGAffineTransform(a: 1, b: 0, c: sway / 2, d: -1, tx: 0, ty: 0)
    }
}
