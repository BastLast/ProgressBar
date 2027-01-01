import UIKit

/// The bar of `BothButtons` is the cradle of a window cleaner, hung from a rope at each end. Pulled by one only, it leans
/// and sends them sliding; pulled by both, it goes up, and the windows behind go by, clean.
final class WindowCradle: Chalk {
    /// How high it is, from 0 to 1, as is drawn; and how far it leans, in degrees, its right end the lower.
    var high: CGFloat = 0
    var lean: CGFloat = 0

    /// Where the buttons are, on each side, and whether each is held.
    var keyX: CGFloat = 260
    var keyY: CGFloat = 105
    var isLeft = false
    var isRight = false
    private var shown: CGFloat = 0

    /// How far it leans as it is drawn.
    var leaning: CGFloat = 0
    private var place: CGFloat = -0.34
    private var wipe: CGFloat = 0
    private var turned = floats(2, 0)

    /// How high the whole house is.
    private let climb: CGFloat = 640
    private let floorHigh: CGFloat = 128

    override func live(_ seconds: CGFloat) {
        shown = near(shown, high, 12, seconds)
        leaning = near(leaning, lean, 9, seconds)
        // Downhill, until the rail stops them
        place = near(place, pick(abs(leaning) < 1.5, -0.34, pick(leaning > 0, 0.86, -0.86)), 3.4, seconds)
        let works = abs(leaning) < 1.5
        wipe += seconds * pick(works && !calm, 5, 0)
        if isLeft {
            turned[0] += seconds * 260
        }
        if isRight {
            turned[1] += seconds * 260
        }
    }

    override func picture() {
        house()
        ropes()
        at(0, 0, leaning) { cradle() }
    }

    private func house() {
        let down = shown * climb
        let roof = -climb - 74 + down
        // The sky, then the wall under its roof
        if roof > top {
            for star in 0..<16 {
                let x = -right + f(star * 137 % 100) / 50 * right
                circle(x, top + f(star * 61 % 100) / 100 * 100, 1.6 + f(star % 3) * 0.5, faded(ink, 0.5 + wave(0.3, f(star)) * 0.2))
            }
        }
        box(-reach - 26, max(top - 4, roof), reach + 26, low + 4, 0, shade(0.085))
        box(-reach - 36, roof - 12, reach + 36, roof, 3, shade(0.3))
        let columns = 6
        let wide = (reach * 2 + 20) / f(columns)
        for floor in 0..<6 {
            let y = -climb + down + f(floor) * floorHigh
            if y > top - 80 && y < low + 80 {
                for column in 0..<columns {
                    pane(-reach - 10 + wide * (f(column) + 0.5), y, wide * 0.3, floor * columns + column)
                }
            }
        }
        // The pavement, where it starts
        let street = low - 20 + down
        if street < low + 4 {
            box(-right - 4, street, right + 4, low + 4, 0, shade(0.2))
        }
    }

    /// Those under the cradle have been cleaned, and shine.
    private func pane(_ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ number: Int) {
        let isClean = y > 10 && shown > 0.02
        let isLit = number * 7 % 11 < 3
        box(x - wide, y - 32, x + wide, y + 32, 5, tint(isLit, faded(fill, 0.34), shade(0.17)))
        line(x - wide - 5, y + 36, x + wide + 5, y + 36, shade(0.26), 5)
        line(x, y - 30, x, y + 30, shade(0.085), 4)
        if number % 4 == 1 {
            // Somebody has a plant
            box(x + 8, y + 18, x + 22, y + 33, 3, shade(0.3))
            for leaf in 0..<3 {
                line(x + 15, y + 18, x + 7 + f(leaf) * 8, y + 3 - f(leaf % 2) * 6, shade(0.3), 4)
            }
        }
        if isClean {
            line(x - wide + 8, y - 8, x - wide + 22, y - 24, shade(0.62), 4)
            line(x - wide + 10, y + 6, x - wide + 32, y - 20, shade(0.62), 2.4)
        } else {
            for spot in 0..<3 {
                circle(x - wide + 11 + f(spot) * 11, y - 16 + f((spot + number) % 3) * 13, 4.4, shade(0.24))
            }
        }
    }

    /// From each end up to a pulley, and back down to a winch, which is a button.
    private func ropes() {
        for side in both {
            let isHeld = pick(side < 0, pick(isLeft, 1, 0), pick(isRight, 1, 0)) > 0
            let colour = tint(isHeld, ink, shade(0.5))
            let end = side * (reach - 6)
            let fall = side * leaning * reach * pi / 180
            line(end, top - 4, end, fall - 40, colour, 4)
            line(side * (keyX + 30), top - 4, side * (keyX + 30), keyY, colour, 4)
            // The winch turns behind its button
            at(side * keyX, keyY, turned[whole(pick(side < 0, 0, 1))]) {
                circle(0, 0, 46, shade(0.3))
                for tooth in 0..<8 {
                    at(0, 0, f(tooth) * 45) { box(-7, -54, 7, -40, 3, shade(0.3)) }
                }
            }
        }
    }

    private func cradle() {
        box(-reach - 5, -13, reach + 5, 13, 13, shade(0.5))
        // The rail, left open where the number is
        for side in both {
            line(side * (reach - 6), 0, side * (reach - 6), -42, shade(0.6), 5)
            line(side * (reach - 6), -40, side * 78, -40, shade(0.45), 4)
            line(side * 78, -40, side * 78, -6, shade(0.45), 4)
        }
        let x = place * reach
        bucket(x - 48)
        at(x, -9, -leaning * 0.6) { cleaner() }
    }

    private func bucket(_ x: CGFloat) {
        part(start(x - 13, -31) {
            $0.to(x + 13, -31)
            $0.to(x + 9, -9)
            $0.to(x - 9, -9)
            $0.close()
        }, shade(0.66), 3)
        arc(x, -31, 12, 180, 180, shade(0.5), 2.6)
        circle(x - 5, -33, 5, ink)
        circle(x + 4, -34, 6, ink)
    }

    /// They wipe as long as it is level, and hold on when it is not.
    private func cleaner() {
        let isAfraid = abs(leaning) > 1.5
        let hand = pick(isAfraid, 34, 30 + sin(wipe) * 9)
        let height = pick(isAfraid, -96 - abs(wave(3)) * 6, -92 + cos(wipe * 2) * 5)
        for leg in both {
            limb(start(leg * 6, -30) { $0.to(leg * pick(isAfraid, 13, 7), -4) }, shade(0.5), 10, 3)
        }
        part(round(-15, -66, 15, -24, 12), fill, 3)
        limb(start(-10, -56) { $0.bend(-24, -50, pick(isAfraid, -34, -17), pick(isAfraid, -90, -32)) }, fill, 9, 3)
        limb(start(10, -56) { $0.bend(26, -60, hand, height + 8) }, fill, 9, 3)
        // What they wipe with
        line(hand, height + 8, hand, height - 2, shade(0.6), 4)
        line(hand - 11, height - 4, hand + 11, height - 4, ink, 6)
        circle(0, -78, 15, ground)
        circle(0, -78, 12.5, ink)
        part(start(-14, -80) {
            $0.bend(-13, -94, 0, -94)
            $0.bend(13, -94, 14, -80)
            $0.close()
        }, shade(0.5), 0)
        line(-16, -80, 19, -80, shade(0.5), 4)
        for eye in both {
            circle(eye * 4 + 2, -75, pick(isAfraid, 2.4, 1.8), ground)
        }
        if isAfraid {
            circle(2, -69, 2.4, ground)
        } else {
            arc(2, -72, 4, 30, 120, ground, 1.8)
        }
    }
}
