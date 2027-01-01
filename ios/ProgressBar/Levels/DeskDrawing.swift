import UIKit

/// The computer of MouseArrow, on its desk. Drawn the same on Android, in DeskDrawing.kt.
extension Crayon {
    /// All that does not move: the screen, whose bar is that of the level, and the keyboard.
    func computer(_ reach: CGFloat, _ edge: CGFloat, _ low: CGFloat) {
        box(-46, 148, 46, 176, 0, shade(0.22))
        box(-edge, 174, edge, low + 4, 0, shade(0.13))
        line(-edge, 174, edge, 174, shade(0.28), 3)
        box(-80, 170, 80, 179, 4, shade(0.34))
        box(-reach - 20, -166, reach + 20, 154, 16, shade(0.3))
        box(-reach - 8, -154, reach + 8, 138, 7, shade(0.07))
        disc(0, 146, 3, fill)
        // The keyboard, seen from above
        let tall = min(16, (low - 197) / 3)
        box(-286, 184, -40, 192 + 3 * (tall + 1.5), 7, shade(0.3))
        each(3) { row in
            each(14) { key in
                let x = -278 + key * 16.6 + row * 2
                let isSpace = row == 2 && key > 3 && key < 9
                if x < -60 && !isSpace { box(x, 189 + row * (tall + 1.5), x + 13.5, 188 + row * (tall + 1.5) + tall, 2, shade(0.5)) }
            }
        }
        box(-207, 189 + 2 * (tall + 1.5), -126, 188 + 2 * (tall + 1.5) + tall, 2, shade(0.5))
    }

    /// The mouse of the desk, which goes as the arrow does; [turned], its tail is on the wrong side and so is all the rest.
    func deskMouse(_ x: CGFloat, _ y: CGFloat, _ low: CGFloat, _ pressed: CGFloat, _ isTurned: Bool) {
        box(60, 181, 320, min(low - 3, 262), 9, shade(0.2))
        if isTurned {
            trace(from(x, y + 16) { $0.curve(x, y + 40, x + 50, y + 20, x + 90, low + 20) }, shade(0.55), 3)
        } else {
            trace(from(x, y - 16) { $0.curve(x, y - 34, x - 60, y - 10, 60, 176) }, shade(0.55), 3)
        }
        at(x, y, turn: either(isTurned, 180, 0), wide: 1 - 0.06 * pressed, high: 1 - 0.06 * pressed) {
            box(-14, -19, 14, 19, 13, ground)
            box(-12, -17, 12, 17, 12, shade(0.85))
            line(-11, -3, 11, -3, ground.faded(0.5), 1.5)
            line(0, -16, 0, -3, ground.faded(0.5), 1.5)
            line(0, -12, 0, -8, fill, 3.5)
        }
    }

    /// A window of the computer around its button. Some have eyes, and do not mean to be caught.
    func dialog(_ x: CGFloat, _ y: CGFloat, _ grown: CGFloat, _ pressed: CGFloat, _ isOver: Bool, _ eyes: CGFloat) {
        at(x, y - 10, wide: grown, high: grown) {
            box(-78, -52, 82, 54, 8, ground.faded(0.6))
            box(-80, -54, 80, 50, 8, shade(0.55))
            box(-77, -32, 77, 47, 5, shade(0.16))
            each(3) { dot in disc(-68 + dot * 11, -43, 3.5, shade(0.2)) }
            line(64, -47, 71, -40, shade(0.2), 2.5)
            line(71, -47, 64, -40, shade(0.2), 2.5)
            if eyes > 0 {
                for side in [-1, 1] as [CGFloat] {
                    disc(side * 9, -58, 8, ink)
                    disc(side * 9 + 3 * eyes, -56, 3.4, ground)
                }
            }
            let size = 1 - 0.1 * pressed
            at(0, 9, wide: size, high: size) {
                if isOver { frame(-58, -32, 58, 32, 20, ink, 3.5) }
                box(-52, -26, 52, 26, 15, fill)
                line(-8, 0, 8, 0, onFill, 4)
                line(0, -8, 0, 8, onFill, 4)
            }
        }
    }

    /// Won, the last window bounces away, and leaves itself all along, as at the end of a game of patience.
    func cascade(_ x: CGFloat, _ y: CGFloat, _ since: CGFloat) {
        each(14) { step in
            let gone = step * 0.045
            if gone < since {
                let fallen = abs(sin(1.2 + gone * 7)) * max(0.35, 1 - gone)
                dialog(x - gone * 620, y + 26 - 120 * fallen + 40 * gone, 1, 0, false, 0)
            }
        }
    }

    /// The arrow everyone knows; its tip is where it is. Its click spreads.
    func arrow(_ x: CGFloat, _ y: CGFloat, _ pressed: CGFloat) {
        at(x, y, wide: 1 - 0.25 * pressed, high: 1 - 0.25 * pressed) {
            let shape = through(0, 0, 0, 36, 9, 28, 15, 41, 22, 38, 16, 25, 27, 25)
            trace(shape, ground, 7)
            fill(shape, ink)
        }
    }

    func ripple(_ x: CGFloat, _ y: CGFloat, _ left: CGFloat) {
        ring(x, y, 6 + (1 - left) * 44, ground.faded(left), 7)
        ring(x, y, 6 + (1 - left) * 44, ink.faded(left), 3)
    }
}
