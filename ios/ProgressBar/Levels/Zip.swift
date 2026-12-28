import UIKit

/// The bar is a zip, to be closed. It bites a thread on the way, twice: pulling harder does nothing, it has to go
/// back a little first, as on a coat.
final class Level78: Level {
    static let threads: [CGFloat] = [0.47, 0.8]
    /// How far to go back for the thread to come out.
    static let back: CGFloat = 0.08
    private static let start: CGFloat = 0.03

    private lazy var zip = Zip(paint, reach: barWidth / 2)
    /// Where the slider is, from 0 on the left to 1.
    private(set) var spot = Level78.start
    /// How many threads are behind, and whether the next one is bitten.
    private var freed = 0
    private(set) var isStuck = false
    /// Where the finger took it.
    private var held: CGFloat?
    private var strain: CGFloat = 0, isHurt = false
    private var last = Level78.start, tooth = 0

    /// Where the slider is on the screen.
    var slider: CGPoint { CGPoint(x: barLeft + spot * barWidth, y: line) }

    /// Lower than usual, for the open zip not to touch the number.
    private var line: CGFloat { barY + 42 }

    override func build() {
        bar.isHidden = true
        bar.center.y = line
        add(zip, W / 2, line)
        zip.named("zip")
        lay()
    }

    /// The zip has a noise of its own.
    override func step(_ degree: Int, _ share: Float) {}

    override func down(_ p: CGPoint) {
        let far = p.x - slider.x
        held = abs(far) < 48 && p.y > line - 48 && p.y < line + 106 ? far : nil
    }

    override func up(_ p: CGPoint) {
        held = nil
        strain = 0
        isHurt = false
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        let goal = (p.x - held - barLeft) / barWidth
        if isStuck && goal < Level78.threads[freed] - Level78.back {
            // Far enough: the thread springs out
            isStuck = false
            freed += 1
            zip.sprung = 0
            strain = 0
            isHurt = false
            Sounds.shared.play(.peel)
            tap()
        }
        let limit = freed < Level78.threads.count ? Level78.threads[freed] : 1
        if goal > limit && freed < Level78.threads.count {
            if !isStuck {
                isStuck = true
                Sounds.shared.play(.knock)
                tap(.medium)
            }
            strain = ((goal - limit) / 0.12).clamped(0, 1)
            if strain == 1 && !isHurt {
                isHurt = true
                shake(zip)
            }
        } else {
            strain = 0
            if goal < limit - 0.02 { isHurt = false }
        }
        spot = goal.clamped(Level78.start, limit)
        let teeth = Int(spot * barWidth / Zip.tooth)
        if teeth / 3 != tooth / 3 { Sounds.shared.play(.click) }
        tooth = teeth
        filled = spot > 0.985 ? 100 : Double(spot) * 100
        if isWon { bar.isHidden = false; zip.isHidden = true }
    }

    override func tick(_ dt: Double) {
        let speed = (spot - last) / CGFloat(max(dt, 0.001))
        last = spot
        zip.lean += ((speed * 1.05).clamped(-0.9, 0.9) - strain * 0.42 - zip.lean) * CGFloat(min(1, dt * 10))
        zip.sprung += CGFloat(dt)
        lay()
    }

    private func lay() {
        zip.time = CGFloat(time)
        zip.place = spot
        zip.strain = strain
        // Where the thread is: the one bitten, or the last one that flew off
        zip.thread = isStuck ? Level78.threads[freed] : freed > 0 ? Level78.threads[freed - 1] : nil
        zip.isStuck = isStuck
        zip.setNeedsDisplay()
    }
}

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
