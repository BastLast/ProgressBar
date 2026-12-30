import CoreText
import UIKit

/// A bubble of plastic: domed until it is popped, then a flat dashed ring.
private final class Bubble: UIView {
    private let skin: Shape, shine: Shape, paint: Paint, radius: CGFloat
    private(set) var isFlat = false
    var onPop: (() -> Void)?

    init(_ paint: Paint, radius: CGFloat) {
        self.paint = paint
        self.radius = radius
        skin = Shape(fill: paint.fill.over(paint.ground, 0.22), stroke: paint.fill, width: 3)
        shine = Shape(stroke: paint.fill, width: radius * 0.16)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        sized(radius * 2, radius * 2)
        skin.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))) }
        shine.draw { $0.addArc(withCenter: .zero, radius: radius * 0.62, startAngle: .pi * 1.05, endAngle: .pi * 1.45, clockwise: true) }
        for part in [skin, shine] {
            addSubview(part)
            part.at(radius, radius)
        }
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "○"
    }

    required init?(coder: NSCoder) { nil }

    override func accessibilityActivate() -> Bool { onPop?(); return true }

    func pop() {
        isFlat = true
        accessibilityLabel = "–"
        shine.isHidden = true
        skin.shape.fillColor = nil
        skin.shape.strokeColor = paint.line.cgColor
        skin.shape.lineDashPattern = [5, 6]
        skin.transform = .init(scaleX: 0.84, y: 0.84)
        skin.beat(1.12, 0.16)
        let burst = Shape(stroke: paint.fill, width: 3), radius = radius
        burst.draw { path in
            for turn in 0..<8 {
                let angle = CGFloat(turn) * .pi / 4
                path.move(to: CGPoint(x: cos(angle) * radius * 0.8, y: sin(angle) * radius * 0.8))
                path.addLine(to: CGPoint(x: cos(angle) * radius, y: sin(angle) * radius))
            }
        }
        addSubview(burst)
        burst.at(radius, radius)
        UIView.animate(withDuration: 0.24, delay: 0, options: .curveEaseOut, animations: {
            burst.transform = .init(scaleX: 1.45, y: 1.45)
            burst.alpha = 0
        }, completion: { _ in burst.removeFromSuperview() })
    }
}

final class BubbleWrap: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.click, degree: degree) }

    private var bubbles: [Bubble] = []
    private var last: Bubble!
    private var left = 19, since = 0.0

    override func build() {
        let apart = min(70, (W - 96 - 56) / 9), sheet = UIView().sized(apart * 10 + 8, 146)
        sheet.isUserInteractionEnabled = false
        sheet.backgroundColor = paint.track
        sheet.layer.cornerRadius = 16
        add(sheet, W / 2, below)
        for index in 0..<19 {
            let bubble = Bubble(paint, radius: 28).named("bubble\(index)")
            let column = index < 10 ? CGFloat(index) - 4.5 : CGFloat(index) - 14
            add(bubble, W / 2 + column * apart, below + (index < 10 ? -33 : 33))
            bubble.onPop = { [unowned self, unowned bubble] in self.press(bubble) }
            bubbles.append(bubble)
        }
        let loop = loopOfTheNumber()
        last = Bubble(paint, radius: loop.radius).named("loop")
        last.alpha = 0
        last.isAccessibilityElement = false
        last.onPop = { [unowned self] in self.finish() }
        add(last, loop.centre.x, loop.centre.y)
    }

    /// The largest hole in the digits, as the font draws it: that of a 0, a 6, an 8 or a 9.
    private func loopOfTheNumber() -> (centre: CGPoint, radius: CGFloat) {
        let font = number.font! as CTFont, kern: CGFloat = -4
        var x: CGFloat = 0, best: CGRect?
        for digit in String(place) {
            var letter = Array(String(digit).utf16), glyph = [CGGlyph](repeating: 0, count: letter.count), advance = CGSize.zero
            CTFontGetGlyphsForCharacters(font, &letter, &glyph, 1)
            CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, &advance, 1)
            if "0689".contains(digit), let path = CTFontCreatePathForGlyph(font, glyph[0], nil) {
                let outside = path.boundingBox.insetBy(dx: 2, dy: 2)
                for hole in outlines(path) where outside.contains(hole) && hole.width * hole.height > (best.map { $0.width * $0.height } ?? 0) {
                    best = hole.offsetBy(dx: x, dy: 0)
                }
            }
            x += advance.width + kern
        }
        guard let best else { return (number.center, 16) }
        let start = number.center.x - (x - kern) / 2
        let base = number.center.y - number.font.lineHeight / 2 + number.font.ascender
        return (CGPoint(x: start + best.midX, y: base - best.midY), max(15, max(best.width, best.height) / 2 + 3))
    }

    private func outlines(_ path: CGPath) -> [CGRect] {
        var all: [CGRect] = [], one = CGMutablePath()
        path.applyWithBlock { element in
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint: one = CGMutablePath(); one.move(to: points[0])
            case .addLineToPoint: one.addLine(to: points[0])
            case .addQuadCurveToPoint: one.addQuadCurve(to: points[1], control: points[0])
            case .addCurveToPoint: one.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .closeSubpath: all.append(one.boundingBoxOfPath)
            @unknown default: break
            }
        }
        return all
    }

    /// Any finger pops, several at once, and one that slides too.
    override func touched(_ p: CGPoint) {
        if let bubble = bubble(at: p) { press(bubble) } else if p.distance(to: last.center) < 46 && left == 0 { finish() } else if number.frame.contains(p) { number.beat(1.06) }
    }

    override func move(_ p: CGPoint) { if let bubble = bubble(at: p), !bubble.isFlat { press(bubble) } }

    private func bubble(at p: CGPoint) -> Bubble? {
        bubbles.min { $0.center.distance(to: p) < $1.center.distance(to: p) }.flatMap { $0.center.distance(to: p) < 37 ? $0 : nil }
    }

    private func press(_ bubble: Bubble) {
        guard !isWon else { return }
        if bubble.isFlat {
            bubble.beat(0.9, 0.18)
            return
        }
        bubble.pop()
        tap(.light)
        left -= 1
        since = time
        if left == 0 { last.isAccessibilityElement = true }
        filled = Double(19 - left) * 5
    }

    private func finish() {
        guard left == 0, !last.isFlat else { return }
        last.alpha = 1
        last.transform = .identity
        last.pop()
        filled = 100
    }

    /// The last one grows in the number, more and more plainly.
    override func tick(_ dt: Double) {
        guard left == 0 else { return }
        let wait = time - since
        last.alpha = CGFloat((0.3 + wait / 5).clamped(0, 1))
        let size = 1 + CGFloat(max(0, sin(wait * 4.5))) * (wait > 5 ? 0.35 : 0.15)
        last.transform = .init(scaleX: size, y: size)
    }
}
