import UIKit

/// The sleepy face of OverflowingBar, as large as the screen, whose mouth is the bar. Drawn the same on Android, in YawnDrawing.kt.
extension Crayon {
    /// What is above its mouth, squeezed against the top of the screen as the mouth opens by `up`, from 0 to 1; what is under it goes down
    /// by `down`. Its eyes are half closed: `peek` opens one, `tight` shuts both.
    func sleepyFace(_ edge: CGFloat, _ top: CGFloat, _ low: CGFloat, _ up: CGFloat, _ down: CGFloat, _ peek: CGFloat, _ tight: CGFloat) {
        let breath = sin(time * 2.2)
        box(-edge, top - 4, edge, low + 4, 0, shade(0.13))
        // Its spots
        each(9) { spot in
            let x = (mod(spot * 0.618 + 0.12, 1) * 2 - 1) * edge, y = low - 20 - mod(spot * 47, 90)
            oval(x - 16 - mod(spot, 3) * 7, y - 8 - mod(spot, 2) * 5, x + 16 + mod(spot, 3) * 7, y + 8 + mod(spot, 2) * 5, shade(0.19))
        }
        at(0, top, high: 1 - 0.72 * up) {
            at(0, -top) {
                for side in [-1, 1] as [CGFloat] {
                    // An ear, whose tip hangs and twitches
                    let twitch = 4 * sin(time * 23) * max(0, sin(time * 0.8 + side) - 0.93) * 14
                    fill(from(side * 232, top - 6) {
                        $0.curve(side * 236, top + 26, side * (300 + twitch), top + 66, side * (322 + twitch), top + 74)
                        $0.curve(side * 334, top + 50, side * 322, top + 10, side * 312, top - 6)
                        $0.close()
                    }, shade(0.3))
                    fill(from(side * 256, top - 6) {
                        $0.curve(side * 262, top + 22, side * (300 + twitch), top + 48, side * (314 + twitch), top + 56)
                        $0.curve(side * 318, top + 36, side * 308, top + 8, side * 298, top - 6)
                        $0.close()
                    }, shade(0.2))
                }
                sleepyEye(-178, top * 0.5, 0.42 * (1 - tight) + 0.5 * peek, tight, 1)
                sleepyEye(178, top * 0.5, 0.34 * (1 - tight), tight, -1)
                // Its nostrils, wider as it breathes in
                for side in [-1, 1] as [CGFloat] {
                    at(side * 22, -29, turn: side * 24) { oval(-11 - 1.5 * breath, -5.5 - breath, 11 + 1.5 * breath, 5.5 + breath, ground) }
                }
            }
        }
        // It dribbles
        let drip = 32 + 12 * sin(time * 1.1) + 60 * down
        line(-206, 0, -206, drip, fill, 7)
        disc(-206, drip + 3, 7, fill)
        // Its cheeks, and its two paws under its chin
        for side in [-1, 1] as [CGFloat] {
            at(side * 296, -4 + 30 * down - 30 * up) {
                each(3) { hair in line(side * (20 - hair * 8), 30 + hair * 13, side * (64 - hair * 6), 24 + hair * 17, shade(0.42), 2.5) }
            }
            at(side * 128, low - 6 + 62 * down + 1.5 * breath, turn: side * -5) {
                box(-60, -58, 60, 40, 34, ground)
                box(-55, -53, 55, 40, 30, shade(0.36))
                each(2) { gap in line(-18 + gap * 36, -52, -18 + gap * 36, -30, ground, 4) }
                each(3) { claw in
                    fill(from(-44 + claw * 36, -50) {
                        $0.bend(-36 + claw * 36, -68, -28 + claw * 36, -50)
                        $0.close()
                    }, shade(0.85))
                }
            }
        }
    }

    /// Open by so much, from 0 to 1, under a heavy lid; shut tight, it is a fold, and a tear comes.
    private func sleepyEye(_ x: CGFloat, _ y: CGFloat, _ open: CGFloat, _ tight: CGFloat, _ way: CGFloat) {
        let blink = either(mod(time + x * 0.01, 5.3) < 0.22, 0, 1), seen = open * blink
        disc(x, y, 50, ground)
        disc(x, y, 45, shade(0.95))
        disc(x + way * 9, y + 14, 19, ground)
        disc(x + way * 9 + 6, y + 8, 5, shade(0.95))
        // The lid comes down over it, the other one up
        let edge = y + 32 - 68 * seen
        clip(x - 51, y - 51, x + 51, edge) { disc(x, y, 50, ground); disc(x, y, 46, shade(0.34)) }
        clip(x - 51, y + 32, x + 51, y + 51) { disc(x, y, 50, ground); disc(x, y, 46, shade(0.24)) }
        let half = 48 * power(max(0, 1 - power(abs(edge - y) / 50, 2)), 0.5)
        line(x - half, edge, x + half, edge, ground, 6)
        // Its brow goes up as it yawns
        trace(from(x - 44, y - 54 - 8 * tight) { $0.bend(x, y - 78 - 10 * tight, x + 44, y - 54 - 8 * tight) }, shade(0.5), 8)
        if tight > 0.3 {
            let drop = mod(time * 0.9 + x, 1)
            disc(x + way * -44, y + 30 + drop * 34, 8 * min(1, (1 - drop) * 3) * min(1, tight * 1.4), fill)
        }
    }

    /// The mouth and its lips, from `up` to `low`; those of a jaw are harder.
    func lips(_ half: CGFloat, _ up: CGFloat, _ low: CGFloat, _ isJaw: Bool) {
        box(-half - 9, up - 9, half + 9, low + 9, 22, ground)
        box(-half - 6, up - 6, half + 6, low + 6, 20, shade(either(isJaw, 0.5, 0.3)))
        box(-half, up, half, low, 24, fill)
        for side in [-1, 1] as [CGFloat] { trace(from(side * (half + 12), (up + low) / 2 - 12) { $0.bend(side * (half + 24), (up + low) / 2, side * (half + 14), (up + low) / 2 + 14) }, shade(0.42), 5) }
    }

    /// In the mouth: a tongue at the bottom, a few teeth at both ends, and the small bell of the throat. On jaws, they are sharp.
    func mouth(_ half: CGFloat, _ up: CGFloat, _ low: CGFloat, _ isJaw: Bool) {
        let high = low - up, grown = min(1, max(0, (high - 34) / 110))
        if grown <= 0 { return }
        let dark = onFill.faded(0.22), tooth = pick(on.isInkDark, onFill, ink)
        clip(-half, up, half, low) {
            // The throat, then the tongue, which trembles
            oval(-half * 0.62 * grown, up + high * 0.16, half * 0.62 * grown, low + high * 0.2, dark)
            let sing = 5 * sin(time * 9) * grown
            line(0, up, sing * 0.6, up + 22 * grown + high * 0.1, fill, 15 * grown)
            disc(sing, up + 30 * grown + high * 0.1, 15 * grown, fill)
            let lick = low - high * 0.3 + 3 * sin(time * 9)
            fill(from(-half * 0.5, low + 2) {
                $0.curve(-half * 0.5, lick - 14, -half * 0.12, lick - 20, 0, lick)
                $0.curve(half * 0.12, lick - 20, half * 0.5, lick - 14, half * 0.5, low + 2)
                $0.close()
            }, onFill.faded(0.4))
            line(0, lick + 12, 0, low, dark, 5)
            if isJaw {
                let wide = 2 * half / 15
                each(15) { one in
                    let x = -half + (one + 0.5) * wide, long = (26 + mod(one * 5, 3) * 7) * grown
                    for path in [through(x - wide * 0.4, up - 4, x + wide * 0.4, up - 4, x, up + long), through(x + wide * 0.1, low + 4, x + wide * 0.9, low + 4, x + wide / 2, low - long)] {
                        trace(path, ground, 7)
                        fill(path, tooth)
                    }
                }
            } else {
                for side in [-1, 1] as [CGFloat] {
                    each(2) { one in
                        let x = side * (half * 0.4 + one * 62)
                        box(x - 27, up - 24, x + 27, up + (42 - one * 9) * grown, 11, ground)
                        box(x - 23, up - 20, x + 23, up + (38 - one * 9) * grown, 9, tooth)
                        box(x - 23 + side * 40, low - (34 - one * 7) * grown, x + 23 + side * 40, low + 24, 11, ground)
                        box(x - 19 + side * 40, low - (30 - one * 7) * grown, x + 19 + side * 40, low + 20, 9, tooth)
                    }
                }
            }
        }
    }

    /// What it blows out of its nose as it sleeps, `size` being from 0 to 1, until it bursts.
    func snoreBubble(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ burst: CGFloat) {
        if burst > 0 {
            each(7) { part in
                let way = part * 6.283 / 7, far = 18 + (1 - burst) * 20
                line(x + 20 + far * cos(way), y + far * sin(way), x + 20 + (far + 8 * burst) * cos(way), y + (far + 8 * burst) * sin(way), fill.faded(burst), 3)
            }
            return
        }
        let radius = 4 + 16 * size
        disc(x + radius, y, radius, fill.faded(0.3))
        ring(x + radius, y, radius, fill, 3)
        arc(x + radius, y, radius * 0.62, 200, 60, ink.faded(0.8), 2.5)
    }
}
