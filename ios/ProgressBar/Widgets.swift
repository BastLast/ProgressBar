import simd
import UIKit

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    func distance(to other: CGPoint) -> CGFloat { hypot(x - other.x, y - other.y) }
}

extension Comparable {
    func clamped(_ low: Self, _ high: Self) -> Self { min(max(self, low), high) }
}

extension UIView {
    /// Placed by its centre, which stays true while the view is turned.
    @discardableResult
    func at(_ x: CGFloat, _ y: CGFloat) -> Self { center = CGPoint(x: x, y: y); return self }

    @discardableResult
    func sized(_ width: CGFloat, _ height: CGFloat) -> Self { bounds.size = CGSize(width: width, height: height); return self }

    @discardableResult
    func named(_ name: String) -> Self { accessibilityIdentifier = name; return self }

    /// Shaken from side to side, as a mistake is.
    func shakeSideways(_ width: CGFloat = 14) {
        let shake = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shake.values = [0, width, -width, width * 0.7, -width * 0.7, 0]
        shake.duration = 0.28
        shake.isAdditive = true
        layer.add(shake, forKey: "shake")
    }

    /// Jumps on the spot.
    func hop(_ height: CGFloat = 20, _ duration: Double = 0.42) {
        let hop = CAKeyframeAnimation(keyPath: "transform.translation.y")
        hop.values = [0, -height, 0, -height / 3, 0]
        hop.duration = duration
        hop.isAdditive = true
        layer.add(hop, forKey: "hop")
    }

    /// Grows for an instant.
    func beat(_ size: CGFloat = 1.1, _ duration: Double = 0.24) {
        let beat = CAKeyframeAnimation(keyPath: "transform.scale")
        beat.values = [1, size, 1]
        beat.duration = duration
        layer.add(beat, forKey: "beat")
    }

    /// Comes out of nothing, a little too large at first.
    func pop(after delay: Double = 0) {
        let pop = CAKeyframeAnimation(keyPath: "transform.scale")
        pop.values = [0.01, 1.12, 1]
        pop.keyTimes = [0, 0.65, 1]
        pop.duration = 0.24
        pop.beginTime = CACurrentMediaTime() + delay
        pop.fillMode = .backwards
        layer.add(pop, forKey: "pop")
    }

    /// As sharp as the screen allows, although the whole game is drawn on a small canvas then enlarged.
    func sharpenAll() {
        if self is Text || self is Shape || self is Cat || self is Zip || self is Smear {
            sharpen()
            setNeedsDisplay()
        }
        subviews.forEach { $0.sharpenAll() }
    }

    func sharpen() {
        guard let window else { return }
        var scale = window.screen.scale, view: UIView? = superview
        while let one = view {
            if let canvas = one as? Screen { scale *= max(1, canvas.zoom); break }
            view = one.superview
        }
        contentScaleFactor = scale
        layer.contentsScale = scale
    }
}

final class Text: UILabel {
    init(_ string: String, _ font: UIFont, _ color: UIColor, kern: CGFloat = 0) {
        super.init(frame: .zero)
        self.font = font
        textColor = color
        self.kern = kern
        numberOfLines = 0
        textAlignment = .center
        set(string)
    }

    required init?(coder: NSCoder) { nil }

    private var kern: CGFloat = 0

    /// The spacing is only between the letters: after the last one it would push the text off its centre.
    func set(_ string: String) {
        guard kern != 0 else { text = string; return }
        let spaced = NSMutableAttributedString(string: string)
        spaced.addAttribute(.kern, value: kern, range: NSRange(location: 0, length: max(0, (string as NSString).length - 1)))
        attributedText = spaced
    }

    /// As large as its text, on lines no longer than this.
    @discardableResult
    func fit(_ width: CGFloat = 1000) -> Self {
        let needed = sizeThatFits(CGSize(width: width, height: 1000))
        return sized(min(width, ceil(needed.width)), ceil(needed.height))
    }

    override func didMoveToWindow() { super.didMoveToWindow(); sharpen() }
}

/// A drawing, whose path is in the coordinates of its superview when it fills it.
final class Shape: UIView {
    override class var layerClass: AnyClass { CAShapeLayer.self }
    var shape: CAShapeLayer { layer as! CAShapeLayer }

    init(fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        shape.fillColor = fill?.cgColor
        shape.strokeColor = stroke?.cgColor
        shape.lineWidth = width
        shape.lineCap = .round
        shape.lineJoin = .round
    }

    required init?(coder: NSCoder) { nil }

    func draw(_ build: (UIBezierPath) -> Void) {
        let path = UIBezierPath()
        build(path)
        shape.path = path.cgPath
    }

    override func didMoveToWindow() { super.didMoveToWindow(); sharpen() }
}

/// Every progress bar of the game.
final class Bar: UIView {
    private let inner = UIView()
    private(set) var value: Double = 0

    init(_ paint: Paint) {
        super.init(frame: .zero)
        backgroundColor = paint.track
        inner.backgroundColor = paint.fill
        addSubview(inner)
        clipsToBounds = true
        isAccessibilityElement = true
        accessibilityTraits = .updatesFrequently
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = min(24, bounds.height / 2)
        lay()
    }

    func dye(_ color: UIColor) { inner.backgroundColor = color }
    var colour: UIColor? { inner.backgroundColor }

    /// From 0 to 100. Small steps are drawn at once, as they are already a movement.
    func set(_ new: Double, animated: Bool = true) {
        let far = abs(new - value) > 2.5
        value = new
        accessibilityValue = "\(Int(new)) %"
        if animated && far && window != nil {
            UIView.animate(withDuration: 0.18, delay: 0, options: [.beginFromCurrentState, .curveEaseOut], animations: lay)
        } else {
            lay()
        }
    }

    func fill(for duration: Double, delay: Double = 0, to new: Double = 100) {
        // Of its full height from the start: only its length is to grow
        UIView.performWithoutAnimation {
            layoutIfNeeded()
            lay()
        }
        value = new
        UIView.animate(withDuration: duration, delay: delay, options: .curveEaseInOut, animations: lay)
    }

    private func lay() {
        let width = bounds.width * CGFloat(value) / 100
        inner.frame = CGRect(x: 0, y: 0, width: width, height: bounds.height)
        inner.layer.cornerRadius = min(layer.cornerRadius, width / 2)
    }
}

/// Every button of the game: it gives way under the finger.
final class Key: UIControl {
    let label: Text
    var onPress: (() -> Void)?

    init(_ title: String, _ paint: Paint, size: CGFloat = 20) {
        label = Text(title, Fonts.heavy(size), paint.onFill)
        super.init(frame: .zero)
        label.numberOfLines = 1
        backgroundColor = paint.fill
        layer.cornerRadius = 20
        addSubview(label)
        sized(max(104, label.fit().bounds.width + 40), 64)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = title
        isExclusiveTouch = false
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    var title: String {
        get { label.text ?? "" }
        set { label.set(newValue); accessibilityLabel = newValue; setNeedsLayout() }
    }

    @objc private func pressed() { onPress?() }

    /// Whether it belongs to a level that is won: a finger may still be on it while the screen changes, to do nothing more.
    private var isLate: Bool {
        var view = superview
        while let one = view, !(one is Level) { view = one.superview }
        return (view as? Level)?.isEnded ?? false
    }

    override func sendAction(_ action: Selector, to target: Any?, for event: UIEvent?) {
        if !isLate { super.sendAction(action, to: target, for: event) }
    }

    override func accessibilityActivate() -> Bool { if isEnabled && !isLate { onPress?() }; return isEnabled }

    override var isEnabled: Bool {
        didSet {
            alpha = isEnabled ? 1 : 0.45
            accessibilityTraits = isEnabled ? .button : [.button, .notEnabled]
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.bounds = bounds
        label.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: isHighlighted ? 0.06 : 0.14, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.label.superview?.layer.setAffineTransform(self.isHighlighted ? .init(scaleX: 0.92, y: 0.92) : .identity)
            }
        }
    }
}

/// Something the finger takes and moves. Its points are those of the screen it lies on.
class Grip: UIView {
    var onStart: ((CGPoint) -> Void)?
    /// Where its centre would be, and where the finger is.
    var onMove: ((CGPoint, CGPoint) -> Void)?
    /// Where its centre is, how fast the finger went, and whether it moved at all.
    var onEnd: ((CGPoint, CGPoint, Bool) -> Void)?

    private(set) var isHeld = false
    private var grabbed = CGPoint.zero, first = CGPoint.zero, moved = false
    private var trail: [(point: CGPoint, time: TimeInterval)] = []

    func start(_ finger: CGPoint, _ time: TimeInterval) {
        guard !isHeld else { return }
        isHeld = true
        moved = false
        first = finger
        grabbed = finger - center
        trail = [(finger, time)]
        onStart?(finger)
    }

    func move(_ finger: CGPoint, _ time: TimeInterval) {
        guard isHeld else { return }
        trail = trail.filter { time - $0.time < 0.09 } + [(finger, time)]
        moved = moved || finger.distance(to: first) > 6
        if let onMove { onMove(finger - grabbed, finger) } else { center = finger - grabbed }
    }

    func end(_ finger: CGPoint, _ time: TimeInterval) {
        guard isHeld else { return }
        isHeld = false
        let from = trail.first ?? (finger, time), span = CGFloat(max(0.008, time - from.time))
        onEnd?(finger - grabbed, CGPoint(x: (finger.x - from.point.x) / span, y: (finger.y - from.point.y) / span), moved)
    }

    private var finger: UITouch?

    private func ground(_ touch: UITouch) -> CGPoint {
        var view = superview
        while let one = view, !(one is Screen) { view = one.superview }
        return touch.location(in: view)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard finger == nil, let touch = touches.first else { return }
        finger = touch
        start(ground(touch), touch.timestamp)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        move(ground(finger), finger.timestamp)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        end(ground(finger), finger.timestamp)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }
}

/// A symbol of the system, painted as the game.
func symbol(_ name: String, _ size: CGFloat, _ color: UIColor) -> UIImageView {
    let image = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: .bold))
    let view = UIImageView(image: image?.withTintColor(color, renderingMode: .alwaysOriginal))
    view.sized(image?.size.width ?? size, image?.size.height ?? size)
    view.contentMode = .center
    return view
}

/// A ball resting at the left of its slide.
func slide(_ level: Level) -> UIView {
    let paint = level.paint, slide = UIView().sized(260, 56), ball = UIView().sized(40, 40)
    slide.isUserInteractionEnabled = false
    slide.layer.borderColor = paint.ink.cgColor
    slide.layer.borderWidth = 2
    slide.layer.cornerRadius = 28
    slide.isAccessibilityElement = true
    slide.accessibilityLabel = text("swipe")
    ball.backgroundColor = paint.fill
    ball.layer.cornerRadius = 20
    slide.addSubview(ball)
    level.add(slide, level.W / 2, level.below)
    return ball.at(28, 28)
}

func length(_ vector: SIMD3<Double>) -> Double { (vector * vector).sum().squareRoot() }

extension UIView {
    /// Adds one line or one surface to a drawing, made at one size and shown at another.
    @discardableResult
    func piece(_ size: CGFloat = 1, fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0, _ build: (UIBezierPath) -> Void) -> Shape {
        let piece = Shape(fill: fill, stroke: stroke, width: width * size)
        piece.draw { build($0); $0.apply(.init(scaleX: size, y: size)) }
        addSubview(piece)
        return piece
    }
}

extension UIBezierPath {
    func addEllipse(_ rect: CGRect) { append(UIBezierPath(ovalIn: rect)) }
}
