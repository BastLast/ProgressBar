import UIKit

/// The places of the game, for the levels of its players: so dark that a bar, a number and things are read anywhere on them.
/// Drawn the same on Android, in DecorDrawing.kt.
extension Crayon {
    /// One of them, as large as that and centred on 0.
    func decor(_ name: String, _ wide: CGFloat, _ high: CGFloat) {
        let right = wide / 2, low = high / 2
        clip(-right, -low, right, low) {
            switch name {
            case "meadow": meadowDecor(right, low)
            case "sea": seaDecor(right, low)
            case "street": streetDecor(right, low)
            case "circus": circusDecor(right, low)
            case "ice": iceDecor(right, low)
            case "bedroom": bedroomDecor(right, low)
            default: break
            }
        }
    }

    /// So many stars without order, always at the same places, down to `low`; some of them twinkle.
    private func stars(_ count: Int, _ right: CGFloat, _ high: CGFloat, _ low: CGFloat) {
        each(count) { star in
            let seen = 0.3 + 0.08 * mod(star, 3) + either(mod(star, 4) == 0, 0.14 * sin(time * 1.6 + star), 0)
            disc((mod(star * 0.5698 + 0.33, 1) * 2 - 1) * right, high + mod(star * 0.7549 + 0.1, 1) * (low - high), 1.1 + mod(star, 3) * 0.5, shade(seen))
        }
    }

    /// The night over the sheep of the 8, without them.
    private func meadowDecor(_ right: CGFloat, _ low: CGFloat) {
        stars(26, right, -low + 12, low * 0.1)
        disc(right - 82, -low + 62, 27, shade(0.34))
        disc(right - 69, -low + 53, 23, ground)
        // Hills one behind another, and a few trees
        oval(-right * 1.3, low * 0.3, right * 0.35, low * 2.4, shade(0.06))
        each(4) { tree in
            let x = -right * 0.72 + tree * 29, y = low * 0.34 + 3 * sin(tree * 2.4)
            line(x, y, x, y - 14, shade(0.13), 4)
            disc(x, y - 22, 13 - mod(tree, 2) * 3, shade(0.12))
        }
        oval(-right * 0.5, low * 0.42, right * 1.5, low * 2.4, shade(0.1))
        // The fence
        let grass = low - 34
        line(-right, grass - 31, right, grass - 31, shade(0.16), 6)
        line(-right, grass - 13, right, grass - 13, shade(0.16), 6)
        each(19) { post in
            let x = (post - 9) * 58
            fill(through(x - 5.5, grass + 6, x - 5.5, grass - 41, x, grass - 47, x + 5.5, grass - 41, x + 5.5, grass + 6), shade(0.21))
        }
        box(-right, grass, right, low, 0, shade(0.14))
        each(17) { tuft in
            let x = (tuft - 8) * 57 + 14 * sin(tuft * 3), y = grass + 3 + 15 * mod(tuft * 0.618, 1), wind = 1.5 * sin(time * 1.3 + tuft)
            each(3) { blade in line(x + blade * 4, y, x + blade * 7 - 3 + wind, y - 10 - 2 * sin(blade * 1.6), shade(0.24), 2.4) }
            if mod(tuft, 4) == 1 { disc(x + 22 + wind, y - 9, 3.4, shade(0.34)); line(x + 22, y + 2, x + 22 + wind, y - 6, shade(0.24), 2) }
        }
        // Fireflies
        each(5) { one in
            let x = (one - 2) * right * 0.38 + 26 * sin(time * 0.5 + one * 2), y = low * 0.44 + 13 * sin(time * 0.8 + one * 1.7), glow = max(0, sin(time * 1.1 + one * 1.9))
            disc(x, y, 6, fill.faded(0.12 * glow))
            disc(x, y, 2.2, fill.faded(0.45 * glow))
        }
    }

    /// That of the castaway: his island, and a ship far away.
    private func seaDecor(_ right: CGFloat, _ low: CGFloat) {
        let horizon = low * 0.2
        stars(22, right, -low + 12, horizon - 30)
        disc(-right + 92, horizon, 42, shade(0.16))
        disc(-right + 92, horizon, 32, shade(0.24))
        // A ship goes by, as slow as it is far
        let shipX = mod(time * 5 + right * 1.35, right * 2 + 120) - right - 60
        at(shipX, horizon + 1 + sin(time * 1.3), wide: 0.62, high: 0.62) {
            box(-14, -64, 2, -40, 3, shade(0.28))
            box(-38, -42, 26, -20, 5, shade(0.22))
            fill(from(-60, -25) { $0.to(70, -25); $0.bend(62, -6, 48, 6); $0.to(-50, 6); $0.close() }, shade(0.3))
            each(4) { window in disc(-28 + window * 15, -32, 3.6, ground) }
            each(3) { puff in
                let way = mod(time * 0.3 + puff / 3, 1)
                disc(-8 - way * 42, -72 - way * 20, 5 + way * 9, shade(0.2).faded(1 - way))
            }
        }
        box(-right, horizon, right, low, 0, shade(0.07))
        line(-right, horizon, right, horizon, shade(0.17), 2)
        // The light of the sun on the water
        each(4) { one in let half = 26 - one * 5 + 4 * sin(time * 1.2 + one); line(-right + 92 - half, horizon + 9 + one * 10, -right + 92 + half, horizon + 9 + one * 10, shade(0.17), 2.6) }
        // Waves, the nearer the larger
        each(4) { row in
            let y = horizon + 24 + row * (low - horizon - 24) / 4, size = 9 + row * 3.5, drift = 10 * sin(time * 0.7 + row * 1.7)
            each(9) { one in
                let x = (one - 4) * right * 0.27 + mod(row, 2) * right * 0.13 + drift
                trace(from(x - size, y) { $0.bend(x - size * 0.5, y + size * 0.5, x, y); $0.bend(x + size * 0.5, y + size * 0.5, x + size, y) }, shade(0.13 + row * 0.015), 2.6)
            }
        }
        // The island, in its corner, and its palm tree
        let landX = right - 84
        oval(landX - 118, low - 27, landX + 140, low + 60, shade(0.14))
        oval(landX - 106, low - 20, landX + 140, low + 60, shade(0.23))
        let topX = landX - 12, topY = low - 118
        trace(from(landX + 12, low - 14) { $0.bend(landX + 6, low - 70, topX, topY) }, shade(0.2), 10)
        each(6) { leaf in
            at(topX, topY, turn: -198 + leaf * 43 + 2.5 * sin(time * 1.1 + leaf)) {
                fill(from(0, -2) { $0.bend(26, -19, 54, 9); $0.bend(26, -3, 0, 5); $0.close() }, shade(0.2 + 0.06 * mod(leaf, 2)))
            }
        }
        for side in [-1, 1] as [CGFloat] { disc(topX + side * 7, topY + 8, 6, shade(0.32)) }
    }

    /// The roofs around the sign of neon, seen from the pavement.
    private func streetDecor(_ right: CGFloat, _ low: CGFloat) {
        stars(26, right, -low + 10, low * 0.1)
        disc(-right + 152, -low + 62, 42, shade(0.05))
        disc(-right + 152, -low + 62, 29, shade(0.3))
        disc(-right + 142, -low + 53, 7, shade(0.24))
        disc(-right + 163, -low + 67, 5.5, shade(0.24))
        disc(-right + 148, -low + 76, 4, shade(0.24))
        let pavement = low - 40
        // Far roofs, then near ones, and who is still up
        each(16) { house in
            let x = (house - 8) * 60, top = low * 0.16 - mod(house * 17, 23) * 1.5
            box(x, top, x + 61, pavement, 0, shade(0.05))
        }
        each(9) { house in
            let x = (house - 4.5) * 106, top = low * 0.42 - mod(house * 29, 31) * 1.3
            box(x, top, x + 96, pavement, 0, shade(0.1))
            box(x - 3, top - 5, x + 99, top + 2, 2, shade(0.16))
            if mod(house, 3) == 0 { box(x + 64, top - 24, x + 80, top - 4, 0, shade(0.1)); box(x + 61, top - 28, x + 83, top - 22, 2, shade(0.16)) }
            if mod(house, 3) == 1 { line(x + 24, top - 5, x + 24, top - 36, shade(0.16), 2.4); each(3) { rod in line(x + 12 + rod * 3, top - 34 + rod * 7, x + 36 - rod * 3, top - 34 + rod * 7, shade(0.16), 2.2) } }
            each(8) { window in
                let column = mod(window, 4), row = (window - column) / 4, lit = mod(house * 5 + window * 7, 11), left = x + 10 + column * 21, y = top + 13 + row * 27
                if y + 16 < pavement - 4 { box(left, y, left + 12, y + 16, 2, pick(lit < 2, shade(0.3), pick(lit == 5 && sin(time * 0.5 + house) > 0, fill.faded(0.34), shade(0.05)))) }
            }
        }
        box(-right, pavement, right, low, 0, shade(0.13))
        line(-right, pavement, right, pavement, shade(0.22), 3)
        each(13) { slab in line((slab - 6) * 80, pavement + 2, (slab - 6) * 92, low, ground.faded(0.5), 2) }
        // Two lamps, at the edges
        for side in [-1, 1] as [CGFloat] {
            let x = side * (right - 46), top = pavement - 126
            fill(through(x - side * 26 - 9, top + 9, x - side * 26 + 9, top + 9, x - side * 26 + 42, pavement, x - side * 26 - 42, pavement), fill.faded(0.06))
            line(x, pavement, x, top + 12, shade(0.25), 5)
            trace(from(x, top + 14) { $0.bend(x, top - 3, x - side * 20, top) }, shade(0.25), 5)
            box(x - 7, pavement - 12, x + 7, pavement + 2, 2, shade(0.25))
            fill(from(x - side * 26 - 12, top + 8) { $0.bend(x - side * 26, top - 14, x - side * 26 + 12, top + 8); $0.close() }, shade(0.3))
            oval(x - side * 26 - 7, top + 5, x - side * 26 + 7, top + 12, fill.faded(0.35))
        }
    }

    /// Under the tent, seen from the ring.
    private func circusDecor(_ right: CGFloat, _ low: CGFloat) {
        // The canvas comes together at the top of its pole
        each(5) { fold in
            let left = (fold * 2 - 4.5) / 5, next = left + 1 / 5
            fill(through(left * 46, -low, next * 46, -low, next * right * 1.9, low, left * right * 1.9, low), shade(0.04))
        }
        // Spotlights that look for somebody
        for side in [-1, 1] as [CGFloat] {
            let lean = 60 * sin(time * 0.5 + side), x = side * right * 0.72
            fill(through(x - 7, -low, x + 7, -low, -side * right * 0.16 + lean + 74, low - 34, -side * right * 0.16 + lean - 74, low - 34), ink.faded(0.035))
        }
        // Its edge, and a string of lamps
        let fringe = right / 9
        each(18) { one in
            let x = (one - 9) * fringe
            fill(from(x, -low) { $0.to(x + fringe, -low); $0.to(x + fringe, -low + 20); $0.bend(x + fringe / 2, -low + 42, x, -low + 20); $0.close() }, shade(pick(mod(one, 2) == 0, 0.2, 0.11)))
        }
        let lit = time * 1.6 - mod(time * 1.6, 1)
        each(9) { one in
            let along = (one - 4) / 4, x = along * right * 0.94, y = -low + 74 - 18 * along * along
            if one < 8 {
                let nextX = x + right * 0.235, next = (one - 3) / 4
                trace(from(x, y) { $0.bend((x + nextX) / 2, y + 12, nextX, -low + 74 - 18 * next * next) }, shade(0.14), 2)
            }
            disc(x, y + 4, 4.5, pick(mod(one + lit, 3) == 0, fill.faded(0.4), shade(0.2)))
        }
        // The public, in the dark
        let ring = low - 36
        each(2) { row in
            each(23) { seat in
                let x = (seat - 11) * 44 + row * 22, y = ring - 42 + row * 19 + 1.6 * sin(time * 1.5 + seat * 1.9 + row), colour = shade(0.085 + row * 0.055)
                disc(x, y, 12.5, colour)
                box(x - 18, y + 11, x + 18, ring + 20, 13, colour)
            }
        }
        // The ring and its sand
        box(-right, ring + 8, right, low, 0, shade(0.07))
        box(-right, ring - 4, right, ring + 15, 0, shade(0.2))
        each(23) { one in let x = (one - 11) * 44; fill(through(x - 9, ring + 5.5, x, ring - 1, x + 9, ring + 5.5, x, ring + 12), shade(0.32)) }
    }

    /// The land of the penguins: their mountains, and the igloo they come from.
    private func iceDecor(_ right: CGFloat, _ low: CGFloat) {
        stars(24, right, -low + 10, low * 0.05)
        // A light of the north
        each(3) { veil in
            let y = -low + 46 + veil * 13, sway = 9 * sin(time * 0.4 + veil), end = right * (0.9 - veil * 0.14)
            fill(from(-end, y) {
                $0.curve(-end * 0.4, y - 34 + sway, end * 0.2, y + 44 - sway, end, y - 8)
                $0.curve(end * 0.3, y + 6 - sway, -end * 0.3, y - 84 + sway, -end, y)
                $0.close()
            }, fill.faded(0.07))
        }
        let shore = low * 0.5
        each(6) { one in
            let x = (one - 2.5) * right * 0.37 + 20 * sin(one * 4), tall = 62 + mod(one * 23, 37), half = 74 + mod(one * 13, 29)
            fill(through(x - half, shore, x - half * 0.16, shore - tall, x + half * 0.14, shore - tall * 0.84, x + half, shore), shade(0.09))
            fill(through(x - half * 0.16, shore - tall, x + half * 0.14, shore - tall * 0.84, x + half * 0.42, shore - tall * 0.56, x + half * 0.12, shore - tall * 0.5, x - half * 0.08, shore - tall * 0.62, x - half * 0.48, shore - tall * 0.58), shade(0.19))
        }
        box(-right, shore, right, low, 0, shade(0.12))
        // The igloo
        at(right * 0.66, shore + 5, wide: 1.2, high: 1.2) {
            fill(from(-46, 0) { $0.curve(-46, -58, 46, -58, 46, 0); $0.close() }, shade(0.25))
            line(-42, -15, 42, -15, shade(0.12), 2.4)
            line(-31, -29, 31, -29, shade(0.12), 2.4)
            for (x, y) in [(-22, -42), (6, -42), (-30, -29), (-8, -29), (16, -29), (-34, -15), (30, -15)] as [(CGFloat, CGFloat)] { line(x, y, x, y + 13, shade(0.12), 2.4) }
            fill(from(-19, 0) { $0.curve(-19, -31, 19, -31, 19, 0); $0.close() }, shade(0.31))
            fill(from(-11, 0) { $0.curve(-11, -21, 11, -21, 11, 0); $0.close() }, ground)
        }
        // Snow heaps up, and what skates left
        each(9) { one in oval((one - 4) * right * 0.26 - 52, low - 15 - 5 * mod(one, 3), (one - 4) * right * 0.26 + 52, low + 20, shade(0.2)) }
        each(7) { one in let x = (one - 3) * right * 0.3 + 15 * sin(one * 5), y = shore + 20 + mod(one * 0.618, 1) * (low - shore - 48); line(x, y, x + 24, y - 5, shade(0.2), 2.6) }
        // A fishing hole
        oval(-right * 0.56 - 34, shore + 20, -right * 0.56 + 34, shore + 42, shade(0.26))
        oval(-right * 0.56 - 27, shore + 24, -right * 0.56 + 27, shore + 39, ground)
        each(20) { flake in
            let y = -low + mod(flake * 0.7549 * low * 2 + time * (9 + mod(flake, 3) * 4), low * 2), x = (mod(flake * 0.5698, 1) * 2 - 1) * right + 9 * sin(time * 0.7 + flake)
            disc(x, y, 1.5 + mod(flake, 3) * 0.5, shade(0.27))
        }
    }

    /// Where the game sleeps: its lamp, its bed, and the night at the window.
    private func bedroomDecor(_ right: CGFloat, _ low: CGFloat) {
        let floor = low - 46
        each(23) { stripe in box((stripe - 11) * 44 - 9, -low, (stripe - 11) * 44 + 9, floor, 0, shade(0.028)) }
        // The window, its curtains, and a moon
        let paneX = -right * 0.56, paneY = -low + 84
        box(paneX - 56, paneY - 52, paneX + 56, paneY + 50, 4, shade(0.2))
        box(paneX - 49, paneY - 45, paneX + 49, paneY + 43, 2, ground)
        disc(paneX + 22, paneY - 18, 15, shade(0.34))
        disc(paneX + 29, paneY - 23, 12.5, ground)
        each(7) { star in disc(paneX - 42 + mod(star * 0.5698 + 0.1, 1) * 56, paneY - 38 + mod(star * 0.7549, 1) * 72, 1.5, shade(0.32 + 0.12 * sin(time * 1.4 + star * 2))) }
        line(paneX, paneY - 45, paneX, paneY + 43, shade(0.2), 4)
        line(paneX - 49, paneY, paneX + 49, paneY, shade(0.2), 4)
        for side in [-1, 1] as [CGFloat] {
            fill(from(paneX + side * 76, paneY - 58) { $0.to(paneX + side * 20, paneY - 58); $0.bend(paneX + side * 34, paneY - 8, paneX + side * 62, paneY + 14); $0.bend(paneX + side * 52, paneY + 36, paneX + side * 56, paneY + 60); $0.to(paneX + side * 80, paneY + 60); $0.close() }, shade(0.13))
        }
        line(paneX - 84, paneY - 59, paneX + 84, paneY - 59, shade(0.25), 4)
        // A picture of a bar, on the other side
        let frameX = right * 0.6
        frame(frameX - 42, -low + 44, frameX + 42, -low + 96, 4, shade(0.2), 5)
        box(frameX - 27, -low + 65, frameX + 27, -low + 75, 5, shade(0.11))
        box(frameX - 27, -low + 65, frameX + 9, -low + 75, 5, shade(0.28))
        // The floor, its skirting, and a rug
        box(-right, floor, right, low, 0, shade(0.07))
        box(-right, floor - 9, right, floor, 0, shade(0.13))
        each(12) { board in line((board - 5.5) * 78, floor + 2, (board - 5.5) * 92, low, shade(0.12), 2) }
        oval(-right * 0.42, floor + 11, right * 0.14, low - 6, shade(0.17))
        oval(-right * 0.37, floor + 15, right * 0.09, low - 10, shade(0.11))
        // The night table, and its lamp
        let tableX = -right + 62
        fill(through(tableX - 20, floor - 92, tableX + 20, floor - 92, tableX + 44, floor - 146, tableX - 44, floor - 146), fill.faded(0.06))
        fill(through(tableX - 30, floor - 66, tableX + 30, floor - 66, tableX + 62, floor + 4, tableX - 62, floor + 4), fill.faded(0.07))
        line(tableX, floor - 66, tableX, floor - 48, shade(0.3), 4)
        line(tableX - 11, floor - 46, tableX + 11, floor - 46, shade(0.3), 5)
        fill(through(tableX - 18, floor - 94, tableX + 18, floor - 94, tableX + 28, floor - 64, tableX - 28, floor - 64), fill.faded(0.3))
        box(tableX - 36, floor - 43, tableX + 36, floor - 36, 3, shade(0.24))
        box(tableX - 30, floor - 35, tableX + 30, floor - 10, 3, shade(0.17))
        disc(tableX, floor - 23, 3, shade(0.3))
        for side in [-1, 1] as [CGFloat] { line(tableX + side * 25, floor - 10, tableX + side * 25, floor + 4, shade(0.17), 5) }
        // The bed, made for the night
        let head = right - 20, foot = right - 232
        box(head - 11, floor - 92, head + 3, floor + 10, 6, shade(0.24))
        box(foot, floor - 50, foot + 12, floor + 10, 6, shade(0.24))
        box(foot + 6, floor - 18, head - 4, floor - 4, 0, shade(0.18))
        box(head - 66, floor - 52, head - 10, floor - 28, 12, shade(0.32))
        let quilt = from(foot + 10, floor - 12) {
            $0.to(foot + 10, floor - 34)
            $0.curve(foot + 40, floor - 47, foot + 100, floor - 36, head - 72, floor - 40)
            $0.bend(head - 56, floor - 39, head - 56, floor - 12)
            $0.close()
        }
        fill(quilt, shade(0.15))
        each(4) { seam in line(foot + 38 + seam * 30, floor - 37, foot + 36 + seam * 30, floor - 14, ground.faded(0.4), 2) }
        line(head - 68, floor - 38, head - 64, floor - 14, shade(0.28), 9)
    }
}
