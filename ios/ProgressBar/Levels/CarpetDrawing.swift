import UIKit

/// The street of BehindTheWall: its ground is the bar. Drawn the same on Android, in CarpetDrawing.kt.
extension Crayon {
    /// A lamp on its post, which a passer-by lights.
    func streetLamp(_ x: CGFloat, _ floor: CGFloat, _ lit: CGFloat, _ isPassed: Bool) {
        line(x, floor, x, floor - 62, shade(0.3), 4)
        line(x - 5, floor - 2, x + 5, floor - 2, shade(0.3), 5)
        if isPassed { disc(x, floor - 74, 17 + lit * 12, fill.faded(0.12 + lit * 0.2)) }
        fill(through(x - 7, floor - 64, x - 10, floor - 80, x + 10, floor - 80, x + 7, floor - 64), pick(isPassed, fill, shade(0.2)))
        line(x - 11, floor - 82, x + 11, floor - 82, shade(0.4), 4)
    }

    /// Somebody in a hat, pushing a roll of carpet whose end is there. Their step goes round as they walk; dizzy, they see
    /// stars; proud, they raise their arms.
    func carpetMan(_ end: CGFloat, _ floor: CGFloat, _ left: CGFloat, _ step: CGFloat, _ dizzy: CGFloat, _ proud: CGFloat) {
        let size = 6 + 12 * left
        let x = end - 26 + proud * 14
        let swing = sin(step) * 8 * (1 - proud)
        let lean = 9 * (1 - proud) - dizzy * 16
        // What is left to unroll
        if proud < 0.5 {
            disc(end - 2, floor - size, size, fill)
            ring(end - 2, floor - size, size * 0.55, onFill.faded(0.45), 2.5)
            disc(end - 2, floor - size, 2, onFill.faded(0.6))
        }
        line(x - 2, floor - 24, x - 2 - swing, floor - 3, ink, 6)
        line(x + 2, floor - 24, x + 2 + swing, floor - 3, ink, 6)
        at(x, floor - 22, turn: lean) {
            box(-9, -28, 9, 2, 8, shade(0.62))
            line(-3, -2, 3, -2, ground, 2)
            // Its arms, on the roll or in the air
            for side in [-1, 1] as [CGFloat] { line(side * 5, -21, either(proud > 0.5, side * 19, 20), either(proud > 0.5, -42 + sin(time * 14 + side) * 3, -4 + side * 2), shade(0.75), 5) }
            disc(0, -38, 10, ink)
            for eye in [1.5, 7] as [CGFloat] {
                if dizzy > 0.3 { line(eye - 2, -40, eye + 2, -37, ground, 2) }
                if dizzy <= 0.3 { disc(eye - proud * 3, -39, 1.8, ground) }
            }
            line(-12, -45, 12, -45, fill, 4)
            box(-7, -58, 7, -44, 3, fill)
            line(-7, -48, 7, -48, onFill.faded(0.5), 2.5)
        }
        if dizzy > 0.05 {
            each(3) { star in
                let round = time * 5 + star * 2.1
                disc(x + sin(round) * 20, floor - 74 + sin(round + 1.57) * 5, 3, fill.faded(dizzy))
            }
        }
    }

    /// The façade that hides the second half of the street, seen through when it is clear, and its bricks once it falls.
    func facade(_ right: CGFloat, _ floor: CGFloat, _ clear: CGFloat, _ open: CGFloat, _ fallen: CGFloat, _ trembling: CGFloat, _ lamps: Int, _ lampsFrom: CGFloat, _ lampsApart: CGFloat) {
        let seen = 1 - 0.84 * clear
        let top = floor - 126
        let shake = sin(time * 71) * trembling
        let door = right - 30
        let window = right * 0.38
        if fallen <= 0 {
            box(shake, top, right + shake, floor + 20, 0, ground.faded(seen))
        }
        let long = right / 7
        each(6) { row in
            let y = top + row * 21
            let late = either(mod(row, 2) == 1, 0.5, 0)
            each(8) { column in
                let from = max(0, (column - late) * long)
                let end = min(right, (column + 1 - late) * long)
                let middle = (from + end) / 2
                let isHole = end - from < 4 || row > 1 && abs(middle - door) < 14
                let gone = max(0, fallen - 0.03 * row - mod(column * 7 + row * 5, 6) * 0.02)
                let aside = (mod(column * 5 + row * 3, 7) - 3) * 30 * gone
                if !isHole {
                    at(middle + aside + shake, y + 10.5 + 1_500 * gone * gone, turn: aside * 1.3) { box(from - middle + 1.5, -9, end - middle - 1.5, 9, 4, shade(0.42).faded(seen)) }
                }
            }
        }
        let drop = 1_300 * max(0, fallen - 0.05) * max(0, fallen - 0.05)
        if fallen <= 0 {
            box(door - 30 + shake, floor - 96, door + 30 + shake, floor + 1, 3, ground.faded(seen))
            box(door - 24 + shake, floor - 90, door + 24 + shake, floor, 0, shade(0.05).faded(seen))
            box(window - 28 + shake, floor - 88, window + 28 + shake, floor - 38, 5, ground.faded(seen))
        }
        // The cornice, the plinth over the bar, and the shutters
        box(-6 + shake, top - 12 + drop, right + 6 + shake, top - 1 + drop, 4, shade(0.55).faded(seen))
        if fallen <= 0 { box(shake, floor + 1, right + shake, floor + 20, 3, shade(0.3).faded(seen)) }
        at(window + shake, floor - 63 + drop, turn: drop * 0.05) {
            box(-25, -22, 25, 22, 4, shade(0.24).faded(seen))
            each(5) { slat in line(-19, slat * 8 - 16, 19, slat * 8 - 16, shade(0.45).faded(seen), 2.5) }
            line(0, -20, 0, 20, ground.faded(seen), 3)
        }
        // As many steps behind as in front: the lamps tell where, not when
        each(pick(fallen <= 0, lamps, 0)) { lamp in
            let x = lampsFrom + lamp * lampsApart + shake
            line(x, top + 10, x, top + 16, shade(0.6).faded(seen), 3)
            disc(x, top + 20, 5, shade(0.2).faded(seen))
        }
        // The door: shut, or pushed open on whoever is there
        frame(door - 25 + shake, floor - 91, door + 25 + shake, floor + 1, 3, shade(0.6), 5)
        if open < 1 {
            let leaf = 46 * (1 - open)
            box(door + 23 - leaf + shake, floor - 88, door + 23 + shake, floor - 1, 2, fill.faded(max(seen, 0.5)))
            if open < 0.3 {
                frame(door - 13 + shake, floor - 78, door + 13 + shake, floor - 52, 2, onFill.faded(0.35), 2.5)
                disc(door - 15 + shake, floor - 38, 3, onFill)
            }
        }
    }
}
