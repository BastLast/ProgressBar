import UIKit

/// A zero is worth nothing, but two of them on the right side of the 1 make a hundred. Or would, without the comma that
/// then falls between them: it is to be thrown out.
final class TwoZeros: Level {
    private var zeros: [Grip] = [], homes: [CGPoint] = []
    private var left: [Grip] = [], right: [Grip] = []
    private var one: Text!, percent: Text!
    private var line: CGFloat = 0
    private var comma: Grip?, isOut = false
    /// As it is written here: 1,00 or 1.00.
    private let sign = Locale.current.decimalSeparator ?? "."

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
                guard self.comma == nil else { return }
                self.left.removeAll { $0 === zero }
                self.right.removeAll { $0 === zero }
                self.bringSubviewToFront(zero)
                self.lay()
            }
            zero.onEnd = { [unowned self] centre, _, _ in
                guard self.comma == nil else { self.shake(zero); self.lay(); return }
                self.drop(zero, index, centre)
            }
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
            if right.count == 2 { plant() }
        }
        lay()
    }

    private func plant() {
        let comma = Grip().sized(70, 110).named("comma"), label = Text(sign, Fonts.heavy(92), paint.ink).fit()
        comma.addSubview(label)
        label.at(35, 55)
        comma.isAccessibilityElement = true
        comma.accessibilityLabel = sign
        add(comma, W / 2, -60)
        self.comma = comma
        comma.onEnd = { [unowned self] centre, _, _ in self.throwOut(centre) }
        // It falls once the zeros are in their place, and everything feels it
        after(0.45) { [unowned self] in
            self.lay()
            self.tap(.heavy)
            Sounds.shared.play(.knock)
            self.zeros.forEach { $0.shakeSideways(6) }
        }
        idle(label) { t in .init(rotationAngle: CGFloat(sin(t * 7) * max(0, sin(t * 1.6))) * 0.16) }
    }

    /// Wherever it is thrown, or only touched, it goes.
    private func throwOut(_ centre: CGPoint) {
        guard let comma, !isOut, comma.center.y > 0 else { return }
        isOut = true
        comma.isUserInteractionEnabled = false
        let way = CGPoint(x: centre.x - W / 2, y: centre.y - line), far = max(1, hypot(way.x, way.y))
        let out = far < 30 ? CGPoint(x: W / 2 + 60, y: H + 90) : CGPoint(x: centre.x + way.x / far * W, y: centre.y + way.y / far * W)
        tap(.medium)
        UIView.animate(withDuration: 0.45, delay: 0, options: .curveEaseIn) {
            comma.center = out
            comma.transform = .init(rotationAngle: 2.5)
        }
        lay()
        after(0.4) { [unowned self] in self.filled = 100 }
    }

    private func lay() {
        let all: [UIView] = left + [one] + right, step: CGFloat = 60, start = W / 2 - CGFloat(all.count - 1) * step / 2
        UIView.animate(withDuration: 0.15, delay: 0, options: .allowUserInteraction) {
            for (index, digit) in all.enumerated() { digit.center = CGPoint(x: start + CGFloat(index) * step, y: self.line) }
            self.percent.center = CGPoint(x: start + CGFloat(all.count) * step + 12, y: self.line + 4)
            guard let comma = self.comma, !self.isOut, self.time > 0 else { return }
            // Between the 1 and the zeros, which make room for it
            let room: CGFloat = 13
            for digit in self.left + [self.one] as [UIView] { digit.center.x -= room }
            for digit in self.right { digit.center.x += room }
            self.percent.center.x += room
            comma.center = CGPoint(x: self.one.center.x + step / 2 + room, y: self.line + 2)
        }
        // 1,00 is still only 1
        filled = right.count == 1 ? 10 : 1
    }
}
