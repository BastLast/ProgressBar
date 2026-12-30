import UIKit

/// The button is no button, it is the piece missing from the bar: drag it into the hole.
final class MissingPiece: Level {
    override var overflow: CGRect { CGRect(x: barLeft, y: barY - 24, width: barWidth, height: 48) }

    override func build() {
        bar.isHidden = true
        let hole: CGFloat = 122, side = (barWidth - hole) / 2, gap = CGPoint(x: W / 2, y: barY)
        let left = UIView(), right = UIView()
        for (view, x) in [(left, barLeft + side / 2), (right, barLeft + barWidth - side / 2)] {
            view.sized(side, 48)
            view.backgroundColor = paint.track
            view.layer.cornerRadius = 16
            view.clipsToBounds = true
            view.isUserInteractionEnabled = false
            add(view, x, barY)
        }
        left.layer.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
        right.layer.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        let full = UIView(frame: left.bounds), rest = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: 48))
        full.backgroundColor = paint.fill
        rest.backgroundColor = paint.fill
        left.addSubview(full)
        right.addSubview(rest)
        // What is in the bar pushes against the void
        idle(full) { .init(translationX: CGFloat(cos($0 * 2 * .pi / 1.1) - 1) * side * 0.04, y: 0) }

        let piece = Grip().sized(hole, 48).named("piece")
        piece.backgroundColor = paint.fill
        piece.isAccessibilityElement = true
        piece.accessibilityLabel = "+"
        let plus = Text("+", Fonts.heavy(22), paint.onFill).fit()
        piece.addSubview(plus)
        plus.at(hole / 2, 24)
        add(piece, W / 2, below)
        let home = piece.center
        piece.onStart = { [unowned self] _ in
            piece.hop()
            for view in [left, right] {
                view.layer.borderColor = self.paint.ink.cgColor
                let glow = CABasicAnimation(keyPath: "borderWidth")
                glow.fromValue = 5
                glow.toValue = 0
                glow.duration = 0.7
                view.layer.add(glow, forKey: "glow")
            }
        }
        piece.onEnd = { [unowned self] centre, _, _ in
            let fits = centre.distance(to: gap) < 48
            UIView.animate(withDuration: 0.16) { piece.center = fits ? gap : home }
            guard fits else { return }
            plus.isHidden = true
            piece.isUserInteractionEnabled = false
            self.tap()
            UIView.animate(withDuration: 0.26, delay: 0.1) { rest.frame.size.width = side }
            self.after(0.4) { [unowned self] in self.filled = 100 }
        }
    }
}
