import UIKit

/// The suitcase of Padlock, packed too full, on the belt of an airport. Drawn the same on Android, in SuitcaseDrawing.kt.
extension Crayon {
    /// The belt, which is the bar, on its rollers.
    func belt(_ reach: CGFloat, _ y: CGFloat) {
        box(-reach - 12, y - 12, reach + 12, y + 20, 14, shade(0.24))
        each(13) { roller in
            let x = -reach + 8 + roller * (reach * 2 - 16) / 12
            disc(x, y + 14, 4.5, shade(0.5))
        }
    }

    /// The suitcase, from the middle of its foot: it swells as the code comes, and trembles; at the end its lid is thrown open.
    func suitcase(_ y: CGFloat, _ half: CGFloat, _ high: CGFloat, _ full: CGFloat, _ beat: CGFloat, _ open: CGFloat) {
        let swell = full * full * 12 + beat * 3
        let shake = sin(time * 40) * max(0, full - 0.6) * 3
        at(shake, y) {
            let top = -high - swell
            let side = half + swell
            // What is inside comes out: first a sock, then a sleeve
            if open < 0.05 {
                if full > 0.35 { sleeve(-side + 84, top + 8, min(1, (full - 0.35) * 2.2)) }
                if full > 0.6 { sock(side - 92, top + 8, min(1, (full - 0.6) * 2.8)) }
            }
            // Its handle
            at(0, -open * 62, turn: -open * 9) {
                frame(-44, top - 20, 44, top + 14, 12, shade(0.6), 8)
                box(-side, top, side, -high * 0.56, 18, shade(0.3))
                box(-side + 10, top + 9, side - 10, top + 13, 2, shade(0.45))
            }
            if open > 0.02 { box(-side + 8, -high * 0.56 - open * 40, side - 8, -high * 0.5, 6, ground) }
            box(-side, -high * 0.56 + 3, side, 0, 18, shade(0.34))
            for edge in [-1, 1] as [CGFloat] {
                // Its corners, and its two straps
                disc(edge * (side - 13), -13, 8, shade(0.6))
                disc(edge * (side - 13), top + 13 - open * 62, 8, shade(0.6))
                box(edge * (side - 46) - 8, -high * 0.56 + 3, edge * (side - 46) + 8, 0, 0, shade(0.5))
                if open < 0.05 {
                    box(edge * (side - 46) - 8, top, edge * (side - 46) + 8, -high * 0.5, 0, shade(0.5))
                    box(edge * (side - 46) - 12, -high * 0.56 - 9, edge * (side - 46) + 12, -high * 0.56 + 9, 4, fill)
                }
            }
        }
    }

    func sock(_ x: CGFloat, _ y: CGFloat, _ out: CGFloat) {
        at(x, y + 30 * (1 - out), turn: 14 + 5 * sin(time * 3)) {
            line(0, 4, 0, -22, fill, 13)
            line(0, -24, 11, -28, fill, 13)
            line(-6, -8, 6, -8, onFill.faded(0.5), 4)
        }
    }

    func sleeve(_ x: CGFloat, _ y: CGFloat, _ out: CGFloat) {
        at(x, y + 30 * (1 - out), turn: -18 + 6 * sin(time * 2.4)) {
            line(0, 6, 0, -24, shade(0.85), 15)
            line(0, -24, -14, -34, shade(0.85), 13)
            line(-10, -38, -19, -28, shade(0.6), 4)
        }
    }

    /// All that was inside, thrown up in the air.
    func clothes(_ y: CGFloat, _ age: CGFloat) {
        each(9) { one in
            let way = (one - 4) * 74
            let x = way * (0.4 + age * 1.5)
            let high = y - age * (430 + 60 * abs(sin(one * 2.1))) + age * age * 430
            at(x, high, turn: age * 300 * sin(one * 1.9) + one * 40) {
                if mod(one, 3) == 0 {
                    sock(0, 12, 1)
                } else if mod(one, 3) == 1 {
                    // A shirt
                    fill(through(-14, -16, 14, -16, 28, -4, 20, 6, 13, 0, 13, 20, -13, 20, -13, 0, -20, 6, -28, -4), shade(0.85))
                    line(0, -14, 0, 18, shade(0.5), 2)
                } else {
                    // Pants with spots
                    fill(through(-18, -10, 18, -10, 16, 8, 5, 9, 0, 2, -5, 9, -16, 8), ink)
                    each(3) { spot in disc(-10 + spot * 10, -4 + 4 * sin(spot * CGFloat.pi / 2), 2.6, fill) }
                }
            }
        }
    }
}
