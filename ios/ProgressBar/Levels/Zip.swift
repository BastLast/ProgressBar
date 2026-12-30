import UIKit

/// What the zip looks like, its middle being that of the bar.
final class Zip: UIView {
    static let tooth: CGFloat = 13
    private static let wide: CGFloat = 16
    private let paint: Paint, reach: CGFloat
    var time: CGFloat = 0, place: CGFloat = 0, strain: CGFloat = 0, lean: CGFloat = 0
    /// Seconds since the thread sprang out.
    var sprung: CGFloat = 9
    var thread: CGFloat?, isStuck = false

    init(_ paint: Paint, reach: CGFloat) {
        self.paint = paint
        self.reach = reach
        super.init(frame: CGRect(x: 0, y: 0, width: reach * 2 + 120, height: 220))
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { nil }

    override func didMoveToWindow() { super.didMoveToWindow(); sharpen() }

    private var x: CGFloat { (place * 2 - 1) * reach }
    /// How far each side is from the middle, there.
    private func gap(_ there: CGFloat) -> CGFloat { there <= x ? 0 : 46 * (1 - exp(-(there - x) / 110)) * (1 - 0.25 * strain) }

    private func stroke(_ path: UIBezierPath, _ color: UIColor, _ width: CGFloat) {
        path.lineWidth = width
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        color.setStroke()
        path.stroke()
    }

    private func line(_ from: CGPoint, _ to: CGPoint, _ color: UIColor, _ width: CGFloat) {
        let path = UIBezierPath()
        path.move(to: from)
        path.addLine(to: to)
        stroke(path, color, width)
    }

    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    override func draw(_ rect: CGRect) {
        guard let on = UIGraphicsGetCurrentContext() else { return }
        on.translateBy(x: bounds.midX, y: bounds.midY)
        // What is closed is the bar
        let first = -reach + Zip.wide / 2
        line(CGPoint(x: first, y: 0), CGPoint(x: max(first, x), y: 0), paint.fill, Zip.wide)
        sides()
        teeth()
        curl()
        slider(on)
    }

    private func sides() {
        for side in [-1, 1] as [CGFloat] {
            let tape = UIBezierPath()
            tape.move(to: CGPoint(x: x, y: side * Zip.wide / 4))
            var there = x
            while there < reach - 6 {
                there = min(there + 12, reach - 6)
                tape.addLine(to: CGPoint(x: there, y: side * (gap(there) + Zip.wide / 4)))
            }
            stroke(tape, shade(0.28), Zip.wide / 2 + 3)
        }
    }

    /// One side then the other, as they bite.
    private func teeth() {
        var there = -reach + 12, side: CGFloat = 1
        while there < reach - 6 {
            if there < x {
                line(CGPoint(x: there, y: side * 5), CGPoint(x: there, y: side * -2), paint.ground.withAlphaComponent(0.55), 3.5)
            } else {
                let y = side * gap(there)
                line(CGPoint(x: there, y: y), CGPoint(x: there, y: y - side * 6), shade(0.85), 4.5)
            }
            there += Zip.tooth
            side = -side
        }
    }

    /// The thread is seen once it is bitten; then it flies off.
    private func curl() {
        let seen = isStuck ? 1 : 1 - sprung / 0.5
        guard let thread, seen > 0 else { return }
        let fly = isStuck ? 0 : (1 - seen) * 60, at = (thread * 2 - 1) * reach + fly * 0.5
        let curl = UIBezierPath()
        curl.move(to: CGPoint(x: at + 6, y: -4 - fly))
        curl.addCurve(to: CGPoint(x: at + 40, y: -34 - fly), controlPoint1: CGPoint(x: at + 22 + strain * 10, y: -30 - fly), controlPoint2: CGPoint(x: at + 44, y: -4 - fly))
        curl.addCurve(to: CGPoint(x: at + 62, y: -40 - fly), controlPoint1: CGPoint(x: at + 38, y: -52 - fly), controlPoint2: CGPoint(x: at + 58, y: -52 - fly))
        stroke(curl, paint.ink.withAlphaComponent(seen), 3)
    }

    private func slider(_ on: CGContext) {
        on.saveGState()
        on.translateBy(x: x + sin(time * 60) * strain * 2.5, y: 0)
        on.saveGState()
        on.translateBy(x: 2, y: 4)
        on.rotate(by: lean + sin(time * 2.2) * 0.035)
        let tab = UIBezierPath(roundedRect: CGRect(x: -11, y: -4, width: 22, height: 58), cornerRadius: 11)
        stroke(tab, paint.ground, 12)
        stroke(tab, paint.ink, 6)
        on.restoreGState()
        let body = UIBezierPath()
        body.move(to: CGPoint(x: -20, y: -10))
        body.addLine(to: CGPoint(x: 8, y: -19))
        body.addQuadCurve(to: CGPoint(x: 20, y: -10), controlPoint: CGPoint(x: 20, y: -20))
        body.addLine(to: CGPoint(x: 20, y: 10))
        body.addQuadCurve(to: CGPoint(x: 8, y: 19), controlPoint: CGPoint(x: 20, y: 20))
        body.addLine(to: CGPoint(x: -20, y: 10))
        body.close()
        stroke(body, paint.ground, 10)
        paint.ink.setFill()
        body.fill()
        stroke(body, paint.ink, 4)
        line(CGPoint(x: -6, y: 0), CGPoint(x: 8, y: 0), paint.ground, 4)
        on.restoreGState()
    }
}
