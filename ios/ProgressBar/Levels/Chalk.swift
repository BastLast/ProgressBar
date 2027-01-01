import UIKit

/// A colour of a drawing.
typealias Ink = UIColor

func floats(_ count: Int, _ value: CGFloat) -> [CGFloat] { Array(repeating: value, count: count) }

/// What the characters of a few levels are drawn with: the same words, and the same numbers, as in Chalk.kt, for one
/// drawing to be read beside the other. Its origin is the middle of the bar.
class Chalk {
    /// Something small that flies for a while.
    struct Bit {
        var x: CGFloat, y: CGFloat, speedX: CGFloat, speedY: CGFloat
        let lasts: CGFloat, size: CGFloat
        var age: CGFloat = 0
        /// How much of its life is gone.
        var gone: CGFloat { age / lasts }
    }

    let paint: Paint
    let both: [CGFloat] = [-1, 1], pi = CGFloat.pi
    /// From the middle of the bar to one of its ends, and to the edges of the screen.
    let reach: CGFloat, top: CGFloat, low: CGFloat, right: CGFloat
    /// Seconds it has lived; what moves for nothing is still when it has to.
    private(set) var time: CGFloat = 0
    let calm = UIAccessibility.isReduceMotionEnabled
    var bits: [Bit] = []
    /// How fast what flies falls faster.
    var weight: CGFloat = 0
    private(set) var view: Picture!

    /// Over the bar and the number unless told otherwise, in this area only.
    init(_ level: Level, _ area: CGRect? = nil, behind: Bool = false) {
        paint = level.paint
        reach = level.barWidth / 2
        top = -level.barY
        low = level.H - level.barY
        right = level.W / 2
        view = Picture(level, area ?? CGRect(x: -right, y: top, width: right * 2, height: low - top), behind: behind) { [weak self] _ in self?.picture() }
    }

    func picture() {}
    func live(_ seconds: CGFloat) {}

    func step(_ dt: Double) {
        let seconds = CGFloat(dt)
        time += seconds
        for index in bits.indices {
            bits[index].age += seconds
            bits[index].speedY += weight * seconds
            bits[index].x += bits[index].speedX * seconds
            bits[index].y += bits[index].speedY * seconds
        }
        bits.removeAll { $0.age > $0.lasts }
        live(seconds)
        view.redraw()
    }

    func bit(_ x: CGFloat, _ y: CGFloat, _ speedX: CGFloat, _ speedY: CGFloat, _ lasts: CGFloat, _ size: CGFloat) {
        bits.append(Bit(x: x, y: y, speedX: speedX, speedY: speedY, lasts: lasts, size: size))
    }

    var ground: Ink { paint.ground }
    var ink: Ink { paint.ink }
    var fill: Ink { paint.fill }
    var onFill: Ink { paint.onFill }
    var track: Ink { paint.track }

    func f(_ number: Int) -> CGFloat { CGFloat(number) }
    func whole(_ number: CGFloat) -> Int { Int(number) }
    func pick(_ isSo: Bool, _ yes: CGFloat, _ no: CGFloat) -> CGFloat { isSo ? yes : no }
    func tint(_ isSo: Bool, _ yes: Ink, _ no: Ink) -> Ink { isSo ? yes : no }
    func within(_ number: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat { max(low, min(high, number)) }
    func mod(_ number: CGFloat, _ by: CGFloat) -> CGFloat { number.truncatingRemainder(dividingBy: by) }
    /// A wave between -1 and 1, so many times a second; 0 when nothing should move for nothing.
    func wave(_ times: CGFloat, _ late: CGFloat = 0) -> CGFloat { calm ? 0 : sin(time * times * 2 * pi + late) }
    func ease(_ way: CGFloat) -> CGFloat { let way = within(way, 0, 1); return way * way * (3 - 2 * way) }
    func near(_ value: CGFloat, _ goal: CGFloat, _ speed: CGFloat, _ seconds: CGFloat) -> CGFloat { value + (goal - value) * min(1, speed * seconds) }

    func shade(_ amount: CGFloat) -> Ink { paint.ink.over(paint.ground, amount) }
    func faded(_ colour: Ink, _ amount: CGFloat) -> Ink { colour.withAlphaComponent(within(amount, 0, 1)) }

    func start(_ x: CGFloat, _ y: CGFloat, _ build: (UIBezierPath) -> Void) -> UIBezierPath { .from(x, y, build) }
    func round(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat) -> UIBezierPath { .box(left, top, right, bottom, round) }
    func disc(_ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ high: CGFloat) -> UIBezierPath { UIBezierPath(ovalIn: CGRect(x: x - wide, y: y - high, width: wide * 2, height: high * 2)) }

    func paint(_ path: UIBezierPath, _ colour: Ink) { view.fill(path, colour) }
    func trace(_ path: UIBezierPath, _ colour: Ink, _ width: CGFloat) { view.stroke(path, colour, width) }
    func line(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat, _ colour: Ink, _ width: CGFloat) { view.stroke(x, y, toX, toY, colour, width) }
    func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ colour: Ink) { view.circle(x, y, max(0, radius), colour) }
    func ring(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ colour: Ink, _ width: CGFloat) { view.circle(x, y, max(0, radius), colour, line: width) }
    func oval(_ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ high: CGFloat, _ colour: Ink) { view.oval(x - wide, y - high, x + wide, y + high, colour) }
    func box(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ round: CGFloat, _ colour: Ink) { view.box(left, top, right, bottom, min(round, (right - left) / 2, (bottom - top) / 2), colour) }

    /// A part of a circle, in degrees from its right and clockwise.
    func arc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ from: CGFloat, _ over: CGFloat, _ colour: Ink, _ width: CGFloat) {
        view.stroke(UIBezierPath(arcCenter: CGPoint(x: x, y: y), radius: max(0, radius), startAngle: from * pi / 180, endAngle: (from + over) * pi / 180, clockwise: true), colour, width)
    }

    /// A flat part, cut out from what is behind it.
    func part(_ path: UIBezierPath, _ colour: Ink, _ gap: CGFloat = 4) {
        if gap > 0 { trace(path, ground, 2 * gap) }
        paint(path, colour)
    }

    /// A limb, or a rope: cut out from what is behind it too.
    func limb(_ path: UIBezierPath, _ colour: Ink, _ width: CGFloat, _ gap: CGFloat = 4) {
        if gap > 0 { trace(path, ground, width + 2 * gap) }
        trace(path, colour, width)
    }

    /// Drawn from there, turned by some degrees, and wider or higher.
    func at(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat = 0, _ wide: CGFloat = 1, _ high: CGFloat = 1, _ build: () -> Void) {
        view.at(x, y, turn: turn, scale: CGSize(width: wide, height: high), build)
    }

    func clip(_ path: UIBezierPath, _ build: () -> Void) { view.clip(path, build) }

    /// Everywhere but there.
    func around(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat, _ holes: [UIBezierPath], _ build: () -> Void) {
        let whole = UIBezierPath(rect: CGRect(x: left, y: top, width: right - left, height: bottom - top))
        holes.forEach(whole.append)
        whole.usesEvenOddFillRule = true
        view.clip(whole, build)
    }
}
