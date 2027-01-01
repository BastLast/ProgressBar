import UIKit

/// Ice creams melt in the sun: the bar of `HiddenBar` is the front of the awning that should be over them, and is rolled
/// up above the screen.
final class IceAwning: Chalk {
    /// Where the front of the awning is; above the screen, only its fringe is seen.
    var edge: CGFloat = -200

    /// From 1 to 0 once the place of the bar was pulled instead of the awning.
    var tug: CGFloat = 0

    /// From 0 to 1, how hard the wind blows; less than that, it is about to.
    var wind: CGFloat = 0
    private var melt: CGFloat = 0
    private var drips = floats(3, 0)
    private var gust: CGFloat = 0

    private var stall: CGFloat { low - 56 }
    private var shadow: CGFloat { within((edge - top) / max(1, -top), 0, 1) }

    override func live(_ seconds: CGFloat) {
        tug = max(0, tug - seconds * 1.2)
        gust += seconds * (0.3 + wind * 2.6)
        melt = within(melt + seconds * pick(shadow > 0.7, -0.9, 0.05), 0, 1)
        for cone in 0..<3 {
            drips[cone] = mod(drips[cone] + seconds * pick(shadow > 0.7 || calm, 0, 0.55 + f(cone) * 0.13), 1)
        }
    }

    override func picture() {
        sun()
        stallPosts()
        for cone in 0..<3 {
            iceCream((f(cone) - 1) * 118, cone)
        }
        counter()
        blowing()
        awning()
    }

    /// Right above them, without mercy.
    private func sun() {
        let x = reach * 0.66
        let y = top + 62
        if shadow > 0.9 {
            return
        }
        for beam in 0..<3 {
            let to = (f(beam) - 1) * 118
            paint(start(x - 14, y + 20) {
                $0.to(to - 46, stall)
                $0.to(to + 46, stall)
                $0.to(x + 14, y + 20)
                $0.close()
            }, faded(fill, 0.07 + wave(0.3, f(beam)) * 0.015))
        }
        circle(x, y, 30, fill)
        for ray in 0..<12 {
            at(x, y, f(ray) * 30 + pick(calm, 0, time * 14)) { line(0, -40, 0, -52 - wave(0.8, f(ray)) * 3, fill, 5) }
        }
    }

    /// What the awning comes down along, to the place of the bar.
    private func stallPosts() {
        for side in both {
            line(side * (reach + 8), 2, side * (reach + 8), low, shade(0.4), 7)
        }
        if edge > -6 {
            return
        }
        let sway = sin(tug * 26) * tug * 7
        for dash in 0..<26 {
            let x = -reach + 8 + f(dash) * (reach * 2 - 16) / 25
            let y = sway * sin(f(dash) * 0.7)
            line(x - 5, -8 + y, x + 5, -8 + y, shade(0.5), 2.4)
            line(x - 5, 8 + y, x + 5, 8 + y, shade(0.5), 2.4)
        }
        for side in both {
            for dash in 0..<12 {
                let y = -14 - f(dash) * 15
                if y > max(top, edge + 20) {
                    line(side * (reach + 8), y, side * (reach + 8), y - 7, shade(0.34), 3)
                }
            }
        }
    }

    private func counter() {
        box(-reach - 22, stall, reach + 22, stall + 13, 5, shade(0.62))
        let wide = (reach * 2 + 24) / 14
        for stripe in 0..<14 {
            box(-reach - 12 + f(stripe) * wide, stall + 13, -reach - 12 + f(stripe + 1) * wide, low + 4, 0, tint(stripe % 2 == 0, shade(0.3), shade(0.18)))
        }
    }

    /// One scoop, two, then one: they sink into their cones, and drip on the counter.
    private func iceCream(_ x: CGFloat, _ which: Int) {
        let soft = ease(melt)
        let base = stall - 54
        let colour = tint(which == 1, fill, tint(which == 0, ink, shade(0.74)))
        if melt > 0.05 {
            oval(x, stall, 14 + 30 * soft, 4 + 3 * soft, colour)
        }
        // The stand, then the cone in it
        line(x - 30, stall - 22, x + 30, stall - 22, shade(0.45), 5)
        line(x - 27, stall - 22, x - 27, stall, shade(0.45), 5)
        line(x + 27, stall - 22, x + 27, stall, shade(0.45), 5)
        part(start(x - 21, base) {
            $0.to(x + 21, base)
            $0.to(x, stall - 4)
            $0.close()
        }, shade(0.5), 3)
        for cross in 0..<2 {
            line(x - 13 + f(cross) * 12, base + 3, x + 1 + f(cross) * 5, base + 30 - f(cross) * 10, shade(0.3), 2.4)
            line(x + 13 - f(cross) * 12, base + 3, x - 1 - f(cross) * 5, base + 30 - f(cross) * 10, shade(0.3), 2.4)
        }
        let scoops = pick(which == 1, 2, 1)
        for scoop in 0..<whole(scoops) {
            let y = base - 11 - f(scoop) * 24 + soft * (6 + f(scoop) * 10)
            part(disc(x + soft * f(scoop) * 5, y, 23 - f(scoop) * 4 + soft * 5, 21 - f(scoop) * 3 - soft * 7), colour, 3)
            arc(x - 2, y, 14 - f(scoop) * 2, 190, 60, tint(which == 1, onFill, ground), 2.6)
        }
        for run in 0..<3 {
            let long = (7 + f(run * 7 % 5) * 3) * (0.5 + soft * 1.6)
            line(x - 15 + f(run) * 15, base - 2, x - 15 + f(run) * 15, base + long, colour, 8)
        }
        let way = drips[which]
        if way > 0.3 && shadow < 0.7 {
            circle(x + 15, base + 8 + (stall - base - 8) * way * way, 4.4, colour)
        }
    }

    /// What blows is seen before it blows hard.
    private func blowing() {
        if wind < 0.02 {
            return
        }
        for streak in 0..<7 {
            let x = mod(gust * 330 + f(streak) * 167, right * 2 + 200) - right - 100
            let y = top + 40 + f(streak * 53 % 100) / 100 * (stall - top - 70)
            trace(start(x - 70, y) { $0.curve(x - 30, y - 9, x + 10, y + 9, x + 50, y) }, faded(ink, 0.3 + 0.5 * wind), 3.4)
        }
    }

    /// Striped, with its fringe below the bar: that is all one sees of it while it is up.
    private func awning() {
        let stripes = 12
        let wide = (reach * 2 + 28) / f(stripes)
        let flaps = 2.4 + wind * 11
        let peep = pick(edge < top, top - 4 + 3 * wave(0.5), edge)
        for stripe in 0..<stripes {
            let x = -reach - 14 + f(stripe) * wide
            let colour = tint(stripe % 2 == 0, fill, shade(0.34))
            if edge > top {
                box(x, top - 4, x + wide, edge, 0, colour)
            }
            let hem = peep + 20 + sin(time * (3 + wind * 16) + f(stripe) * 0.9) * pick(calm, 0, flaps)
            part(start(x, peep - 2) {
                $0.to(x + wide, peep - 2)
                $0.to(x + wide, hem - 6)
                $0.curve(x + wide, hem + 9, x, hem + 9, x, hem - 6)
                $0.close()
            }, colour, 1.5)
        }
        if edge > top {
            box(-reach - 14, edge - 11, reach + 14, edge + 11, 11, ground)
        }
    }
}
