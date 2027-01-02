import UIKit

/// What tells a fall of the HARDCORE mode, wherever it comes from: the level goes dark, and a bar breaks in two over it.
/// An empty bar would show nothing.
final class BreakSign: UIView {
    private let halves = [Shape(), Shape()]
    private static let half: CGFloat = 130, thick: CGFloat = 20

    init(_ paint: Paint, over frame: CGRect, at middle: CGPoint) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = paint.ground.withAlphaComponent(0.72)
        for (half, side) in zip(halves, [-1, 1] as [CGFloat]) {
            half.shape.fillColor = paint.fill.cgColor
            // Jagged where it broke
            half.draw { path in
                let far = BreakSign.half * side, high = BreakSign.thick / 2
                path.move(to: CGPoint(x: -3, y: -high))
                path.addLine(to: CGPoint(x: 5, y: -high / 4))
                path.addLine(to: CGPoint(x: -4, y: high / 3))
                path.addLine(to: CGPoint(x: 2, y: high))
                path.addLine(to: CGPoint(x: far - high * side, y: high))
                path.addArc(withCenter: CGPoint(x: far - high * side, y: 0), radius: high, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: side < 0)
                path.close()
            }
            half.center = CGPoint(x: middle.x - frame.minX, y: middle.y - frame.minY)
            addSubview(half)
        }
    }

    required init?(coder: NSCoder) { nil }

    func snap() {
        let apart = { for (half, side) in zip(self.halves, [-1, 1] as [CGFloat]) { half.transform = CGAffineTransform(translationX: side * 16, y: 12).rotated(by: side * 0.16) } }
        guard !UIAccessibility.isReduceMotionEnabled else { apart(); return }
        alpha = 0
        UIView.animate(withDuration: 0.1) { self.alpha = 1 }
        UIView.animate(withDuration: 0.34, delay: 0.06, usingSpringWithDamping: 0.5, initialSpringVelocity: 6, animations: apart)
    }
}
