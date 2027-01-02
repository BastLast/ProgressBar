import UIKit

/// What only the HARDCORE version of the level has: the trouser button among the coins.
extension PiggyBank {
    static let button = "button"

    /// As large as a coin, but dark, with its rim, its four holes and the thread it was torn off with.
    @discardableResult
    func trouserButton(_ view: UIView, _ size: CGFloat, _ paint: Paint) -> UIView {
        view.isUserInteractionEnabled = false
        view.disc(0, 0, 18 * size, paint.ground)
        view.disc(0, 0, 14 * size, paint.track, stroke: paint.fill, width: 4 * size)
        for (x, y) in [(-4.5, -4.5), (4.5, -4.5), (-4.5, 4.5), (4.5, 4.5)] as [(CGFloat, CGFloat)] { view.disc(x * size, y * size, 2.4 * size, paint.ink) }
        view.piece(size, stroke: paint.ink, width: 2) { path in
            path.move(to: CGPoint(x: 4.5, y: -4.5))
            path.addLine(to: CGPoint(x: -4.5, y: 4.5))
            path.addCurve(to: CGPoint(x: -24, y: 12), controlPoint1: CGPoint(x: -12, y: 14), controlPoint2: CGPoint(x: -18, y: 4))
        }
        return view
    }
}
