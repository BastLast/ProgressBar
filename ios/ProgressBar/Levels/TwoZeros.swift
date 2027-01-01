import UIKit

/// A zero is worth nothing, but two of them on the right side of the 1 make a hundred.
final class TwoZeros: Level {
    private var zeros: [Grip] = [], homes: [CGPoint] = []
    private var left: [Grip] = [], right: [Grip] = []
    private var one: Text!, percent: Text!
    private var line: CGFloat = 0

    override func build() {
        number.font = Fonts.heavy(56)
        number.fit().at(W / 2, barY * 0.21)
        bar.center.y = barY * 0.56
        line = barY + 34
        one = title("1", 92, W / 2, line)
        percent = title("%", 70, W / 2 + 80, line)
        percent.textColor = paint.mid
        homes = [CGPoint(x: W * 0.24, y: H - 76), CGPoint(x: W * 0.76, y: H - 76)]
        for (index, home) in homes.enumerated() {
            let zero = Grip().sized(74, 100).named("zero\(index)"), label = Text("0", Fonts.heavy(92), paint.fill).fit()
            zero.addSubview(label)
            label.at(37, 50)
            zero.isAccessibilityElement = true
            zero.accessibilityLabel = "0"
            zeros.append(add(zero, home.x, home.y))
            zero.onStart = { [unowned self] _ in
                self.left.removeAll { $0 === zero }
                self.right.removeAll { $0 === zero }
                self.bringSubviewToFront(zero)
                self.lay()
            }
            zero.onEnd = { [unowned self] centre, _, _ in self.drop(zero, index, centre) }
        }
        lay()
    }

    private func drop(_ zero: Grip, _ index: Int, _ centre: CGPoint) {
        guard abs(centre.y - line) < 76, abs(centre.x - one.center.x) < 240 else {
            UIView.animate(withDuration: 0.18, delay: 0, options: .allowUserInteraction) { zero.center = self.homes[index] }
            return
        }
        if centre.x < one.center.x {
            left.insert(zero, at: 0)
            after(0.2) { [unowned self] in self.shake(zero) }
        } else {
            right.append(zero)
            tap()
        }
        lay()
    }

    private func lay() {
        let all: [UIView] = left + [one] + right, step: CGFloat = 60, start = W / 2 - CGFloat(all.count - 1) * step / 2
        UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) {
            for (index, digit) in all.enumerated() { digit.center = CGPoint(x: start + CGFloat(index) * step, y: self.line) }
            self.percent.center = CGPoint(x: start + CGFloat(all.count) * step + 12, y: self.line + 4)
        }
        filled = right.count == 2 ? 100 : right.count == 1 ? 10 : 1
    }
}
