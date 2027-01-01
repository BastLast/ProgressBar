import UIKit

/// The sign of TwoZeros, whose tube is the bar. Drawn the same on Android, in NeonDrawing.kt.
extension Crayon {
    /// A wall at night, and the pavement below.
    func nightWall(_ edge: CGFloat, _ low: CGFloat) {
        each(26) { brick in
            let x = mod(brick * 379, 2 * edge) - edge
            let y = -150 + mod(brick * 7, 17) * 20
            if abs(x) > 120 || y > 30 { box(x, y, x + 34, y + 13, 3, shade(0.085)) }
        }
        box(-edge, low - 24, edge, low + 4, 0, shade(0.17))
        line(-edge, low - 24, edge, low - 24, shade(0.3), 3)
        each(8) { slab in line(-edge + slab * 120, low - 22, -edge + slab * 120 - 16, low, ground.faded(0.5), 2) }
    }

    /// What the writing hangs from: the tube of the bar, held at its ends, and the board, which may go along on two wheels.
    func signBoard(_ reach: CGFloat, _ middle: CGFloat, _ wide: CGFloat, _ lit: CGFloat, _ isMoving: Bool) {
        for side in [-1, 1] as [CGFloat] {
            box(side * (reach + 2) - 9, -13, side * (reach + 2) + 9, 13, 4, shade(0.4))
            let x = middle + side * (wide / 2 - 26)
            line(x, 6, x, 42, shade(0.45), 4)
            if isMoving {
                disc(x, 12, 8, shade(0.6))
                disc(x, 12, 3, ground)
            }
        }
        if lit > 0 { box(-reach - 8, -16, reach + 8, 16, 16, fill.faded(0.16 * lit)) }
        box(middle - wide / 2, 40, middle + wide / 2, 136, 10, shade(0.13))
        frame(middle - wide / 2, 40, middle + wide / 2, 136, 10, shade(0.38), 3.5)
    }

    /// A letter made of a tube: out, one only sees its glass; lit, it shines around.
    func neon(_ text: String, _ x: CGFloat, _ y: CGFloat, _ lit: CGFloat, _ colour: UIColor) {
        if lit > 0.02 {
            write(text, x, y, 78, colour.faded(0.13 * lit), 22)
            write(text, x, y, 78, colour.faded(0.2 * lit), 11)
            write(text, x, y, 78, colour.faded(lit))
        }
        write(text, x, y, 78, shade(0.65).faded(1 - lit), 3.5)
    }

    /// The cable that a fallen letter trails, with its plug.
    func looseCable(_ x: CGFloat, _ y: CGFloat, _ low: CGFloat, _ side: CGFloat) {
        trace(from(x + side * 14, y + 22) { $0.curve(x + side * 30, low - 4, x + side * 44, low - 34, x + side * 62, low - 15) }, shade(0.45), 3)
        box(x + side * 66 - 6, low - 21, x + side * 66 + 6, low - 10, 3, shade(0.6))
        line(x + side * 74, low - 18, x + side * 78, low - 18, shade(0.75), 2)
        line(x + side * 74, low - 13, x + side * 78, low - 13, shade(0.75), 2)
    }

    /// Where the current does not get through.
    func fizz(_ x: CGFloat, _ y: CGFloat, _ left: CGFloat) {
        each(6) { spark in
            let way = spark * CGFloat.pi / 3 + 0.4
            let far = 20 + (1 - left) * 40
            line(x + far * cos(way), y + far * sin(way), x + (far + 9 * left) * cos(way), y + (far + 9 * left) * sin(way), fill.faded(left * 2), 3)
        }
    }

    /// A moth, which cannot help it.
    func moth(_ x: CGFloat, _ y: CGFloat, _ lean: CGFloat) {
        let beat = 0.35 + 0.65 * abs(sin(time * 17))
        at(x, y, turn: lean) {
            for side in [-1, 1] as [CGFloat] {
                at(0, 0, wide: side * beat) {
                    fill(through(1, -4, 15, -12, 17, 0, 9, 3, 12, 10, 2, 5), shade(0.72))
                    disc(11, -5, 2, shade(0.35))
                }
                line(side * 1, -8, side * 5, -14, shade(0.85), 1.5)
            }
            oval(-3, -8, 3, 8, ink)
            for side in [-1, 1] as [CGFloat] { disc(side * 1.6, -6, 1.1, ground) }
        }
    }

    /// How a tube comes on: not at once.
    func flickering(_ lit: CGFloat) -> CGFloat { either(lit <= 0.02 || lit >= 0.98, lit, max(0, lit - 0.7 * max(0, sin(time * 47) * sin(time * 31)))) }
}
