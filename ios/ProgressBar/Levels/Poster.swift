import UIKit

/// The same level as any other, down to its button, but printed, with a gentleman who would like one to press it.
final class Poster {
    let view = UIView()
    private unowned let level: Level
    private var man: Picture!
    private var life = 0.0, isWorried = false
    /// From 1 to 0 once the button was pressed.
    var gladness = 0.0

    init(_ level: Level, _ frame: CGRect, isLast: Bool) {
        self.level = level
        let paint = level.paint, W = level.W
        func shade(_ amount: CGFloat) -> UIColor { paint.ink.over(paint.ground, amount) }
        view.frame = frame
        view.backgroundColor = shade(isLast ? 0.13 : 0.2)
        view.clipsToBounds = true
        view.isUserInteractionEnabled = false
        // Told from the middle of the bar, as everywhere
        let print = view.group(W / 2 - frame.minX, level.barY - frame.minY), x: CGFloat = -190, y: CGFloat = 96
        for ray in stride(from: 0, to: 36, by: 2) {
            let from = CGFloat(ray) * .pi / 18, to = from + .pi / 18
            print.facet(paint.ink.withAlphaComponent(0.05), (x, y), (x + 900 * cos(from), y + 900 * sin(from)), (x + 900 * cos(to), y + 900 * sin(to)))
        }
        view.box(9, 9, frame.width - 9, frame.height - 9, round: 8, stroke: paint.fill, width: 3)
        let copy = Text(level.number.text ?? "", Fonts.heavy(100), paint.ink, kern: -4).fit(), button = Key("+", paint)
        for (one, place) in [(copy, level.number.center.y), (button, level.below)] as [(UIView, CGFloat)] {
            view.addSubview(one)
            one.at(W / 2 - frame.minX, place - frame.minY)
            one.isAccessibilityElement = false
        }
        print.box(-level.barWidth / 2, -8, level.barWidth / 2, 8, round: 8, shade(0.3))
        man = Picture(level, CGRect(x: -84, y: -160, width: 230, height: 176)) { [unowned self] in self.draw($0) }
        print.addSubview(man)
        man.center = CGPoint(x: x + 31, y: frame.maxY - level.barY - 86)
    }

    /// One pin in each corner, but for the one it has lost.
    func pin(but lost: CGPoint) {
        let paint = level.paint
        for corner in [CGPoint(x: 1, y: 1), CGPoint(x: -1, y: 1), CGPoint(x: 1, y: -1), CGPoint(x: -1, y: -1)] where corner != lost {
            let pin = view.group(corner.x > 0 ? view.bounds.width - 15 : 15, corner.y > 0 ? view.bounds.height - 15 : 15)
            pin.disc(2, 3, 8, paint.ground.withAlphaComponent(0.5))
            pin.disc(0, 0, 7.5, paint.fill, stroke: paint.ground, width: 2)
            pin.disc(-2, -2, 2, paint.ink)
        }
    }

    func live(_ dt: Double, isWorried: Bool) {
        life += dt
        gladness = max(0, gladness - dt * 0.8)
        self.isWorried = isWorried
        man.redraw()
    }

    private static let shoulders = UIBezierPath.told("M -62 6 C -60 -34 -40 -46 -18 -48 L 18 -48 C 40 -46 60 -34 62 6 Z")
    private static let shirt = UIBezierPath.told("M -16 -52 L 16 -52 L 0 -14 Z")
    private static let tie = UIBezierPath.told("M 0 -44 L 15 -54 L 15 -33 Z M 0 -44 L -15 -54 L -15 -33 Z")
    private static let face = UIBezierPath.told("M -25 -106 C -28 -70 -18 -52 0 -52 C 18 -52 28 -70 25 -106 Z")
    private static let quiff = UIBezierPath.told("M -28 -92 C -36 -124 -8 -134 12 -130 C 34 -128 36 -110 27 -94 C 24 -108 8 -112 -8 -110 C -20 -110 -26 -102 -28 -92 Z")
    private static let grin = UIBezierPath.told("M -15 -75 Q 0 -70 15 -75 Q 12 -58 0 -58 Q -12 -58 -15 -75 Z")
    private static let glove = UIBezierPath.told("M 0 -9 L 22 -8 Q 28 -5 22 -1 L 12 0 Q 16 4 12 7 L 0 10 Z")

    /// Printed in two colours: he points at the button, and has all his teeth.
    private func draw(_ art: Picture) {
        let ink = art.paint.ink, dark = art.paint.ground, cloth = art.shade(0.42), isGlad = gladness > 0 && !isWorried
        art.fill(Poster.shoulders, cloth)
        art.fill(Poster.shirt, ink)
        art.fill(Poster.tie, art.paint.fill)
        art.stroke(Poster.face, dark, 4)
        art.fill(Poster.face, ink)
        art.fill(Poster.quiff, dark)
        for side in [-1, 1] as [CGFloat] {
            if isGlad { art.stroke(.from(side * 10 - 6, -90) { $0.bend(side * 10, -98, side * 10 + 6, -90) }, dark, 3.5) }
            else { art.circle(side * 10 + (isWorried ? 2 : 1), -91, isWorried ? 4 : 3.2, dark) }
            art.stroke(side * 10 - 5, isWorried ? -101 - side * 2 : -99, side * 10 + 5, isWorried ? -101 + side * 2 : -99, dark, 3)
        }
        if isWorried {
            art.stroke(.from(-9, -64) { $0.bend(-4, -70, 0, -65); $0.bend(4, -60, 9, -66) }, dark, 3.5)
        } else {
            art.fill(Poster.grin, dark)
            art.fill(.from(-12, -73) { $0.bend(0, -69, 12, -73); $0.to(11, -67); $0.bend(0, -64, -11, -67); $0.close() }, ink)
        }
        // The sleeve, then the finger
        let up = isGlad ? CGFloat(abs(sin(life * 12))) * 6 : 0
        art.stroke(44, -24, 82, -42 - up, dark, 27)
        art.stroke(44, -24, 82, -42 - up, cloth, 22)
        art.at(90, -46 - up, turn: -16, scale: CGSize(width: 1.35, height: 1.35)) {
            art.stroke(Poster.glove, dark, 4)
            art.fill(Poster.glove, ink)
        }
    }
}
