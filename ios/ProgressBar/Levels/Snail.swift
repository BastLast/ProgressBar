import UIKit

/// The snail of SlowSnail, drawn as on Android: its body in the ink, its shell in the colour of the bar.
/// The finger takes it by the whole view; its foot lies on the bar, which crosses the view at `line`.
final class Snail: Grip {
    static let line: CGFloat = 105
    private let paint: Paint
    /// Seconds, for whatever moves by itself; how far along the bar it is, from 0 to 1.
    var time: CGFloat = 0, way: CGFloat = 0
    /// How fast it crawls, and how far it is out of its shell, then its horns out of its head; from 0 to 1.
    var pace: CGFloat = 0, out: CGFloat = 1, horns: CGFloat = 0.6
    var isAfraid = false

    init(_ paint: Paint) {
        self.paint = paint
        super.init(frame: CGRect(x: 0, y: 0, width: 160, height: 150))
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) { nil }

    /// Draws it as it is now, as sharp as the window asks for.
    func refresh() {
        sharpen()
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let on = UIGraphicsGetCurrentContext() else { return }
        on.translateBy(x: bounds.midX, y: Snail.line - 7)
        on.scaleBy(x: 1.15, y: 1.15)
        // A wave goes through its foot as it crawls
        let crawl = sin(way * 130) * pace
        if out > 0.04 {
            on.saveGState()
            on.scaleBy(x: out * (1 + crawl * 0.05), y: 0.5 + out / 2)
            body(crawl)
            on.restoreGState()
        }
        on.saveGState()
        on.translateBy(x: -6 - crawl * 1.5 + (isAfraid ? sin(time * 70) * 0.9 : 0), y: (1 - out) * 5)
        on.rotate(by: (crawl * 3 - (1 - out) * 9) * .pi / 180)
        shell()
        on.restoreGState()
        if isAfraid && out < 0.3 { eyesInTheDark() }
    }

    // MARK: Its parts

    private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private func path(_ x: CGFloat, _ y: CGFloat, _ build: (UIBezierPath) -> Void) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: p(x, y))
        build(path)
        return path
    }

    private func stroke(_ path: UIBezierPath, _ color: UIColor, _ width: CGFloat) {
        path.lineWidth = width
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        color.setStroke()
        path.stroke()
    }

    private func line(_ from: CGPoint, _ to: CGPoint, _ color: UIColor, _ width: CGFloat) {
        stroke(path(from.x, from.y) { $0.addLine(to: to) }, color, width)
    }

    private func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: UIColor) {
        color.setFill()
        UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)).fill()
    }

    /// Edged with the ground, which tells the parts apart where they have one colour.
    private func part(_ path: UIBezierPath, _ color: UIColor) {
        stroke(path, paint.ground, 7)
        color.setFill()
        path.fill()
    }

    private func body(_ crawl: CGFloat) {
        let nod = sin(time * 1.6) * 1.2 + crawl * 1.5
        // The far horn, behind the head
        horn(39, -31 + nod, 7, -21, paint.mid)
        part(path(-50, 0) {
            $0.addCurve(to: self.p(-8, -13), controlPoint1: self.p(-38, -9), controlPoint2: self.p(-26, -13))
            $0.addCurve(to: self.p(25, -24 + nod), controlPoint1: self.p(12, -13), controlPoint2: self.p(21, -13))
            $0.addCurve(to: self.p(51, -25 + nod), controlPoint1: self.p(28, -36 + nod), controlPoint2: self.p(48, -38 + nod))
            $0.addCurve(to: self.p(42, 0), controlPoint1: self.p(54, -12 + nod), controlPoint2: self.p(44, -6))
            $0.close()
        }, paint.ink)
        horn(44, -31 + nod, 13, -19, paint.ink)
        // Feeler, smile and cheek
        line(p(50, -20 + nod), p(50 + 6 * horns.clamped(0, 1), -18 + nod), paint.ink, 3.5)
        stroke(UIBezierPath(arcCenter: p(43, -22.5 + nod), radius: 5.8, startAngle: 25 * .pi / 180, endAngle: 115 * .pi / 180, clockwise: true), paint.ground, 2.5)
        dot(35, -20 + nod, 2.4, paint.mid)
        // The folds of its foot run backwards
        for fold in 0..<6 {
            let x = -34 + (CGFloat(fold) * 12 + 72 - (way * 900).truncatingRemainder(dividingBy: 12)).truncatingRemainder(dividingBy: 72)
            if x < 34 { line(p(x, -3), p(x + 3, -6), paint.mid, 2) }
        }
    }

    /// Each horn bears an eye, that blinks now and then.
    private func horn(_ x: CGFloat, _ y: CGFloat, _ reachX: CGFloat, _ reachY: CGFloat, _ color: UIColor) {
        let long = horns.clamped(0.12, 1), tip = p(x + reachX * long + sin(time * 2.1 + reachX) * 2.5 * long, y + reachY * long)
        stroke(path(x, y + 4) { $0.addQuadCurve(to: tip, controlPoint: self.p(x + reachX * 0.2, y + reachY * long * 0.6)) }, color, 4)
        dot(tip.x, tip.y, 7.5, paint.ground)
        dot(tip.x, tip.y, 6, color)
        if time.truncatingRemainder(dividingBy: 3.7) > 0.14 {
            dot(tip.x + 1.6, tip.y, 2.6, paint.ground)
        } else {
            line(p(tip.x - 2.5, tip.y), p(tip.x + 3.5, tip.y), paint.ground, 2)
        }
    }

    private func shell() {
        part(path(-29, -7) {
            $0.addCurve(to: self.p(4, -60), controlPoint1: self.p(-46, -34), controlPoint2: self.p(-22, -65))
            $0.addCurve(to: self.p(22, -7), controlPoint1: self.p(32, -55), controlPoint2: self.p(40, -22))
            $0.addQuadCurve(to: self.p(-29, -7), controlPoint: self.p(0, 0))
            $0.close()
        }, paint.fill)
        // From the mouth of the shell to its heart
        let spiral = UIBezierPath()
        for step in 0...60 {
            let turn = CGFloat(step) / 60, angle = (0.3 - turn * 4.2) * .pi, radius = 26 * (1 - turn * 0.9)
            let point = p(-2 + cos(angle) * radius, -31 + sin(angle) * radius * 0.92)
            step == 0 ? spiral.move(to: point) : spiral.addLine(to: point)
        }
        stroke(spiral, paint.onFill, 4)
    }

    /// Hidden, it still looks out: two eyes in the mouth of the shell.
    private func eyesInTheDark() {
        paint.ground.setFill()
        UIBezierPath(ovalIn: CGRect(x: -4, y: -31, width: 31, height: 25)).fill()
        for eye in [6, 17] as [CGFloat] {
            if time.truncatingRemainder(dividingBy: 0.9) > 0.12 {
                dot(eye, -18, 5, paint.ink)
                dot(eye + 1.5, -17.5, 2.3, paint.ground)
            } else {
                line(p(eye - 4, -18), p(eye + 4, -18), paint.ink, 2.5)
            }
        }
    }
}
