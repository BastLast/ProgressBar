import UIKit

/// The kettle of Padlock, which only boils at the right setting. Drawn the same on Android, in KettleDrawing.kt.
extension Crayon {
    /// The bar is the thermometer: its bulb, its glass and its marks.
    func thermometer(_ reach: CGFloat, _ hot: CGFloat) {
        box(-reach - 8, -14, reach + 10, 14, 14, shade(0.26))
        disc(-reach - 6, 0, 23, shade(0.26))
        disc(-reach - 6, 0, 16 + hot * 1.5 * sin(time * 12), fill)
        line(-reach - 6, 0, -reach + 8, 0, fill, 14)
        each(21) { mark in
            let x = -reach + 20 + mark * (reach * 2 - 40) / 20
            line(x, 20, x, either(mod(mark, 5) == 0, 31, 26), shade(0.45), 2.5)
        }
    }

    /// The stand, with the plate that heats, and the panel of the dials.
    func stand(_ kettle: CGFloat, _ left: CGFloat, _ right: CGFloat, _ hot: CGFloat) {
        box(left, 84, right, 180, 18, shade(0.22))
        box(kettle - 84, 170, right, 188, 9, shade(0.34))
        box(kettle - 58, 163, kettle + 58, 172, 4, shade(0.5))
        box(kettle - 58, 163, kettle + 58, 172, 4, fill.faded(hot))
        // How hot it is under each dial
        line(left + 16, 94, right - 16, 94, shade(0.34), 2.5)
    }

    /// The kettle, on its plate: the hotter it is, the more it trembles and the redder it gets; when it boils it whistles, and its
    /// lid dances.
    func kettle(_ x: CGFloat, _ hot: CGFloat, _ boil: CGFloat) {
        let tremble = sin(time * 47) * (hot * hot * 1.6 + boil * 1.4)
        at(x + tremble, 162 - boil * abs(sin(time * 21)) * 4, turn: sin(time * 31) * boil * 2) {
            let clatter = abs(sin(time * 29)) * hot * hot * 5
            // The handle, over the lid
            arc(0, -84, 46, 180, 180, shade(0.5), 9)
            // The spout, on the left
            fill(from(-42, -30) {
                $0.curve(-74, -34, -72, -74, -92, -86)
                $0.to(-76, -98)
                $0.curve(-52, -84, -54, -66, -38, -66)
                $0.close()
            }, shade(0.66))
            at(0, -84 - clatter - boil * (12 + 12 * abs(sin(time * 17))), turn: sin(time * 23) * (hot * hot * 3 + boil * 13)) {
                oval(-34, -8, 34, 8, shade(0.5))
                disc(0, -12, 7, ink)
            }
            fill(from(-60, 0) {
                $0.curve(-68, -34, -50, -84, -34, -84)
                $0.to(34, -84)
                $0.curve(50, -84, 68, -34, 60, 0)
                $0.close()
            }, shade(0.78))
            // It reddens from below
            clip(-70, -84 * hot, 70, 2) {
                fill(from(-60, 0) {
                    $0.curve(-68, -34, -50, -84, -34, -84)
                    $0.to(34, -84)
                    $0.curve(50, -84, 68, -34, 60, 0)
                    $0.close()
                }, fill.faded(0.25 + 0.55 * hot))
            }
            arc(-18, -50, 22, 170, 60, ink, 4)
            // Asleep when it is cold, then more and more awake
            for side in [-1, 1] as [CGFloat] {
                if hot < 0.4 {
                    arc(4 + side * 15, -46, 6, 20, 140, ground, 3.2)
                } else {
                    oval(4 + side * 15 - 5, -48 - 7 * hot, 4 + side * 15 + 5, -48 + 7 * hot, ground)
                }
            }
            if boil > 0.1 {
                disc(4, -26, 6, ground)
            } else {
                line(-1, -27, 9, -27, ground, 3.2)
            }
        }
    }

    /// Steam out of the spout, then a whistle.
    func steam(_ x: CGFloat, _ hot: CGFloat, _ boil: CGFloat) {
        each(9) { puff in
            let way = mod(time * (0.35 + hot * 0.5 + boil) + puff / 9, 1)
            let size = (5 + way * 20) * (0.3 + hot * 0.7 + boil * 0.5)
            let seen = max(0, hot - 0.15) * (1 - way) * 0.75
            disc(x - 88 - way * (26 + boil * 60) + 8 * sin(puff * 2.4 + time), 66 - way * 62, size, shade(0.7).faded(seen))
        }
        if boil > 0.1 {
            each(3) { wave in arc(x - 86, 66, 22 + mod(wave * 14 + time * 90, 42), 170, 76, ink.faded(0.8), 4) }
            each(2) { note in
                let way = mod(time * 1.1 + note / 2, 1)
                at(x + 40 + note * 30 + 12 * sin(way * 6), 62 - way * 40, turn: 10 * sin(time * 8 + note)) {
                    oval(-8, -5, 6, 5, ink.faded(sin(way * CGFloat.pi)))
                    line(5, 0, 5, -26, ink.faded(sin(way * CGFloat.pi)), 3)
                    line(5, -26, 14, -20, ink.faded(sin(way * CGFloat.pi)), 3.5)
                }
            }
        }
    }

    /// What covers the thermometer for a while, and clears slowly.
    func mist(_ reach: CGFloat, _ thick: CGFloat) {
        each(30) { puff in
            let x = -reach + 6 + puff * (reach * 2 - 12) / 29 + 9 * sin(time * 1.3 + puff * 2)
            disc(x, 5 * sin(puff * 1.7) - (1 - thick) * 16, 27 * min(1, thick * 1.6), shade(0.5).faded(min(1, thick * 1.8)))
        }
    }
}
