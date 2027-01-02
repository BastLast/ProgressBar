import UIKit

/// The greasy mark a finger left from point to point, with its print at both ends, as the light shows it.
final class Smear: UIView {
    /// In degrees: from where the light catches the mark, where it is at its best, and where it is lost again.
    private static let dark = 6.0, bright = 20.0, dazzled = 32.0, tooFar = 46.0
    private let paint: Paint, points: [CGPoint]
    /// How far the phone is tilted, in degrees.
    var tilt = 0.0 { didSet { if gleam > 0 || isSeen { isSeen = gleam > 0; setNeedsDisplay() } } }
    /// How much of it is gone for good, from 0 to 1.
    var wiped = 0.0
    private var isSeen = false

    init(_ paint: Paint, _ points: [CGPoint]) {
        self.paint = paint
        self.points = points
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { nil }

    override func didMoveToWindow() { super.didMoveToWindow(); sharpen() }

    private func smooth(_ share: Double) -> Double { let x = share.clamped(0, 1); return x * x * (3 - 2 * x) }

    /// How much of the light a whole mark sends back, from 0 to 1, and what is left of this one.
    var light: Double { smooth((tilt - Smear.dark) / (Smear.bright - Smear.dark)) * smooth((Smear.tooFar - tilt) / (Smear.tooFar - Smear.dazzled)) }
    var gleam: Double { (1 - wiped) * light }

    /// The reflection slides along the mark with the tilt, and is halfway when the light is at its best.
    private var shine: CGPoint {
        let steps = zip(points, points.dropFirst()), whole = steps.reduce(0) { $0 + $1.0.distance(to: $1.1) }
        var left = whole * CGFloat(((tilt - Smear.dark) / (Smear.tooFar - Smear.dark)).clamped(0, 1))
        for (from, to) in steps {
            let far = from.distance(to: to)
            if left <= far { let share = left / far; return CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share) }
            left -= far
        }
        return points.last!
    }

    override func draw(_ rect: CGRect) {
        guard gleam > 0, let on = UIGraphicsGetCurrentContext() else { return }
        let shine = shine
        func stroke(_ path: UIBezierPath, _ width: CGFloat, _ share: Double) {
            let light = [1, 0.45].map { paint.ink.withAlphaComponent(CGFloat(gleam * share * $0)).cgColor }
            guard let shades = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: light as CFArray, locations: nil) else { return }
            on.saveGState()
            on.addPath(path.cgPath.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 1))
            on.clip()
            on.drawRadialGradient(shades, startCenter: shine, startRadius: 0, endCenter: shine, endRadius: 150, options: .drawsAfterEndLocation)
            on.restoreGState()
        }
        let trail = UIBezierPath()
        trail.move(to: points[0])
        points.dropFirst().forEach(trail.addLine)
        // Fading towards its edges, as grease does
        for width in [46, 41, 36, 31, 26, 21] as [CGFloat] { stroke(trail, width, 0.16) }
        for (end, turn) in [(points[0], -18), (points.last!, 14)] as [(CGPoint, CGFloat)] { stroke(ridges(end, turn * .pi / 180), 2.5, 0.9) }
    }

    /// Those of a fingerprint.
    private func ridges(_ middle: CGPoint, _ turn: CGFloat) -> UIBezierPath {
        let print = UIBezierPath()
        for ridge in 1...4 {
            for (from, sweep) in [(150, 240), (50, 70)] as [(CGFloat, CGFloat)] where ridge > 1 || from == 150 {
                print.append(UIBezierPath(arcCenter: .zero, radius: CGFloat(ridge), startAngle: from * .pi / 180, endAngle: (from + sweep) * .pi / 180, clockwise: true))
            }
        }
        print.apply(CGAffineTransform(translationX: middle.x, y: middle.y).rotated(by: turn).scaledBy(x: 6.5, y: 8.5))
        return print
    }
}
