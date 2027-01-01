import UIKit

/// The phone of GreasyPattern, and what its owner was eating. Drawn the same on Android, in FriesDrawing.kt.
extension Crayon {
    /// The phone around the nine dots, whose middle is told; its glass shines once it is unlocked.
    func lockedPhone(_ x: CGFloat, _ y: CGFloat, _ half: CGFloat, _ high: CGFloat, _ open: CGFloat) {
        box(x - half - 9, y - high - 9, x + half + 9, y + high + 9, 30, shade(0.34))
        box(x - half, y - high, x + half, y + high, 22, ground)
        if open > 0 { box(x - half, y - high, x + half, y + high, 22, fill.faded(0.25 * open)) }
        box(x - 24, y - high + 7, x + 24, y - high + 13, 3, shade(0.34))
        for key in [-0.5, -0.2] as [CGFloat] { box(x + half + 9, y + high * key, x + half + 13, y + high * key + 26, 2, shade(0.34)) }
    }

    /// The fries in their box, which jump when the pattern is wrong, and are lifted one after the other when it is right.
    func fries(_ x: CGFloat, _ y: CGFloat, _ jump: CGFloat, _ glad: CGFloat) {
        each(8) { one in
            let lean = (one - 3.5) * 5
            let lift = abs(sin(time * 20 + one)) * jump * 10 + glad * abs(sin(time * 9 + one)) * 22
            let long = 72 + 15 * sin(one * 2.7)
            at(x + (one - 3.5) * 10, y - 34 - lift, turn: lean + 2 * sin(time * 1.5 + one)) {
                line(0, 20, 0, -long + 20, ground, 13)
                line(0, 20, 0, -long + 20, pick(mod(one, 2) == 0, fill, fill.faded(0.72)), 9)
            }
        }
        fill(from(x - 48, y - 62) {
            $0.bend(x, y - 38, x + 48, y - 62)
            $0.to(x + 36, y)
            $0.to(x - 36, y)
            $0.close()
        }, shade(0.8))
        fill(through(x - 30, y - 30, x - 16, y - 27, x - 13, y, x - 26, y), shade(0.5))
        fill(through(x + 30, y - 30, x + 16, y - 27, x + 13, y, x + 26, y), shade(0.5))
    }

    /// What fell on the table, and the two fries out of the box.
    func crumbs(_ x: CGFloat, _ y: CGFloat) {
        at(x - 74, y - 5, turn: -6) { line(-26, 0, 22, 0, fill, 9) }
        at(x + 62, y - 6, turn: 9) { line(-14, 0, 14, 0, fill.faded(0.72), 9) }
        each(7) { crumb in disc(x - 120 + crumb * 37, y - 1 - 2 * abs(sin(crumb * 3)), 1.8, shade(0.6)) }
    }
}
