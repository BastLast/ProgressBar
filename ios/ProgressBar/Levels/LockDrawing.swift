import UIKit

/// The padlock of PasswordStrength, which works out. Drawn the same on Android, in LockDrawing.kt.
extension Crayon {
    /// A padlock with arms, from its feet: asleep for nothing, it flexes them more and more the stronger the word is. It shakes
    /// its head when it is not impressed, and lifts its shackle as a hat once it is.
    func strongLock(_ x: CGFloat, _ y: CGFloat, _ strong: CGFloat, _ no: CGFloat, _ open: CGFloat) {
        at(x + sin(no * 19) * no * 7, y) {
            let muscle = 4 + 9 * strong
            let lift = max(open, strong)
            let tremble = sin(time * 31) * strong * 1.2
            for side in [-1, 1] as [CGFloat] {
                line(side * 9, -7, side * 10, -1, shade(0.6), 7)
                // From hanging down to a fist beside the head
                let (elbowX, elbowY) = (side * (26 + 7 * lift), -16 - 8 * lift)
                let (fistX, fistY) = (side * (27 - 3 * lift) + tremble, -4 - 40 * lift - 12 * open)
                line(side * 17, -26, elbowX, elbowY, shade(0.6), 7)
                line(elbowX, elbowY, fistX, fistY, shade(0.6), 6.5)
                disc((side * 17 + elbowX) / 2, (-26 + elbowY) / 2 - muscle * 0.35, muscle, shade(0.6))
                disc(fistX, fistY, 5, shade(0.75))
            }
            // Its shackle, which is its hat
            at(0, -38 - 13 * open, turn: -16 * open) {
                arc(0, 0, 11, 180, 180, ink, 5.5)
                line(-11, 0, -11, 7, ink, 5.5)
                line(11, 0, 11, either(open > 0.2, 1, 7), ink, 5.5)
            }
            box(-20, -37, 20, -4, 8, fill)
            // Asleep, then awake, then wide awake
            let awake = min(1, strong * 4)
            for side in [-1, 1] as [CGFloat] {
                if awake < 0.15 {
                    line(side * 8 - 3, -24, side * 8 + 3, -24, onFill, 2.2)
                } else {
                    oval(side * 8 - 3.2, -24 - 4 * awake, side * 8 + 3.2, -24 + 4 * awake, onFill)
                    disc(side * 8 + 1, -25, 1.2, fill)
                }
            }
            if strong > 0.55 || open > 0 { arc(0, -17, 6, 15, 150, onFill, 2.4) }
            if strong <= 0.55 && open == 0 { line(-4, -13, 4, -13, onFill, 2.4) }
            if strong < 0.04 && open == 0 {
                let puff = mod(time * 0.5, 1)
                write("z", 24 + puff * 8, -40 - puff * 16, 13, ink.faded(1 - puff))
            }
            if strong > 0.5 && open == 0 {
                let drop = mod(time * 1.3, 1)
                disc(25, -40 + drop * 14, 2.4, ink.faded(1 - drop))
            }
        }
    }

    /// The plates that make a barbell of the bar: one more at each end as the word gets stronger.
    func plates(_ left: CGFloat, _ right: CGFloat, _ y: CGFloat, _ strong: CGFloat) {
        each(3) { plate in
            let seen = min(1, max(0, strong * 3.4 - plate))
            let tall = (20 - plate * 3) * seen
            if seen > 0.05 {
                box(left - 9 - plate * 8, y - tall, left - 3 - plate * 8, y + tall, 2.5, shade(0.7 - plate * 0.14))
                box(right + 3 + plate * 8, y - tall, right + 9 + plate * 8, y + tall, 2.5, shade(0.7 - plate * 0.14))
            }
        }
        line(left - 30, y, left + 4, y, shade(0.5), 4)
        line(right - 4, y, right + 30, y, shade(0.5), 4)
    }
}
