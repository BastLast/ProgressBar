import UIKit

/// What the bubble wrap of `BubbleWrap` was wrapped around: a dog as long as a bar. Each burst bubble opens a window on
/// it; once it is free it stands up, and points its nose at the bubble that is left.
final class SausageDog: Chalk {
    /// How much air is in each bubble, from 1 to 0, and what is left of its last jolt.
    var air = floats(19, 1)
    var jolts = floats(19, 0)

    /// Where the last finger landed, for it to look at.
    var finger: CGFloat = 0
    var isFree = false
    var isHappy = false

    /// Seconds since it is free, and since it was given its last bubble.
    private var free: CGFloat = 0
    private var happy: CGFloat = 0
    private var fright: CGFloat = 0
    private var shown: CGFloat = 0

    func placeX(_ index: Int) -> CGFloat { pick(index < 10, (f(index) - 4.5) * pitch, (f(index) - 14) * pitch) }
    func placeY(_ index: Int) -> CGFloat { pick(index < 10, firstRow, secondRow) }

    func burst(_ index: Int) {
        air[index] = 0
        jolts[index] = 1
        fright = 1
        for drop in 0..<7 {
            let turn = f(drop) * 0.9 + f(index)
            bit(placeX(index), placeY(index), sin(turn + pi / 2) * 130, sin(turn) * 130, 0.3, 3)
        }
    }

    override func live(_ seconds: CGFloat) {
        for index in 0..<19 {
            jolts[index] = max(0, jolts[index] - seconds * 4)
        }
        fright = near(fright, 0, 5, seconds)
        var flat: CGFloat = 0
        for index in 0..<19 {
            flat += 1 - air[index]
        }
        shown = near(shown, flat / 19, 6, seconds)
        free = pick(isFree, free + seconds, 0)
        happy = pick(isHappy, happy + seconds, 0)
    }

    override func picture() {
        let fallen = within(free / 0.7, 0, 1)
        box(-250 - ease(free * 2) * 20, 160, 290, 167, 4, shade(0.14))
        dog()
        if fallen < 1 {
            at(0, fallen * fallen * 150, fallen * 6) { wrap(1 - fallen) }
        }
        for drop in bits {
            circle(drop.x, drop.y, drop.size * (1 - drop.gone), ink)
        }
    }

    private func wrap(_ seen: CGFloat) {
        let left = -sheet
        let above = firstRow - 37
        let below = secondRow + 37
        var holes = [UIBezierPath]()
        for index in 0..<19 {
            if air[index] < 0.5 {
                holes.append(disc(placeX(index), placeY(index), 27, 27))
            }
        }
        around(left, above, sheet, below, holes) {
            box(left, above, sheet, below, 16, faded(ground, 0.66 * seen))
            box(left, above, sheet, below, 16, faded(ink, 0.13 * seen))
        }
        trace(round(left, above, sheet, below, 16), faded(ink, 0.3 * seen), 2)
        for index in 0..<19 {
            bubble(placeX(index), placeY(index), air[index], jolts[index], seen)
        }
    }

    private func bubble(_ x: CGFloat, _ y: CGFloat, _ full: CGFloat, _ jolt: CGFloat, _ seen: CGFloat) {
        if full < 0.98 {
            // What is left of the plastic
            ring(x, y, 26, faded(ink, 0.34 * seen), 2)
            arc(x, y, 21, 20, 60, faded(ink, 0.3 * seen), 2)
            arc(x, y, 20, 190, 40, faded(ink, 0.3 * seen), 2)
        }
        if jolt > 0 && full < 0.5 {
            ring(x, y, 28 * (1.5 - jolt * 0.5), faded(ink, jolt * seen), 3)
        }
        if full < 0.05 {
            return
        }
        // Taut, and ready to burst
        let size = 28 * full * (1 + sin(jolt * 9) * jolt * 0.08 + wave(0.4, x / 90 + y) * 0.015)
        circle(x, y, size, faded(ground, 0.5 * seen))
        circle(x, y, size, faded(fill, 0.34 * seen))
        ring(x, y, size, faded(fill, seen), 3)
        arc(x, y, size * 0.68, 30, 70, faded(fill, 0.7 * seen), 3.4)
        // A light goes over them all
        let glint = 0.55 + 0.45 * wave(0.35, -x / 110)
        arc(x, y, size * 0.64, 188, 62, faded(ink, (0.35 + 0.65 * glint) * seen), 4.6)
        circle(x - size * 0.02, y - size * 0.64, 2.3, faded(ink, (0.35 + 0.65 * glint) * seen))
    }

    private func dog() {
        let coat = shade(0.68)
        let dark = shade(0.42)
        let up = ease((free - 0.25) * 3)
        // It shakes itself once free, then barks at the number now and then
        let shakes = pick(free > 0.3 && free < 0.9, sin(free * 60) * 3, 0)
        let bark = pick(free > 1.2 && !isHappy, max(0, sin(free * 3) - 0.8) * 5, 0)
        let leap = pick(isHappy, abs(sin(happy * 9)) * 26, bark * 7)
        let rise = up * 20 + leap
        at(shakes, -rise, shakes * 0.25) {
            let wag = sin(time * (5 + 13 * shown)) * (2 + 13 * shown)
            limb(start(-240, 96) { $0.bend(-286, 92, -304 + wag * 0.3, 54 + wag) }, coat, 11)
            for leg in [-222, 134] as [CGFloat] {
                limb(start(leg + 26, 120) { $0.to(leg + 28, 158 + up * 20) }, dark, 15)
                limb(start(leg, 120) { $0.to(leg - 2, 158 + up * 20) }, coat, 16)
                oval(leg + 3, 160 + up * 20, 12, 6, coat)
            }
            part(start(-252, 98) {
                $0.curve(-252, 70, -222, 76, -190, 76)
                $0.bend(-20, 70 + wave(0.35) * 2, 150, 74)
                $0.curve(192, 72, 210, 92, 202, 114)
                $0.curve(196, 136, 168, 138, 140, 136)
                $0.bend(-30, 140, -210, 136)
                $0.curve(-244, 136, -254, 118, -252, 98)
                $0.close()
            }, coat)
            // The saddle of its back
            paint(start(-200, 76) {
                $0.bend(-20, 70 + wave(0.35) * 2, 132, 74)
                $0.bend(110, 102, 20, 98)
                $0.bend(-150, 104, -200, 76)
                $0.close()
            }, dark)
            limb(start(176, 100) { $0.bend(200, 96, 226, 88 - up * 26) }, coat, 34, 0)
            line(190, 78 - up * 6, 206, 116 - up * 8, ground, 15)
            line(190, 78 - up * 6, 206, 116 - up * 8, fill, 9)
            circle(206, 124 - up * 8, 6, fill)
            // Free, its nose goes to the number
            let faces = pick(free > 0.9, -1, 1)
            let squeezed = within(abs(free - 0.9) * 8, 0.25, 1)
            let lifted = pick(free > 0.9, 30 + bark * 6, up * -8 - fright * 5)
            at(226, 88 - up * 30, lifted, faces * squeezed) { head(coat, dark) }
            if bark > 0.2 {
                for ring in 0..<3 {
                    arc(150, 26, 14 + f(ring) * 9, 190, 60, faded(ink, bark * (1 - f(ring) * 0.25)), 3.5)
                }
            }
        }
    }

    /// It looks to the right, from its neck.
    private func head(_ coat: Ink, _ dark: Ink) {
        part(start(2, -24) {
            $0.curve(34, -26, 40, -12, 74, -6)
            $0.curve(92, -2, 92, 18, 76, 20)
            $0.curve(46, 26, 16, 30, 0, 22)
            $0.curve(-20, 14, -20, -22, 2, -24)
            $0.close()
        }, coat)
        trace(start(80, 12) { $0.bend(58, 18, 44, 12) }, ground, 2.6)
        circle(84, 1, 7.5, ground)
        circle(82, -2, 2, ink)
        // Its eye follows the finger
        let look = within((finger - 226) / 90, -1, 1) * 2
        let isShut = mod(time, 3.7) < 0.13 || isHappy
        if isShut {
            arc(30, -6, 6, 200, 140, ground, 3)
        } else {
            circle(30, -7, 6.5 + fright * 1.5, ink)
            circle(30 + look, -7, 3.6, ground)
        }
        at(0, -12, fright * 24 + wave(0.3) * 4) {
            part(start(8, -10) {
                $0.curve(-16, -12, -28, 18, -20, 42)
                $0.curve(-10, 58, 8, 46, 10, 26)
                $0.curve(12, 10, 18, 2, 8, -10)
                $0.close()
            }, dark, 3)
        }
    }

    let pitch: CGFloat = 66
    let firstRow: CGFloat = 72
    let secondRow: CGFloat = 138
    let sheet: CGFloat = 340
}
