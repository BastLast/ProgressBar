import UIKit

/// The picture of InfinityEight. Drawn the same on Android, in MeadowDrawing.kt.
extension Crayon {
    /// The night, over a meadow with its fence.
    func meadow(_ reach: CGFloat, _ right: CGFloat, _ low: CGFloat) {
        disc(reach - 66, 62, 21, shade(0.85))
        disc(reach - 56, 55, 18, ground)
        each(11) { star in disc((mod(star * 0.5698 + 0.3, 1) * 2 - 1) * reach, 32 + mod(star * 0.7549, 1) * 84, 1.7, shade(0.5)) }
        oval(-right - 120, 158, -10, 330, shade(0.1))
        oval(-190, 166, right + 190, 340, shade(0.13))
        box(-right, 214, right, low + 4, 0, shade(0.2))
        line(-right, 176, right, 176, shade(0.33), 7)
        line(-right, 197, right, 197, shade(0.33), 7)
        each(19) { post in box((post - 9) * 62 - 6, 158, (post - 9) * 62 + 6, 221, 3, shade(0.42)) }
        each(12) { tuft in
            let x = (tuft - 5.5) * 88 + 14 * sin(tuft * 3)
            each(3) { blade in line(x + blade * 4, 230, x + blade * 7 - 3, 220 - 2 * sin(blade * 1.6), shade(0.36), 2.5) }
        }
    }

    /// What a press adds, in two boards on one sign. The 8 is held by a single nail, in its middle.
    func signOfEight(_ angle: CGFloat, _ down: CGFloat) {
        box(-82, 160, -68, 222, 3, shade(0.5))
        box(68, 160, 82, 222, 3, shade(0.5))
        box(-112, 70, 112, 184, 18, shade(0.5))
        at(0, 7 * down) {
            box(-112, 62, 112, 176, 18, fill)
            line(-79, 119, -41, 119, onFill, 12)
            line(-60, 100, -60, 138, onFill, 12)
            at(44, 118, turn: angle) {
                ring(0, -21, 16, onFill, 13)
                ring(0, 20, 20, onFill, 13)
                disc(0, -2, 3.6, fill)
            }
        }
    }

    func sheep(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat) {
        at(x, y, turn: turn) {
            line(-9, 6, -14, 15, shade(0.5), 4)
            line(-4, 6, -1, 15, shade(0.5), 4)
            line(6, 6, 3, 15, shade(0.5), 4)
            line(10, 6, 15, 15, shade(0.5), 4)
            each(2) { layer in
                let more = 2.5 * (1 - layer), colour = pick(layer == 0, ground, ink)
                disc(-11, -1, 8 + more, colour)
                disc(-5, -7, 8 + more, colour)
                disc(4, -7, 8 + more, colour)
                disc(10, -1, 8 + more, colour)
                disc(0, 3, 9 + more, colour)
            }
            at(17, -6, turn: 20) {
                oval(-7, -6, 8, 6, ground)
                oval(-5, -4.5, 7, 4.5, shade(0.5))
                disc(1.5, -1.5, 1.3, ground)
            }
        }
    }
}
