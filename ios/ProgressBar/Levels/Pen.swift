import UIKit

/// The few strokes that scenes are drawn with.
extension UIBezierPath {
    func line(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat) {
        move(to: CGPoint(x: x, y: y))
        addLine(to: CGPoint(x: toX, y: toY))
    }

    func chain(_ points: [(CGFloat, CGFloat)], closed: Bool = false) {
        for (index, point) in points.enumerated() {
            let point = CGPoint(x: point.0, y: point.1)
            if index == 0 { move(to: point) } else { addLine(to: point) }
        }
        if closed { close() }
    }

    func disc(_ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ high: CGFloat? = nil) {
        let high = high ?? wide
        append(UIBezierPath(ovalIn: CGRect(x: x - wide, y: y - high, width: wide * 2, height: high * 2)))
    }

    func box(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat = 0) {
        append(UIBezierPath(roundedRect: CGRect(x: left, y: top, width: right - left, height: bottom - top), cornerRadius: round))
    }

    /// From where the path is, by way of two points.
    func bend(_ ax: CGFloat, _ ay: CGFloat, _ bx: CGFloat, _ by: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addCurve(to: CGPoint(x: x, y: y), controlPoint1: CGPoint(x: ax, y: ay), controlPoint2: CGPoint(x: bx, y: by))
    }

    /// A part of a circle, in degrees from the right, clockwise; closed by its chord when it is to be filled.
    func arc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ from: CGFloat, _ sweep: CGFloat, closed: Bool = false) {
        let arc = UIBezierPath(arcCenter: CGPoint(x: x, y: y), radius: radius, startAngle: from * .pi / 180, endAngle: (from + sweep) * .pi / 180, clockwise: true)
        if closed { arc.close() }
        append(arc)
    }
}

extension UIView {
    /// A part of a drawing that moves by itself: its origin is where it is put.
    func part(_ x: CGFloat = 0, _ y: CGFloat = 0) -> UIView {
        let part = UIView()
        part.isUserInteractionEnabled = false
        addSubview(part)
        return part.at(x, y)
    }
}

extension CGFloat {
    /// Goes towards a goal, faster when it is far.
    func towards(_ goal: CGFloat, _ speed: CGFloat, _ dt: Double) -> CGFloat { self + (goal - self) * Swift.min(1, speed * CGFloat(dt)) }
}
