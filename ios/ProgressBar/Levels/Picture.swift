import UIKit

/// A part of a level drawn by hand at each frame, as the scenes of the Android game are: its origin is where the middle
/// of a bar is, and only what moves is drawn again, so the smaller its area the better.
final class Picture: UIView {
    let paint: Paint
    /// What it covers, where it is drawn.
    var area: CGRect { didSet { if area != oldValue { bounds.size = area.size; redraw() } } }
    private let build: (Picture) -> Void

    convenience init(_ level: Level, _ area: CGRect, behind: Bool = false, _ build: @escaping (Picture) -> Void) {
        self.init(level.paint, area, build)
        frame = area.offsetBy(dx: level.W / 2, dy: level.barY)
        if behind { level.insertSubview(self, belowSubview: level.bar) } else { level.addSubview(self) }
    }

    /// On its own, for who puts it where it goes: what is drawn at the origin is there only where the area has it.
    init(_ paint: Paint, _ area: CGRect, _ build: @escaping (Picture) -> Void) {
        self.paint = paint
        self.area = area
        self.build = build
        super.init(frame: area)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { nil }

    /// Once, in what is being drawn now rather than on the screen.
    func print() { build(self) }

    /// The screen may have been enlarged differently since.
    func redraw() {
        sharpen()
        setNeedsDisplay()
    }

    override func didMoveToWindow() { super.didMoveToWindow(); sharpen() }

    override func draw(_ rect: CGRect) {
        UIGraphicsGetCurrentContext()?.translateBy(x: -area.minX, y: -area.minY)
        build(self)
    }

    // MARK: What it is drawn with

    /// The ink and the ground in one shade: 0 is the ground, 1 the ink.
    func shade(_ amount: CGFloat) -> UIColor { paint.ink.over(paint.ground, amount) }

    /// Whether the drawing is dark on a light ground.
    private(set) lazy var isInkDark: Bool = {
        func light(_ color: UIColor) -> CGFloat {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
            color.getRed(&r, green: &g, blue: &b, alpha: nil)
            return r + g + b
        }
        return light(paint.ink) < light(paint.ground)
    }()

    func fill(_ path: UIBezierPath, _ color: UIColor) {
        color.setFill()
        path.fill()
    }

    func stroke(_ path: UIBezierPath, _ color: UIColor, _ width: CGFloat) {
        path.lineWidth = width
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        color.setStroke()
        path.stroke()
    }

    func stroke(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat, _ color: UIColor, _ width: CGFloat) {
        stroke(.through(x, y, toX, toY, isClosed: false), color, width)
    }

    func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: UIColor, line width: CGFloat = 0) {
        let path = UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        if width > 0 { stroke(path, color, width) } else { fill(path, color) }
    }

    /// From one corner to the other.
    func oval(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ color: UIColor) {
        fill(UIBezierPath(ovalIn: CGRect(x: left, y: top, width: right - left, height: bottom - top)), color)
    }

    func box(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat, _ color: UIColor) {
        fill(.box(left, top, right, bottom, round), color)
    }

    /// A flat part, its corners rounded, cut out from what is behind it.
    func part(_ path: UIBezierPath, _ color: UIColor, round: CGFloat = 3, gap: CGFloat = 4) {
        if gap > 0 { stroke(path, paint.ground, round + 2 * gap) }
        fill(path, color)
        if round > 0 { stroke(path, color, round) }
    }

    /// Drawn from there, turned by some degrees.
    func at(_ x: CGFloat, _ y: CGFloat, turn: CGFloat = 0, scale: CGSize = CGSize(width: 1, height: 1), _ draw: () -> Void) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.rotate(by: turn * .pi / 180)
        context.scaleBy(x: scale.width, y: scale.height)
        draw()
        context.restoreGState()
    }

    func clip(_ path: UIBezierPath, _ draw: () -> Void) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState()
        path.addClip()
        draw()
        context.restoreGState()
    }

    /// A star of a sky without order, always at the same place.
    func star(_ index: Int, _ x: CGFloat, _ y: CGFloat, _ seen: CGFloat) {
        circle(x, y, 1.6 + CGFloat(index % 3) * 0.7, paint.ink.withAlphaComponent(seen))
    }
}

extension UIBezierPath {
    /// Through these points, given as x then y: straight from one to the next.
    static func through(_ places: CGFloat..., isClosed: Bool = true) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: places[0], y: places[1]))
        for place in stride(from: 2, to: places.count, by: 2) { path.to(places[place], places[place + 1]) }
        if isClosed { path.close() }
        return path
    }

    /// Starts there, then goes on as told.
    static func from(_ x: CGFloat, _ y: CGFloat, _ build: (UIBezierPath) -> Void) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: x, y: y))
        build(path)
        return path
    }

    static func box(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat) -> UIBezierPath {
        UIBezierPath(roundedRect: CGRect(x: left, y: top, width: right - left, height: bottom - top), cornerRadius: round)
    }

    func to(_ x: CGFloat, _ y: CGFloat) { addLine(to: CGPoint(x: x, y: y)) }

    func bend(_ x1: CGFloat, _ y1: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: CGPoint(x: x, y: y), controlPoint: CGPoint(x: x1, y: y1))
    }

    func curve(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addCurve(to: CGPoint(x: x, y: y), controlPoint1: CGPoint(x: x1, y: y1), controlPoint2: CGPoint(x: x2, y: y2))
    }
}
