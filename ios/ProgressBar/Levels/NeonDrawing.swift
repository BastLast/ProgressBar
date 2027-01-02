import UIKit

/// The sign of MissingZero, whose tube is the bar. Drawn the same on Android, in NeonDrawing.kt.
extension Crayon {
    /// The roofs far away under the stars, the top of a wall just over the bar, and the pavement below.
    func nightStreet(_ edge: CGFloat, _ reach: CGFloat, _ low: CGFloat) {
        // None over the number nor the moon
        each(34) { star in
            let x = (mod(star * 0.5698 + 0.33, 1) * 2 - 1) * edge
            if abs(x) > 105 && abs(x + reach * 0.52) > 52 { disc(x, -76 - mod(star * 0.7549, 1) * 145, 1.1 + mod(star, 3) * 0.5, shade(0.3 + 0.15 * mod(star, 4))) }
        }
        each(24) { house in
            let x = (house - 12) * 40, top = -52 - mod(house * 17, 13)
            box(x, top, x + 41, -30, 0, shade(0.1))
            if abs(x + 20) > 100 {
                if mod(house, 3) == 1 { box(x + 10, top + 7, x + 15, top + 13, 1, shade(0.45)) }
                if mod(house, 4) == 2 { box(x + 25, top + 6, x + 30, top + 12, 1, shade(0.3)) }
            }
        }
        // An aerial and a chimney, on the wall
        let roof = reach * 0.56
        line(roof, -34, roof, -98, shade(0.4), 3)
        each(4) { rod in line(roof - 20 + rod * 3, -94 + rod * 9, roof + 20 - rod * 3, -94 + rod * 9, shade(0.4), 2.5) }
        box(roof + 42, -64, roof + 72, -30, 0, shade(0.22))
        box(roof + 38, -70, roof + 76, -60, 2, shade(0.32))
        box(-edge, -32, edge, low, 0, shade(0.05))
        each(26) { brick in
            let x = (mod(brick * 0.5698, 1) * 2 - 1) * edge, y = -14 + mod(brick * 7, 11) * 20
            box(x, y, x + 34, y + 13, 3, shade(0.11))
        }
        box(-edge, -36, edge, -25, 0, shade(0.2))
        line(-edge, -36, edge, -36, shade(0.34), 2.5)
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

    /// Where a letter was: the plate behind it, and the two contacts that held it.
    func emptySocket(_ x: CGFloat, _ y: CGFloat) {
        box(x - 24, y - 37, x + 24, y + 37, 9, ground)
        frame(x - 24, y - 37, x + 24, y + 37, 9, shade(0.3), 2)
        for side in [-1, 1] as [CGFloat] {
            box(x - 10, y + side * 33 - 4, x + 10, y + side * 33 + 4, 2, shade(0.5))
            line(x - 5, y + side * 29, x - 5, y + side * 23, shade(0.75), 2.5)
            line(x + 5, y + side * 29, x + 5, y + side * 23, shade(0.75), 2.5)
        }
    }

    /// The current jumps out of a contact.
    func spark(_ x: CGFloat, _ y: CGFloat, _ left: CGFloat) {
        disc(x, y, 7 * left, fill.faded(0.35))
        disc(x, y, 3.5 * left, fill)
        each(7) { ray in
            let way = ray * CGFloat.pi * 2 / 7 + 0.3
            let far = 6 + (1 - left) * (14 + 5 * mod(ray, 3))
            line(x + far * cos(way), y + far * sin(way), x + (far + 7 * left) * cos(way), y + (far + 7 * left) * sin(way), fill.faded(left * 2), 2.5)
        }
    }

    /// Full and round; and, once `lit` in the sign, its last 0.
    func moon(_ turn: CGFloat, _ lit: CGFloat) {
        at(0, 0, turn: turn, wide: 1 - 0.2 * lit) {
            disc(0, 0, 50, ink.faded(0.06 * (1 - lit)))
            disc(0, 0, 39, ink.faded(0.1 * (1 - lit)))
            disc(0, 0, 29, shade(0.95).faded(1 - lit))
            let sea = shade(0.74).faded(1 - lit)
            disc(-10, -9, 8, sea)
            disc(11, 5, 6, sea)
            disc(-5, 14, 4.5, sea)
            disc(12, -13, 3.5, sea)
            disc(-18, 5, 2.5, sea)
            disc(2, -20, 2, sea)
        }
        if lit > 0 { neon("0", 0, 0, lit, ink) }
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
