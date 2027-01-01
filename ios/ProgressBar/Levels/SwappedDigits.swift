import UIKit

/// The two digits of the number have swapped places, and the bar is as full as the number says. Put them back: what
/// is still missing is the last digit, to be dropped into the bar. Only the place 95 lacks its own units to reach 100.
///
/// HARDCORE: they cannot stay in place, and swap by themselves, over and over: the digit has to fall into the bar while the
/// number is right. Too soon, or too late, is a fall.
final class SwappedDigits: Level {
    private struct Digit { let value: Int, grip: Grip, label: Text }
    /// As they are written, from left to right.
    private var digits: [Digit] = []
    private var picked: Grip?, isDrunk = false
    override var fuse: Double { 30 }
    /// In the HARDCORE mode: how often they swap, how long they tremble before, and since when they have not.
    private static let pace = 2.0, trembling = 0.5
    private var since = 0.0
    private var y: CGFloat { barY / 2 + 2 }
    private var written: Int { digits[0].value * 10 + digits[1].value }

    private func home(_ index: Int) -> CGPoint { CGPoint(x: W / 2 + (index == 0 ? -33 : 33), y: y) }

    override func build() {
        number.isHidden = true
        for (index, value) in [place % 10, place / 10].enumerated() {
            let grip = Grip().sized(66, 116).named("digit\(index)"), label = Text(String(value), Fonts.heavy(100), paint.ink).fit()
            grip.addSubview(label)
            label.at(33, 58)
            grip.isAccessibilityElement = true
            grip.accessibilityLabel = label.text
            digits.append(Digit(value: value, grip: grip, label: label))
            add(grip, home(index).x, y)
            grip.onStart = { [unowned self] _ in self.bringSubviewToFront(grip) }
            grip.onEnd = { [unowned self] centre, _, moved in self.release(self.digits.firstIndex { $0.grip === grip }!, centre, moved) }
        }
        filled = Double(written)
    }

    private func release(_ index: Int, _ centre: CGPoint, _ moved: Bool) {
        guard !isDrunk, !isWon else { return }
        let digit = digits[index], other = home(1 - index).x
        if moved {
            if isInBar(centre) {
                if written + digit.value == 100 { drink(digit); return }
                if isHard { fall(); return }
                shake()
            } else if !isHard, abs(centre.x - other) < abs(centre.x - home(index).x) {
                swap()
                return
            }
            settle()
        } else if isHard {
            digit.grip.hop(12, 0.3)
        } else if let picked, picked !== digit.grip {
            swap()
        } else {
            // Touching one then the other swaps them too
            picked = digit.grip
            digit.grip.hop(12, 0.3)
            digit.label.textColor = paint.mid
            after(1.6) { [unowned self] in
                digit.label.textColor = self.paint.ink
                if self.picked === digit.grip { self.picked = nil }
            }
        }
    }

    /// Once the digit touches the bar, or a little under it.
    private func isInBar(_ centre: CGPoint) -> Bool {
        centre.y + 36 > barY - 10 && centre.y < barY + 56 && centre.x > barLeft - 28 && centre.x < barLeft + barWidth + 28
    }

    /// Each digit where it is written.
    private func settle() {
        UIView.animate(withDuration: 0.2, delay: 0, options: .allowUserInteraction) {
            for (index, digit) in self.digits.enumerated() where !digit.grip.isHeld { digit.grip.center = self.home(index) }
        }
    }

    private func swap() {
        tap()
        picked = nil
        digits.reverse()
        settle()
        filled = Double(written)
    }

    override func tick(_ dt: Double) {
        guard isHard, !isDrunk else { return }
        since += dt
        // They cannot wait
        let left = SwappedDigits.pace - since, share = CGFloat(1 - left / SwappedDigits.trembling).clamped(0, 1)
        for (index, digit) in digits.enumerated() { digit.label.transform = .init(rotationAngle: CGFloat(sin(since * 46 + Double(index) * 2)) * 0.1 * share) }
        if left <= 0 {
            since = 0
            swap()
        }
    }

    /// Into what is still empty.
    private func drink(_ digit: Digit) {
        isDrunk = true
        digits.forEach { $0.grip.isUserInteractionEnabled = false }
        digit.label.textColor = paint.fill
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn) {
            digit.grip.center = CGPoint(x: self.barLeft + self.barWidth * CGFloat(100 + self.written) / 200, y: self.barY)
            digit.grip.transform = .init(scaleX: 0.1, y: 0.1)
        }
        after(0.3) { [unowned self] in
            digit.grip.isHidden = true
            self.filled = 100
        }
    }
}
