import UIKit

/// The drawing of a level: its origin is the middle of the bar, as that of the Android game, so that both are drawn with
/// the same numbers. Its parts are shapes, which the level moves rather than draws again.
final class Scenery: UIView {
    private let paint: Paint
    /// From the middle of the bar to one of its ends, and to the edges of the screen.
    let reach: CGFloat, top: CGFloat, low: CGFloat, right: CGFloat

    /// Under the bar and the number, unless it is over them.
    init(_ level: Level, over: Bool = false) {
        paint = level.paint
        reach = level.barWidth / 2
        top = -level.barY
        low = level.H - level.barY
        right = level.W / 2
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        if over { level.addSubview(self) } else { level.insertSubview(self, at: 0) }
        at(level.W / 2, level.barY)
    }

    required init?(coder: NSCoder) { nil }

    /// The ink and the ground in one shade: 0 is the ground, 1 the ink.
    func shade(_ amount: CGFloat) -> UIColor { paint.ink.over(paint.ground, amount) }
    /// Whether the drawing is dark on a light ground: shadows are dark in any look.
    var isInkDark: Bool {
        var ink: CGFloat = 0, ground: CGFloat = 0
        paint.ink.getWhite(&ink, alpha: nil)
        paint.ground.getWhite(&ground, alpha: nil)
        return ink < ground
    }
    func toStage(_ p: CGPoint) -> CGPoint { p - center }
}

/// How the parts of a drawing are added to it, or to a group of them that moves as one.
extension UIView {
    func group(_ x: CGFloat = 0, _ y: CGFloat = 0) -> UIView {
        let group = UIView()
        group.isUserInteractionEnabled = false
        addSubview(group)
        return group.at(x, y)
    }

    /// A group seen only within a frame, which changes nothing to the places inside.
    func window(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, round: CGFloat = 0) -> UIView {
        let window = group((x + x2) / 2, (y + y2) / 2)
        window.bounds = CGRect(x: x, y: y, width: x2 - x, height: y2 - y)
        window.clipsToBounds = true
        window.layer.cornerRadius = round
        return window
    }

    @discardableResult
    func disc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0) -> Shape {
        oval(x - radius, y - radius, x + radius, y + radius, fill, stroke: stroke, width: width)
    }

    @discardableResult
    func oval(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0) -> Shape {
        piece(fill: fill, stroke: stroke, width: width) { $0.addEllipse(CGRect(x: x, y: y, width: x2 - x, height: y2 - y)) }
    }

    @discardableResult
    func box(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, round: CGFloat = 0, _ fill: UIColor? = nil, stroke: UIColor? = nil, width: CGFloat = 0) -> Shape {
        let frame = CGRect(x: x, y: y, width: x2 - x, height: y2 - y)
        return piece(fill: fill, stroke: stroke, width: width) { $0.append(round == 0 ? UIBezierPath(rect: frame) : UIBezierPath(roundedRect: frame, cornerRadius: min(round, frame.width / 2, frame.height / 2))) }
    }

    @discardableResult
    func line(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ colour: UIColor, _ width: CGFloat) -> Shape {
        piece(stroke: colour, width: width) { $0.move(to: CGPoint(x: x, y: y)); $0.addLine(to: CGPoint(x: x2, y: y2)) }
    }

    /// A part of a circle, in degrees from its right and clockwise.
    @discardableResult
    func arc(_ radius: CGFloat, from: CGFloat, over: CGFloat, _ colour: UIColor, _ width: CGFloat) -> Shape {
        piece(stroke: colour, width: width) { $0.addArc(withCenter: .zero, radius: radius, startAngle: from * .pi / 180, endAngle: (from + over) * .pi / 180, clockwise: true) }
    }

    /// A surface with straight sides.
    @discardableResult
    func facet(_ colour: UIColor, _ points: (CGFloat, CGFloat)...) -> Shape {
        piece(fill: colour) { path in
            for (index, point) in points.enumerated() {
                index == 0 ? path.move(to: CGPoint(x: point.0, y: point.1)) : path.addLine(to: CGPoint(x: point.0, y: point.1))
            }
            path.close()
        }
    }
}

extension CGFloat {
    /// Goes towards a goal, faster when it is far.
    func towards(_ goal: CGFloat, _ speed: CGFloat, _ dt: CGFloat) -> CGFloat { self + (goal - self) * Swift.min(1, speed * dt) }
}
