import UIKit

/// The cat of SleepingCat, drawn as on Android: in the ink of the look, each of its parts edged with the ground.
/// Its origin is where its paws are, a third of the way up from the bottom of the view.
final class Cat: UIView {
    private let paint: Paint
    /// Seconds, for whatever moves by itself; how far it is up, from 0 lying to 1 standing.
    var time: CGFloat = 0, up: CGFloat = 0
    /// How far it walked, and how fast it goes, from 0 to 1.
    var walked: CGFloat = 0, hurry: CGFloat = 0
    /// From -1 looking left to 1 looking right.
    var face: CGFloat = 1
    var isAwake = false, isPurring = false
    /// How pleased it is of being stroked, from 0 to 1, and seconds since it rolled over, if it does.
    var pleased: CGFloat = 0, rolled: CGFloat?
    /// Seconds it takes to roll over, enjoy it, and lie down again.
    static let onItsBack = 3.6
    /// How high it is in its leap, and whether it is off the bar, where it casts a shadow.
    var leap: CGFloat = 0, hasShadow = false
    /// Where what it looks at is, from its paws.
    var target: CGPoint?

    private static let size: CGFloat = 1.18
    private let origin = CGPoint(x: 170, y: 190)

    init(_ paint: Paint) {
        self.paint = paint
        super.init(frame: CGRect(x: 0, y: 0, width: 340, height: 220))
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityLabel = "🐈"
    }

    required init?(coder: NSCoder) { nil }

    override func didMoveToWindow() { super.didMoveToWindow(); sharpen() }

    /// Puts its paws there.
    func stand(at paws: CGPoint) {
        center = CGPoint(x: paws.x - origin.x + bounds.midX, y: paws.y - origin.y + bounds.midY)
        setNeedsDisplay()
    }

    private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private func path(_ x: CGFloat, _ y: CGFloat, _ build: (UIBezierPath) -> Void) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: p(x, y))
        build(path)
        return path
    }

    override func draw(_ rect: CGRect) {
        guard let on = UIGraphicsGetCurrentContext() else { return }
        on.translateBy(x: origin.x, y: origin.y)
        if hasShadow {
            paint.ink.withAlphaComponent(0.16).setFill()
            let wide = 72 - leap * 0.5
            UIBezierPath(ovalIn: CGRect(x: -wide, y: -5, width: wide * 2, height: 12)).fill()
        }
        on.translateBy(x: isPurring ? sin(time * 90) * (0.8 + pleased) : 0, y: -leap)
        on.saveGState()
        // Turning round, it is seen thinner for an instant
        on.scaleBy(x: (abs(face) < 0.25 ? (face < 0 ? -0.25 : 0.25) : face) * Cat.size, y: Cat.size)
        if up >= 0.5 { standing(on) } else if let rolled { rolling(on, rolled) } else { lying(on) }
        on.restoreGState()
        if let rolled { heart(on, rolled) }
        if rolled == nil && !isAwake && up == 0 && !isPurring { snore() }
    }

    // MARK: Its parts

    private func stroke(_ path: UIBezierPath, _ color: UIColor, _ width: CGFloat) {
        path.lineWidth = width
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        color.setStroke()
        path.stroke()
    }

    private func part(_ path: UIBezierPath) {
        stroke(path, paint.ground, 7)
        paint.ink.setFill()
        path.fill()
    }

    private func limb(_ path: UIBezierPath, _ width: CGFloat, _ color: UIColor? = nil) {
        stroke(path, paint.ground, width + 7)
        stroke(path, color ?? paint.ink, width)
    }

    private func stripe(_ from: CGPoint, _ to: CGPoint, _ bend: CGFloat) {
        stroke(path(from.x, from.y) { $0.addQuadCurve(to: to, controlPoint: self.p((from.x + to.x) / 2 + bend, (from.y + to.y) / 2)) }, paint.ground, 4.5)
    }

    /// From 0 to 1 while a value goes from one to another, without a jolt.
    private func ease(_ value: CGFloat, _ from: CGFloat, _ to: CGFloat) -> CGFloat {
        let share = ((value - from) / (to - from)).clamped(0, 1)
        return share * share * (3 - 2 * share)
    }

    /// It gathers itself, turns over, wriggles on its back, and turns back.
    private func rolling(_ on: CGContext, _ since: CGFloat) {
        let end = CGFloat(Cat.onItsBack), over = min(ease(since, 0, 0.5), 1 - ease(since, end - 0.5, end))
        // Flat in the middle of the turn, where one drawing gives way to the other
        on.saveGState()
        on.translateBy(x: 0, y: -16 * sin(over * .pi))
        on.scaleBy(x: 1, y: 1 - 0.45 * sin(over * .pi))
        if over < 0.5 { lying(on) } else { onItsBack(on) }
        on.restoreGState()
    }

    /// Its belly to the sky, its paws in the air.
    private func onItsBack(_ on: CGContext) {
        let wriggle = sin(time * 7)
        limb(path(-68, -14) {
            $0.addCurve(to: self.p(-114 + wriggle * 3, -34 - wriggle * 5), controlPoint1: self.p(-92, -4), controlPoint2: self.p(-112, -12))
        }, 13)
        on.saveGState()
        on.rotate(by: wriggle * 0.028)
        part(path(-62, 0) {
            $0.addCurve(to: self.p(-54, -52), controlPoint1: self.p(-92, -4), controlPoint2: self.p(-88, -44))
            $0.addCurve(to: self.p(48, -42), controlPoint1: self.p(-20, -60), controlPoint2: self.p(22, -54))
            $0.addCurve(to: self.p(46, 0), controlPoint1: self.p(70, -30), controlPoint2: self.p(70, 0))
            $0.close()
        })
        // The fur of the belly
        for (across, down) in [(-34, -20), (-10, -25), (14, -20)] as [(CGFloat, CGFloat)] {
            stroke(path(across - 7, down) { $0.addQuadCurve(to: self.p(across + 7, down), controlPoint: self.p(across, down + 9)) }, paint.ground, 3.5)
        }
        on.restoreGState()
        for (index, hip) in ([-56, -34, 22, 42] as [CGFloat]).enumerated() {
            let kick = sin(time * 7 + CGFloat(index) * 1.7) * 5, side: CGFloat = index < 2 ? -1 : 1
            limb(path(hip, -44) {
                $0.addQuadCurve(to: self.p(hip + kick, -72), controlPoint: self.p(hip + side * 3, -62))
                // The paw hangs
                $0.addLine(to: self.p(hip + kick + 7, -70))
            }, 12)
        }
        on.saveGState()
        on.translateBy(x: 76, y: -34)
        on.rotate(by: (158 + wriggle * 4) * .pi / 180)
        head(on, open: 0, tilt: 0)
        on.restoreGState()
    }

    /// Out of its belly, once it is over; its outline tells it from the cat, whatever the look.
    private func heart(_ on: CGContext, _ since: CGFloat) {
        let age = since - 0.55, end = CGFloat(Cat.onItsBack)
        let size = ease(age, 0, 0.25) * (1 + 0.25 * sin(ease(age, 0.1, 0.5) * .pi)) * (1 - ease(since, end - 0.6, end - 0.3))
        guard size > 0.05 else { return }
        on.saveGState()
        on.translateBy(x: -8 + sin(age * 3) * 4, y: -112 - age * 11)
        on.scaleBy(x: size * 1.4, y: size * 1.4)
        let heart = path(0, 13) {
            $0.addCurve(to: self.p(0, -7), controlPoint1: self.p(-22, -2), controlPoint2: self.p(-13, -17))
            $0.addCurve(to: self.p(0, 13), controlPoint1: self.p(13, -17), controlPoint2: self.p(22, -2))
            $0.close()
        }
        stroke(heart, paint.ground, 11)
        stroke(heart, paint.ink, 5)
        paint.fill.setFill()
        heart.fill()
        on.restoreGState()
    }

    /// Curled up, its chin on its paws and its tail around it. Stroked, its tail, its head, then its paws answer.
    private func lying(_ on: CGContext) {
        let breath = sin(time * 1.9), rise = up * 2
        on.saveGState()
        on.scaleBy(x: 1 - rise * 0.05, y: 1 + breath * 0.022 + rise * 0.14)
        part(path(-70, 0) {
            $0.addCurve(to: self.p(-54, -66), controlPoint1: self.p(-102, -8), controlPoint2: self.p(-92, -52))
            $0.addCurve(to: self.p(62, -46), controlPoint1: self.p(-20, -78), controlPoint2: self.p(34, -74))
            $0.addCurve(to: self.p(62, 0), controlPoint1: self.p(84, -24), controlPoint2: self.p(84, 0))
            $0.close()
        })
        stripe(p(-28, -71), p(-20, -54), -5)
        stripe(p(-10, -73), p(-3, -53), -5)
        stripe(p(8, -72), p(13, -55), -4)
        // The thigh
        stroke(path(-20, -8) { $0.addCurve(to: self.p(-62, -36), controlPoint1: self.p(-10, -34), controlPoint2: self.p(-40, -50)) }, paint.ground, 4)
        on.restoreGState()
        let tail = ease(pleased, 0.1, 0.35), cuddle = ease(pleased, 0.35, 0.6), stretch = ease(pleased, 0.6, 0.9)
        let flick = (max(0.6, sin(time * 1.1)) - 0.6) * (1 - tail) + tail * (0.9 + 0.35 * sin(time * 4))
        limb(path(-74, -12) {
            $0.addCurve(to: self.p(-10, -7), controlPoint1: self.p(-66, 4), controlPoint2: self.p(-34, -4))
            $0.addQuadCurve(to: self.p(14, -8 - flick * 26), controlPoint: self.p(4, -9))
        }, 13)
        // One paw after the other, as on a cushion
        for paw in (stretch > 0 ? [0, .pi] : [0]) as [CGFloat] {
            let push = max(0, sin(time * 6 + paw)) * stretch
            limb(path(40, -6) { $0.addLine(to: self.p(82 + stretch * 16 + push * 9, -6 - push * 9)) }, 11)
        }
        on.saveGState()
        on.translateBy(x: 54, y: -30 - breath * 0.8 - rise * 8 - cuddle * 9)
        on.rotate(by: cuddle * (-7 + 8 * sin(time * 2.6)) * .pi / 180)
        head(on, open: isAwake ? min(1, rise * 1.6) : 0, tilt: 0)
        on.restoreGState()
    }

    private func standing(_ on: CGContext) {
        let stretch = 0.72 + 0.28 * (up * 2 - 1), stride = walked / 17, swing = 11 * hurry
        on.saveGState()
        on.scaleBy(x: 1, y: stretch)
        legs(stride + .pi / 2, swing, paint.ink.over(paint.ground, 0.62), 6)
        let wag = sin(time * 5)
        limb(path(-48, -44) {
            $0.addCurve(to: self.p(-78 + wag * 5, -84), controlPoint1: self.p(-88, -40), controlPoint2: self.p(-92, -70))
            $0.addQuadCurve(to: self.p(-80 + wag * 11, -106), controlPoint: self.p(-68 + wag * 7, -96))
        }, 12)
        legs(stride, swing, paint.ink, 0)
        on.saveGState()
        on.rotate(by: sin(stride * 2) * 0.028 * hurry)
        part(path(-60, -34) {
            $0.addCurve(to: self.p(-6, -61), controlPoint1: self.p(-64, -62), controlPoint2: self.p(-34, -66))
            $0.addCurve(to: self.p(58, -46), controlPoint1: self.p(24, -58), controlPoint2: self.p(52, -70))
            $0.addCurve(to: self.p(8, -23), controlPoint1: self.p(62, -22), controlPoint2: self.p(38, -20))
            $0.addCurve(to: self.p(-60, -34), controlPoint1: self.p(-22, -20), controlPoint2: self.p(-56, -14))
            $0.close()
        })
        stripe(p(-34, -62), p(-30, -46), -4)
        stripe(p(-17, -61), p(-12, -44), -4)
        stripe(p(0, -59), p(4, -44), -4)
        on.restoreGState()
        on.restoreGState()
        on.saveGState()
        on.translateBy(x: 60, y: -72 * stretch + sin(stride * 2) * 1.8 * hurry)
        head(on, open: 1, tilt: 0.07)
        on.restoreGState()
    }

    private func legs(_ stride: CGFloat, _ swing: CGFloat, _ color: UIColor, _ inwards: CGFloat) {
        for (hip, phase) in [(-46 + inwards * 2.2, 0), (36 - inwards * 2, .pi)] as [(CGFloat, CGFloat)] {
            let step = sin(stride + phase) * swing, lift = max(0, cos(stride + phase)) * swing * 0.55
            limb(path(hip, -34) {
                $0.addQuadCurve(to: self.p(hip + step, -6 - lift), controlPoint: self.p(hip + step * 0.2 - 2, -18))
                $0.addLine(to: self.p(hip + step + 5, -6 - lift))
            }, 12, color)
        }
    }

    /// Its origin is the middle of the head; the eyes follow what it chases.
    private func head(_ on: CGContext, open: CGFloat, tilt: CGFloat) {
        on.rotate(by: tilt * sin(time * 1.3))
        part(path(-29, 2) {
            $0.addCurve(to: self.p(-27, -42), controlPoint1: self.p(-31, -8), controlPoint2: self.p(-31, -30))
            $0.addQuadCurve(to: self.p(-21, -42), controlPoint: self.p(-25, -46))
            $0.addLine(to: self.p(-9, -26))
            $0.addQuadCurve(to: self.p(9, -26), controlPoint: self.p(0, -28))
            $0.addLine(to: self.p(21, -42))
            $0.addQuadCurve(to: self.p(27, -42), controlPoint: self.p(25, -46))
            $0.addCurve(to: self.p(29, 2), controlPoint1: self.p(31, -30), controlPoint2: self.p(31, -8))
            $0.addCurve(to: self.p(0, 23), controlPoint1: self.p(28, 18), controlPoint2: self.p(13, 23))
            $0.addCurve(to: self.p(-29, 2), controlPoint1: self.p(-13, 23), controlPoint2: self.p(-28, 18))
            $0.close()
        })
        func line(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat, _ color: UIColor, _ width: CGFloat) {
            stroke(path(x, y) { $0.addLine(to: self.p(toX, toY)) }, color, width)
        }
        for side in [-1, 1] as [CGFloat] {
            line(side * 21, -33, side * 18, -26, paint.ground, 4)
            eye(side * 13, open, on)
            for whisker in [-1, 1] as [CGFloat] {
                line(side * 19, 10 + whisker * 2, side * 40, 9 + whisker * 6, paint.ground, 5)
                line(side * 28, 9.8 + whisker * 3.4, side * 41, 9 + whisker * 6, paint.ink, 2)
                line(side * 18, 10 + whisker * 2, side * 27, 9.8 + whisker * 3.3, paint.ground, 2)
            }
        }
        for mark in [-1, 0, 1] as [CGFloat] { line(mark * 7, -22, mark * 6, mark == 0 ? -12 : -15, paint.ground, 3.5) }
        paint.ground.setFill()
        path(-4.5, 7) { $0.addQuadCurve(to: self.p(4.5, 7), controlPoint: self.p(0, 5)); $0.addLine(to: self.p(0, 12)); $0.close() }.fill()
        stroke(path(-7, 15) { $0.addQuadCurve(to: self.p(0, 13), controlPoint: self.p(-3, 18)); $0.addQuadCurve(to: self.p(7, 15), controlPoint: self.p(3, 18)) }, paint.ground, 2.5)
    }

    private func eye(_ x: CGFloat, _ open: CGFloat, _ on: CGContext) {
        guard open >= 0.15 else {
            stroke(path(x - 7, 0) { $0.addQuadCurve(to: self.p(x + 7, 0), controlPoint: self.p(x, self.isPurring ? -6 : 6)) }, paint.ground, 3.5)
            return
        }
        func round(_ centre: CGPoint, _ wide: CGFloat, _ high: CGFloat, _ color: UIColor) {
            color.setFill()
            UIBezierPath(ovalIn: CGRect(x: centre.x - wide, y: centre.y - high, width: wide * 2, height: high * 2)).fill()
        }
        on.saveGState()
        on.scaleBy(x: 1, y: open)
        round(p(x, 0), 9.5, 9.5, paint.ground)
        round(p(x, 0), 7.5, 7.5, paint.fill)
        let angle = target.map { atan2($0.y + 80, $0.x * (face < 0 ? -1 : 1) - 78) } ?? 0, away: CGFloat = target == nil ? 0 : 2.6
        round(p(x + cos(angle) * away, sin(angle) * away), 2.6 + 1.7 * up, 5.2, paint.ground)
        on.restoreGState()
    }

    /// Small z rise from its head.
    private func snore() {
        for letter in 0...1 {
            let age = (time * 0.32 + CGFloat(letter) * 0.5).truncatingRemainder(dividingBy: 1), side: CGFloat = face < 0 ? -1 : 1
            let look: [NSAttributedString.Key: Any] = [.font: Fonts.heavy(17 + age * 12), .foregroundColor: paint.ink.withAlphaComponent(sin(age * .pi) * 0.75)]
            NSString("z").draw(at: p(side * (112 + sin(age * 5) * 5 + age * 10) - 6, -88 - age * 40), withAttributes: look)
        }
    }
}
