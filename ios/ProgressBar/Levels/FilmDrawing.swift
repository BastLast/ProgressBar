import UIKit

/// The film of VideoBar, and the set it is watched on. Drawn the same on Android, in FilmDrawing.kt.
extension Crayon {
    /// The set: its body on its feet, the glass, and what is written under the bar.
    func televisionSet(_ reach: CGFloat, _ low: CGFloat) {
        for side in [-1, 1] as [CGFloat] {
            line(side * (reach - 60), low - 18, side * (reach - 48), low + 4, shade(0.34), 8)
            line(side * 6, -156, side * 44, -176, shade(0.34), 4)
        }
        box(-reach - 18, -158, reach + 18, low - 12, 22, shade(0.2))
        box(-reach - 6, -147, reach + 6, low - 70, 12, ground)
        box(-reach - 3, low - 61, reach + 3, low - 39, 11, ground)
        // What every player has, and nobody uses
        frame(reach - 15, low - 29, reach - 1, low - 20, 2, shade(0.55), 2)
        write("HD", reach - 34, low - 24, 12, shade(0.55))
    }

    /// A day goes by behind a plant on the sill of a window; then another one.
    func window(_ reach: CGFloat, _ low: CGFloat, _ days: CGFloat) {
        let (right, bottom) = (reach + 6, low - 70)
        let hour = mod(days, 1)
        let light = max(0, min(1, sin(hour * 2 * CGFloat.pi) * 2.5 + 0.5))
        clip(-right, -147, right, bottom) {
            box(-right, -147, right, bottom, 12, shade(0.05 + 0.1 * light))
            each(14) { star in
                let seen = (1 - light) * (0.5 + 0.5 * sin(time * 3 + star * 2))
                disc(mod(star * 137, 2 * right) - right, -136 + mod(star * 53, 130), 1.6, ink.faded(seen))
            }
            // The sun, then the moon, from one side to the other
            each(2) { one in
                let way = mod(days + one * 0.5, 1) * 2
                let x = -right + 2 * right * way
                let y = bottom - 50 - sin(min(1, way) * CGFloat.pi) * 190
                if way < 1 {
                    if one == 0 { disc(x, y, 30, fill.faded(0.16)) }
                    disc(x, y, either(one == 0, 20, 14), pick(one == 0, fill, shade(0.75)))
                    if one == 1 { disc(x + 7, y - 4, 12, shade(0.05)) }
                }
            }
            fill(from(-right, bottom) { $0.to(-right, bottom - 62); $0.curve(-right * 0.6, bottom - 120, -right * 0.35, bottom - 50, 0, bottom - 74); $0.curve(right * 0.3, bottom - 100, right * 0.6, bottom - 40, right, bottom - 84); $0.to(right, bottom) }, shade(0.1 + 0.08 * light))
            box(-right, bottom - 26, right, bottom, 0, shade(0.3))
            line(-right, bottom - 27, right, bottom - 27, shade(0.42), 3)
        }
    }

    /// From a seed to a flower; a ladybug climbs along, and will be there just in time.
    func plant(_ floor: CGFloat, _ grown: CGFloat, _ proud: CGFloat) {
        let tall = 14 + 172 * power(grown, 0.8)
        let sway = sin(time * 1.3) * 5 * grown + sin(time * 9) * 5 * proud
        let base = floor - 42
        let top = base - tall
        // Where the stem is, that far up
        func stem(_ up: CGFloat) -> CGFloat { sin(up * 5) * 9 * grown + sway * up * up }
        each(6) { leaf in
            let up = (22 + leaf * 26) / tall
            let size = max(0, min(1, (tall - 22 - leaf * 26) / 34))
            let side = either(mod(leaf, 2) == 0, 1, -1)
            if size > 0 {
                let droop = side * (-8 - 16 * size) + sway
                at(stem(up), base - tall * up, turn: droop, wide: size * side, high: size) {
                    fill(from(0, 0) { $0.curve(10, -20, 34, -18, 44, -4); $0.curve(32, 8, 12, 10, 0, 0) }, shade(0.62))
                    line(4, -1, 32, -5, shade(0.4), 2)
                }
            }
        }
        let stalk = from(0, base) { $0.curve(stem(0.33) * 1.3, base - tall * 0.33, stem(0.66) * 1.3, base - tall * 0.66, stem(1), top) }
        trace(stalk, shade(0.62), 5)
        let bud = max(0, min(1, (grown - 0.66) / 0.2))
        let open = max(0, min(1, (grown - 0.85) / 0.14))
        if bud > 0 {
            at(stem(1), top, turn: sway * 1.5) {
                each(8) { petal in
                    let spread = (petal - 3.5) * (6 + 39 * open)
                    at(0, 0, turn: spread) { oval(-9 * bud, -36 * bud, 9 * bud, -4 * bud, fill) }
                    at(0, 0, turn: spread) { line(0, -24 * bud, 0, -12 * bud, onFill.faded(0.25), 1.5) }
                }
                disc(0, 0, 5 + 7 * open, ink)
                if open > 0.6 {
                    for side in [-1, 1] as [CGFloat] { disc(side * 4, -1, 1.6, ground) }
                    arc(0, 1, 5, 30, 120, ground, 1.6)
                }
            }
        }
        // The pot
        fill(through(-32, floor - 42, 32, floor - 42, 23, floor, -23, floor), shade(0.72))
        box(-37, floor - 50, 37, floor - 36, 4, shade(0.85))
        // The ladybug, on its way up
        let up = 0.96 * grown
        at(stem(up) + 5, base - tall * up, turn: 4) {
            line(6, -4, 9, -8, ink, 1.5)
            disc(3, -7, 4, ink)
            oval(-4, -6, 8, 8, fill)
            line(3, -5, 2, 7, onFill, 1.5)
            disc(-0.5, 2, 1.5, onFill)
            disc(5, 1, 1.5, onFill)
        }
    }

    /// What the player shows over the film: what a touch has just done, or that it waits.
    func playerSign(_ x: CGFloat, _ y: CGFloat, _ isPlaying: Bool, _ seen: CGFloat) {
        let size = 1 + 0.25 * (1 - seen)
        disc(x, y, 38 * size, ground.faded(0.6 * seen))
        ring(x, y, 38 * size, ink.faded(seen), 3.5)
        if isPlaying {
            for side in [-1, 1] as [CGFloat] { line(x + side * 8, y - 12, x + side * 8, y + 12, ink.faded(seen), 7) }
        } else {
            fill(through(x - 9, y - 16, x + 18, y, x - 9, y + 16), ink.faded(seen))
        }
    }

    /// Ten seconds further, or back: a bulge of light, arrows, and the seconds.
    func skipSign(_ reach: CGFloat, _ low: CGFloat, _ side: CGFloat, _ seen: CGFloat) {
        let x = side * reach * 0.7
        clip(-reach - 6, -147, reach + 6, low - 70) { disc(side * (reach * 0.42 + 420), 10, 420, ink.faded(0.13 * seen)) }
        each(3) { arrow in
            let lit = either(mod((1 - seen) * 7, 3) >= arrow, 1, 0.35)
            let left = x + side * (arrow - 1) * 24
            fill(through(left - side * 8, -12, left + side * 11, 0, left - side * 8, 12), ink.faded(seen * 2 * lit))
        }
        write(pick(side > 0, "+10", "−10"), x, 36, 24, ink.faded(seen * 2))
    }

    /// It loads: what has not come yet cannot be seen.
    func loadingSign(_ x: CGFloat, _ y: CGFloat) {
        each(8) { dot in
            let turn = dot * CGFloat.pi / 4
            disc(x + 24 * cos(turn), y + 24 * sin(turn), 4.5, ink.faded(0.2 + 0.8 * mod(dot / 8 - time * 1.1, 1)))
        }
    }
}
