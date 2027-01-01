import UIKit

/// The few strokes that some scenes are drawn with, under the same names as on Android (Crayon.kt), for a drawing to be
/// the same on both: whoever changes one of them changes the other. Used while a `Picture` is being drawn.
struct Crayon {
    let on: Picture
    /// Seconds the drawing has lived.
    let time: CGFloat

    var ink: UIColor { on.paint.ink }
    var fill: UIColor { on.paint.fill }
    var ground: UIColor { on.paint.ground }
    var onFill: UIColor { on.paint.onFill }
    var track: UIColor { on.paint.track }

    func shade(_ amount: CGFloat) -> UIColor { on.shade(amount) }
    func pick<T>(_ isSo: Bool, _ yes: T, _ no: T) -> T { isSo ? yes : no }

    /// So many times, told which one it is, from 0.
    func each(_ count: Int, _ draw: (CGFloat) -> Void) { for one in 0..<count { draw(CGFloat(one)) } }
    /// What is left of a count that goes round.
    func mod(_ a: CGFloat, _ b: CGFloat) -> CGFloat { (a.truncatingRemainder(dividingBy: b) + b).truncatingRemainder(dividingBy: b) }

    func power(_ a: CGFloat, _ b: CGFloat) -> CGFloat { pow(a, b) }

    func either(_ isSo: Bool, _ yes: CGFloat, _ no: CGFloat) -> CGFloat { isSo ? yes : no }

    func fill(_ path: UIBezierPath, _ colour: UIColor) { on.fill(path, colour) }
    func trace(_ path: UIBezierPath, _ colour: UIColor, _ width: CGFloat) { on.stroke(path, colour, width) }
    func line(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ colour: UIColor, _ width: CGFloat) { on.stroke(x, y, x2, y2, colour, width) }
    func disc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ colour: UIColor) { on.circle(x, y, max(0, radius), colour) }
    func ring(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ colour: UIColor, _ width: CGFloat) { on.circle(x, y, max(0, radius), colour, line: width) }
    func oval(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ colour: UIColor) { on.oval(left, top, right, bottom, colour) }

    private func rounded(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat) -> UIBezierPath {
        let frame = CGRect(x: left, y: top, width: max(0, right - left), height: max(0, bottom - top))
        return round == 0 ? UIBezierPath(rect: frame) : UIBezierPath(roundedRect: frame, cornerRadius: min(round, frame.width / 2, frame.height / 2))
    }

    func box(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat, _ colour: UIColor) { on.fill(rounded(left, top, right, bottom, round), colour) }
    func frame(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat, _ colour: UIColor, _ width: CGFloat) { on.stroke(rounded(left, top, right, bottom, round), colour, width) }

    /// A part of a circle, in degrees from its right and clockwise.
    func arc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ from: CGFloat, _ over: CGFloat, _ colour: UIColor, _ width: CGFloat) {
        let arc = UIBezierPath(arcCenter: CGPoint(x: x, y: y), radius: radius, startAngle: from * .pi / 180, endAngle: (from + over) * .pi / 180, clockwise: over > 0)
        on.stroke(arc, colour, width)
    }

    /// Written around its middle, or only its outline.
    func write(_ text: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ colour: UIColor, _ outline: CGFloat = 0) {
        let font = Fonts.heavy(size)
        var how: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: colour, .kern: size >= 40 ? -size * 0.04 : 0]
        if outline > 0 { how[.strokeWidth] = outline / size * 100; how[.strokeColor] = colour }
        let words = NSAttributedString(string: text, attributes: how), wide = words.size().width
        words.draw(at: CGPoint(x: x - wide / 2, y: y + size * 0.364 - font.ascender))
    }

    /// Drawn from there, turned by some degrees.
    func at(_ x: CGFloat, _ y: CGFloat, turn: CGFloat = 0, wide: CGFloat = 1, high: CGFloat = 1, _ draw: () -> Void) {
        on.at(x, y, turn: turn, scale: CGSize(width: wide, height: high), draw)
    }

    func clip(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ draw: () -> Void) {
        on.clip(UIBezierPath(rect: CGRect(x: left, y: top, width: max(0, right - left), height: max(0, bottom - top))), draw)
    }

    func through(_ places: CGFloat..., isClosed: Bool = true) -> UIBezierPath {
        let path = UIBezierPath()
        for index in stride(from: 0, to: places.count, by: 2) {
            let place = CGPoint(x: places[index], y: places[index + 1])
            index == 0 ? path.move(to: place) : path.addLine(to: place)
        }
        if isClosed { path.close() }
        return path
    }

    func from(_ x: CGFloat, _ y: CGFloat, _ build: (UIBezierPath) -> Void) -> UIBezierPath { .from(x, y, build) }
}

extension UIColor {
    /// The same colour, seen through: over what it may already be.
    func faded(_ opacity: CGFloat) -> UIColor { withAlphaComponent(min(1, max(0, opacity))) }
}
