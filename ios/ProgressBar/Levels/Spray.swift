import UIKit

/// Drops of water, as many as are told at each frame: their views are made once, then only moved.
final class Spray {
    private let stage: UIView, origin: CGPoint, color: UIColor
    private var views: [UIView] = []

    /// The origin is that of a `Picture`: the middle of a bar.
    init(_ level: Level, on stage: UIView? = nil) {
        self.stage = stage ?? level
        origin = CGPoint(x: level.W / 2, y: level.barY)
        color = level.paint.fill
    }

    func show(_ drops: [(x: CGFloat, y: CGFloat, size: CGFloat)]) {
        while views.count < drops.count {
            let view = UIView().sized(10, 10)
            view.backgroundColor = color
            view.layer.cornerRadius = 5
            view.isUserInteractionEnabled = false
            stage.addSubview(view)
            views.append(view)
        }
        for (index, view) in views.enumerated() {
            view.isHidden = index >= drops.count
            guard index < drops.count else { continue }
            view.center = CGPoint(x: origin.x + drops[index].x, y: origin.y + drops[index].y)
            view.transform = CGAffineTransform(scaleX: drops[index].size / 5, y: drops[index].size / 5)
        }
    }
}
