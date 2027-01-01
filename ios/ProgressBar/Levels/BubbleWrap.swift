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

/// Nineteen bubbles for a bar of twenty. The last one is the loop of a digit of the number, and what was wrapped points
/// its nose at it once it is free: see `SausageDog`.
///
/// Its hard version: the bubbles swell up again, one after the other. They have to be all flat at once.
final class BubbleWrap: Level {
    /// Where one may press, for who hears the screen.
    private final class Spot: UIView {
        var onPress: (() -> Void)?
        override func accessibilityActivate() -> Bool { onPress?(); return true }
    }

    /// How long a bubble stays flat in the hard version, then takes to swell.
    private static let flatSeconds: CGFloat = 1.8, swelling: CGFloat = 1
    override var fuse: Double { 25 }

    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.click, degree: degree) }

    private lazy var dog = SausageDog(self, CGRect(x: -W / 2, y: -40, width: W, height: H - barY + 40))
    private var spots: [Spot] = []
    /// Seconds since each was burst; nothing while it is whole.
    private var flat = [CGFloat?](repeating: nil, count: 19)
    private var last: Bubble!
    private var left: Int { flat.filter { $0 == nil }.count }
    /// Every one burst once: what they held is free.
    private var isFree = false
    private var since = 0.0
    private var before = CGPoint.zero

    override func build() {
        dog.step(0)
        for index in 0..<19 {
            let spot = Spot().sized(56, 56).named("bubble\(index)")
            spot.isUserInteractionEnabled = false
            spot.isAccessibilityElement = true
            spot.accessibilityTraits = .button
            spot.accessibilityLabel = "○"
            spot.onPress = { [unowned self] in self.press(index) }
            spots.append(add(spot, W / 2 + dog.placeX(index), barY + dog.placeY(index)))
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
        dog.finger = p.x - W / 2
        if p.distance(to: last.center) < 46 && isFree { finish() } else if let index = bubble(at: p) { press(index) } else if number.frame.contains(p) { number.beat(1.06) }
    }

    override func down(_ p: CGPoint) { before = p }

    /// However far the finger went since it was last heard of.
    override func move(_ p: CGPoint) {
        let steps = Int(p.distance(to: before) / 20) + 1
        for step in 1...steps {
            let way = CGFloat(step) / CGFloat(steps)
            if let index = bubble(at: CGPoint(x: before.x + (p.x - before.x) * way, y: before.y + (p.y - before.y) * way)), flat[index] == nil { press(index) }
        }
        before = p
    }

    private func bubble(at p: CGPoint) -> Int? {
        guard !isFree else { return nil }
        return spots.indices.min { spots[$0].center.distance(to: p) < spots[$1].center.distance(to: p) }.flatMap { spots[$0].center.distance(to: p) < 39 ? $0 : nil }
    }

    private func press(_ index: Int) {
        guard !isEnded, !isFree else { return }
        dog.finger = dog.placeX(index)
        guard flat[index] == nil else { dog.jolts[index] = 1; return }
        flat[index] = 0
        dog.burst(index)
        spots[index].accessibilityLabel = "–"
        tap(.light)
        since = time
        if left == 0 {
            isFree = true
            dog.isFree = true
            last.isAccessibilityElement = true
            spots.forEach { $0.isAccessibilityElement = false }
        }
        filled = Double(19 - left) * 5
    }

    /// It is seen to swell before it is whole again.
    private func swell(_ dt: Double) {
        for index in flat.indices {
            guard let gone = flat[index].map({ $0 + CGFloat(dt) }) else { continue }
            let air = ((gone - BubbleWrap.flatSeconds) / BubbleWrap.swelling).clamped(0, 1)
            flat[index] = air == 1 ? nil : gone
            dog.air[index] = air == 1 ? 1 : air * 0.94
            guard air == 1 else { continue }
            spots[index].accessibilityLabel = "○"
            filled = Double(19 - left) * 5
        }
    }

    private func finish() {
        guard isFree, !last.isFlat else { return }
        last.alpha = 1
        last.transform = .identity
        last.pop()
        dog.isHappy = true
        filled = 100
    }

    override func advance(_ dt: Double) { super.advance(dt); if isWon { dog.step(dt) } }

    /// The last one grows in the number, more and more plainly.
    override func tick(_ dt: Double) {
        if isHard && !isFree { swell(dt) }
        dog.step(dt)
        guard isFree else { return }
        let wait = time - since
        last.alpha = CGFloat((0.3 + wait / 5).clamped(0, 1))
        let size = 1 + CGFloat(max(0, sin(wait * 4.5))) * (wait > 5 ? 0.35 : 0.15)
        last.transform = .init(scaleX: size, y: size)
    }
}
