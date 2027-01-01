import UIKit

/// The door of `KnockKnock`, on a step that is the bar, and who knocks from the other side: eyes in the letterbox, feet
/// under it, and a penguin with its suitcase once it is open.
final class DoorGuest: Chalk {
    /// The floor, from the middle of a bar.
    var floor: CGFloat = 0
    var isOpen = false
    private var jolt: CGFloat = 0
    private var inside: CGFloat = 0
    private var turn: CGFloat = 0
    private var call: CGFloat = 0
    private var open: CGFloat = 0
    private var peek: CGFloat = 0

    /// The guest knocks, or the player does.
    func knock(_ isGuest: Bool) {
        jolt = 1
        inside = pick(isGuest, 1, 0)
        peek = pick(isGuest, peek, 1)
        for speck in 0..<5 {
            let side = f(speck - 2) * 24
            bit(side, top + 30, side * 0.6, 50, 0.6, 2.6)
        }
    }

    /// The screen was tapped: the handle moves for nothing, and the edges tell to knock from behind.
    func tap() {
        turn = 1
        call = 1
    }

    /// The middle of the plate the number is on.
    func plateY() -> CGFloat { top + 24 + (floor - top - 24) * 0.36 }

    func shift() -> CGFloat { sin(jolt * 9) * jolt * 6 }

    override func live(_ seconds: CGFloat) {
        jolt = max(0, jolt - seconds / 0.22)
        turn = max(0, turn - seconds / 0.5)
        call = max(0, call - seconds / 1.2)
        peek = near(peek, pick(mod(time, 5) > 3.4, 1, 0), pick(peek > 0.5, 1.2, 6), seconds)
        open = pick(isOpen, min(1, open + seconds * 4), 0)
    }

    override func picture() {
        let above = top + 24
        let tall = floor - above
        let half = tall * 0.3
        // The wall, and the lamp over the street
        for row in 0..<5 {
            let y = above + 10 + f(row) * tall / 5
            for side in both {
                let x = side * (half + 62 + f(row % 2) * 34 + f(row * 37 % 5) * 22)
                box(x - 17, y, x + 17, y + 13, 3, shade(0.1))
            }
        }
        part(round(-half - 15, above - 15, half + 15, floor, 12), shade(0.3))
        box(-half - 3, above - 3, half + 3, floor, 5, tint(isOpen, fill, ground))
        if isOpen {
            clip(round(-half - 3, above - 3, half + 3, floor, 5)) {
                at(0, floor - abs(sin(open * 9)) * 7, sin(open * 9) * 4, tall / 190, tall / 190) { guest() }
            }
        }
        // It turns on its hinges, which are on the left
        at(-half + shift(), 0, 0, 1 - 0.84 * ease(open), 1) { door(above, half, tall) }
        if !isOpen {
            under(half)
        }
        box(-half - 30, floor - 1, half + 30, floor + 5, 2, shade(0.55))
        for speck in bits {
            circle(speck.x, speck.y, speck.size, faded(ink, 0.7 * (1 - speck.gone)))
        }
        if call > 0 {
            edges()
        }
    }

    private func door(_ above: CGFloat, _ half: CGFloat, _ tall: CGFloat) {
        let wide = half * 2
        let wood = shade(0.24)
        box(0, above, wide, floor - 5, 4, wood)
        for plank in 1..<4 {
            let x = wide * f(plank) / 4
            line(x, above + 3, x, floor - 9, shade(0.15), 3)
        }
        for hinge in 0..<2 {
            let y = above + tall * (0.12 + 0.68 * f(hinge))
            paint(start(-3, y - 6) {
                $0.to(wide * 0.6, y - 3)
                $0.bend(wide * 0.7, y, wide * 0.6, y + 3)
                $0.to(-3, y + 6)
                $0.close()
            }, shade(0.46))
            circle(7, y, 2.4, ground)
            circle(wide * 0.45, y, 2, ground)
        }
        // The plate the number is on
        part(round(wide * 0.13, above + tall * 0.2, wide * 0.87, above + tall * 0.52, 7), ground, 0)
        trace(round(wide * 0.13, above + tall * 0.2, wide * 0.87, above + tall * 0.52, 7), shade(0.5), 2.6)
        letterbox(wide * 0.5, above + tall * 0.65, half * 0.52)
        let knobY = above + tall * 0.62
        at(wide - 13, knobY, sin(turn * 12) * turn * 28) {
            part(round(-5, -11, 7, 14, 5), shade(0.5), 2)
            limb(start(0, 0) { $0.bend(-9, -1, -18, 2) }, fill, 6.5, 2)
            circle(0, 0, 5, fill)
        }
    }

    /// Somebody looks out of it.
    private func letterbox(_ x: CGFloat, _ y: CGFloat, _ half: CGFloat) {
        box(x - half - 3, y - 10, x + half + 3, y + 10, 5, shade(0.5))
        box(x - half, y - 7, x + half, y + 7, 3, ground)
        let seen = ease(peek)
        if seen > 0.05 {
            clip(round(x - half, y - 7, x + half, y + 7, 3)) {
                let look = wave(0.35) * 3
                for side in both {
                    circle(x + side * 9, y + 11 * (1 - seen), 7, ink)
                    circle(x + side * 9 + look, y + 11 * (1 - seen), 3, ground)
                }
            }
        }
        // Its flap is lifted from behind
        box(x - half, y - 7 - 5 * seen, x + half, y + 7 - 13 * seen, 3, shade(0.62))
    }

    /// Light, and two feet that cannot wait.
    private func under(_ half: CGFloat) {
        box(-half + 3, floor - 6, half - 3, floor - 1, 0, fill)
        for side in both {
            let taps = max(0, wave(0.9, side)) * 3 + inside * jolt * 3
            box(side * 13 - 9 + wave(0.2) * 5, floor - 6, side * 13 + 9 + wave(0.2) * 5, floor - 1 - taps, 1, ground)
        }
    }

    /// From its feet.
    private func guest() {
        for side in both {
            oval(side * 15, -5, 15, 6, shade(0.6))
        }
        part(start(-36, -8) {
            $0.curve(-46, -70, -34, -122, 0, -122)
            $0.curve(34, -122, 46, -70, 36, -8)
            $0.bend(0, 4, -36, -8)
            $0.close()
        }, shade(0.2), 3)
        paint(start(-24, -10) {
            $0.curve(-32, -60, -30, -84, -17, -100)
            $0.curve(-8, -104, 0, -98, 0, -92)
            $0.curve(0, -98, 8, -104, 17, -100)
            $0.curve(30, -84, 32, -60, 24, -10)
            $0.bend(0, -2, -24, -10)
            $0.close()
        }, ink)
        for side in both {
            circle(side * 10, -86, 3.6, ground)
        }
        paint(start(-8, -80) {
            $0.to(8, -80)
            $0.bend(4, -69, 0, -67)
            $0.bend(-4, -69, -8, -80)
            $0.close()
        }, shade(0.5))
        limb(start(-34, -78) { $0.bend(-52, -96, -50, -112 + sin(open * 20) * 8) }, shade(0.2), 11, 3)
        limb(start(34, -76) { $0.bend(50, -58, 46, -42) }, shade(0.2), 11, 3)
        part(round(28, -36, 68, -6, 5), shade(0.5), 3)
        trace(round(40, -43, 56, -33, 4), shade(0.5), 3.5)
        line(30, -21, 66, -21, ground, 2.4)
    }

    /// Small strokes all around the screen: it comes from behind it.
    private func edges() {
        let long = 10 + 8 * abs(sin(call * 9))
        let seen = faded(ink, call)
        for step in 1..<10 {
            let x = -right + right * 2 * f(step) / 10
            line(x, top + 8, x, top + 8 + long, seen, 4)
            line(x, low - 8, x, low - 8 - long, seen, 4)
        }
        for step in 1..<5 {
            let y = top + (low - top) * f(step) / 5
            line(-right + 8, y, -right + 8 + long, y, seen, 4)
            line(right - 8, y, right - 8 - long, y, seen, 4)
        }
    }
}
