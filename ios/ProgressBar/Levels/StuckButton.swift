import UIKit

/// The button of the first level, still stuck where it was pressed: pull it out, then press it again.
final class StuckButton: Level {
    private let house = UIView(), side = UIView(), face = UIView(), grip = Grip(), arrow = Shape()
    /// How far out it is, and how far it is shown to be.
    private var lift: CGFloat = 0, shown: CGFloat = 0
    private var isOut = false, wasOut = false, from: CGFloat = 0, tries = 0
    private static let out: CGFloat = 30
    private var base: CGFloat { below + 30 }

    override func build() {
        house.sized(136, 94)
        house.backgroundColor = paint.track
        house.layer.borderColor = paint.mid.cgColor
        house.layer.borderWidth = 4
        house.layer.cornerRadius = 30
        house.isUserInteractionEnabled = false
        add(house, W / 2, base)
        for part in [side, face] {
            part.isUserInteractionEnabled = false
            part.sized(104, 64)
            part.layer.cornerRadius = 20
            addSubview(part)
        }
        side.backgroundColor = paint.fill.over(paint.ground, 0.5)
        side.layer.borderColor = paint.ground.cgColor
        side.layer.borderWidth = 2
        let plus = Text("+", Fonts.heavy(20), paint.onFill).fit()
        face.addSubview(plus)
        plus.at(52, 32)
        arrow.shape.strokeColor = paint.ink.cgColor
        arrow.shape.fillColor = nil
        arrow.shape.lineWidth = 6
        arrow.draw { path in
            path.move(to: CGPoint(x: -15, y: 7))
            path.addLine(to: CGPoint(x: 0, y: -7))
            path.addLine(to: CGPoint(x: 15, y: 7))
        }
        arrow.alpha = 0
        add(arrow, W / 2, base - 70)
        idle(arrow) { .init(translationX: 0, y: CGFloat(sin($0 * 5)) * 5) }
        grip.sized(136, 94).named("key")
        grip.isAccessibilityElement = true
        grip.accessibilityLabel = "+"
        addSubview(grip)
        grip.onStart = { [unowned self] finger in
            self.wasOut = self.isOut
            self.from = finger.y
            if self.isOut { self.lift = 14 }
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in
            if self.wasOut { self.lift = abs(finger.y - self.from) > 60 ? StuckButton.out : 14; return }
            guard !self.isOut else { return }
            self.lift = ((self.from - finger.y) * 0.7).clamped(0, StuckButton.out)
            if self.lift > 25 { self.comeOut() }
        }
        grip.onEnd = { [unowned self] _, _, _ in self.release() }
        lay()
    }

    private func comeOut() {
        isOut = true
        lift = StuckButton.out
        tap(.medium)
        Sounds.shared.play(.click)
        UIView.animate(withDuration: 0.2) { self.arrow.alpha = 0 }
    }

    private func release() {
        if wasOut {
            // Slid away from it, the finger changed its mind
            guard lift < StuckButton.out else { return }
            isOut = false
            lift = 0
            tries = 0
            filled += 50
        } else if !isOut {
            if lift < 8 {
                shake(house)
                tries += 1
                if tries > 2 { UIView.animate(withDuration: 0.5, delay: 0, options: .allowUserInteraction) { self.arrow.alpha = 0.85 } }
            }
            lift = 0
        }
    }

    override func tick(_ dt: Double) {
        shown += (lift - shown) * CGFloat(min(1, dt * 26))
        lay()
    }

    private func lay() {
        // It starts now and then, as if trying to come out
        let beat = time.truncatingRemainder(dividingBy: 3.5) - 3.2
        let start = !isOut && !grip.isHeld && beat > 0 ? CGFloat(sin(beat / 0.3 * .pi)) * 6 : 0
        let up = shown + start, low = base + 6
        face.at(W / 2, low - up)
        grip.at(W / 2, low - up)
        side.sized(104, 64 + up).at(W / 2, low - up / 2)
        face.backgroundColor = paint.fill.over(paint.track, 0.55 + 0.45 * min(1, up / StuckButton.out))
    }
}
