import UIKit

/// What the HARDCORE mode adds to a level, whatever it is: the fuse along the top, the count of falls in the corner,
/// and the cracks of the number.

/// A line that burns from its right end, where its spark is. What is burnt stays as a thread.
final class Fuse: UIView {
    private let cord = UIView(), ash = UIView(), spark = UIView()
    /// From 1 to 0.
    private(set) var left = 1.0
    private var beat = 0.0

    init(_ paint: Paint) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        accessibilityIdentifier = "fuse"
        ash.backgroundColor = paint.line
        cord.backgroundColor = paint.fill
        cord.layer.cornerRadius = 1.5
        addSubview(ash)
        addSubview(cord)
        for turn in 0..<4 {
            let ray = UIView().sized(turn % 2 == 0 ? 15 : 10, 2)
            ray.backgroundColor = paint.ink
            ray.layer.cornerRadius = 1
            ray.transform = .init(rotationAngle: .pi / 4 * CGFloat(turn))
            spark.addSubview(ray)
        }
        addSubview(spark)
    }

    required init?(coder: NSCoder) { nil }

    func set(_ left: Double, _ dt: Double) {
        self.left = left.clamped(0, 1)
        let calm = UIAccessibility.isReduceMotionEnabled, end = bounds.width * CGFloat(self.left)
        // The last quarter beats, once a second
        beat = left < 0.25 ? beat + dt : 0
        let swell = calm ? (left < 0.25 ? 2 : 0) : CGFloat(1 - cos(beat * 2 * .pi))
        ash.frame = CGRect(x: 0, y: 3, width: bounds.width, height: 1)
        cord.frame = CGRect(x: 0, y: 2 - swell / 2, width: end, height: 3 + swell)
        cord.layer.cornerRadius = cord.bounds.height / 2
        spark.center = CGPoint(x: end, y: 3.5)
        spark.isHidden = left >= 1 || left <= 0
        if !calm { spark.transform = spark.transform.rotated(by: CGFloat(dt) * 9) }
    }
}

/// A bar in two pieces, and how many times one fell.
final class FallSign: UIView {
    private let count: Text

    init(_ paint: Paint) {
        count = Text("", .monospacedDigitSystemFont(ofSize: 14, weight: .heavy), paint.ink)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = paint.ground
        piece(stroke: paint.fill, width: 5) { $0.move(to: CGPoint(x: 5, y: 7)); $0.addLine(to: CGPoint(x: 12, y: 9)) }
        piece(stroke: paint.fill, width: 5) { $0.move(to: CGPoint(x: 19, y: 12)); $0.addLine(to: CGPoint(x: 26, y: 9)) }
        addSubview(count)
        isAccessibilityElement = true
        accessibilityTraits = .staticText
        named("falls")
    }

    required init?(coder: NSCoder) { nil }

    /// Its left end stays where it is.
    func set(_ falls: Int, left: CGFloat, _ y: CGFloat) {
        count.set(String(falls))
        count.fit()
        accessibilityLabel = String(format: text("hard_falls_count"), falls)
        sized(36 + count.bounds.width, 18).at(left + bounds.width / 2, y)
        count.at(32 + count.bounds.width / 2, 9)
    }
}

extension Bar {
    /// Its colour runs out of it, downwards.
    func drain() {
        // Where the level draws its own, there is nothing to run out of this one
        guard value > 0, !isHidden, alpha > 0, let level = superview else { return }
        let drop = UIView(frame: CGRect(x: frame.minX, y: frame.minY, width: bounds.width * CGFloat(value) / 100, height: bounds.height))
        drop.backgroundColor = colour
        drop.layer.cornerRadius = layer.cornerRadius
        drop.isUserInteractionEnabled = false
        level.insertSubview(drop, aboveSubview: self)
        set(0, animated: false)
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn, animations: {
            if !UIAccessibility.isReduceMotionEnabled { drop.center.y += 44 }
            drop.alpha = 0
        }, completion: { _ in drop.removeFromSuperview() })
    }
}
