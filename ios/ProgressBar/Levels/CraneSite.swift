import UIKit

/// The bar of `LongBrick` is the arm of a crane, and what hangs from it is the last piece of a house of four floors: its
/// lift. Once it stands in its place, the lift goes up, and the floors light up one after the other.
final class CraneSite: Chalk {
    /// The side of a room, where the house starts, and where its ground is.
    var side: CGFloat = 32
    var left: CGFloat = -160
    var floor: CGFloat = 178
    var gap = 7

    /// Where the arm is, and how far the piece has been let down from it.
    var arm: CGFloat = -138
    var x: CGFloat = 0
    var y: CGFloat = -44

    /// From 0, lying, to 1, upright; flattened by a fall, from 0 to 1; and whether it is still on its hook.
    var up: CGFloat = 0
    var squash: CGFloat = 0
    var isHung = true

    /// Where it would come down: nothing is shown under 0.
    var landing: CGFloat = -1
    var isLandingUp = false

    /// How many floors the lift has been to, from 0 to 4.
    var lit: CGFloat = 0

    /// In the hard version, from 0 to 1, how soon it turns by itself.
    var haste: CGFloat = 0
    private var shown: CGFloat = 0

    private var top4: CGFloat { floor - 4 * side }

    override func live(_ seconds: CGFloat) {
        shown += seconds
    }

    override func picture() {
        crane()
        house()
        if landing > 0 {
            shadow()
        }
        cable()
        piece()
    }

    private func crane() {
        let mast = reach * 0.84
        let iron = shade(0.34)
        for edge in both {
            line(mast + edge * 15, arm - 4, mast + edge * 15, floor + 6, iron, 5)
        }
        let parts = 9
        let high = (floor - arm - 20) / f(parts)
        for part in 0..<parts {
            let from = arm + 20 + f(part) * high
            line(mast - 15, from, mast + 15, from + high, iron, 3)
            line(mast + 15, from, mast - 15, from + high, iron, 3)
        }
        // The cabin, where somebody follows the piece
        box(mast - 56, arm + 12, mast - 12, arm + 56, 7, ground)
        box(mast - 53, arm + 14, mast - 14, arm + 53, 6, shade(0.5))
        box(mast - 49, arm + 19, mast - 24, arm + 42, 4, ground)
        let look = within((x - mast) / 200, -1, 0)
        circle(mast - 35, arm + 34, 8.5, ink)
        circle(mast - 39 + look * 1.5, arm + 33, 1.7, ground)
        circle(mast - 33 + look * 1.5, arm + 33, 1.7, ground)
        paint(start(mast - 45, arm + 31) {
            $0.bend(mast - 44, arm + 22, mast - 35, arm + 22)
            $0.bend(mast - 26, arm + 22, mast - 26, arm + 31)
            $0.close()
        }, fill)
        line(-reach + 8, arm + 12, mast - 60, arm + 12, iron, 3)
        box(mast - 30, floor + 3, mast + 30, floor + 12, 3, shade(0.5))
    }

    private func house() {
        let end = left + 10 * side
        box(-right - 4, floor + 5, right + 4, low + 4, 0, shade(0.14))
        line(-right, floor + 5, right, floor + 5, shade(0.34), 4)
        for row in 0..<4 {
            let y = floor - f(row + 1) * side
            let isLit = lit > f(row) + 0.5
            for column in 0..<10 {
                if column != gap {
                    room(left + f(column) * side, y, isLit, row * 10 + column)
                }
            }
        }
        // A wall on each side of the empty shaft, and the roof
        for edge in 0..<2 {
            let wall = left + f(gap + edge) * side
            line(wall, top4 - 2, wall, floor + 2, shade(0.5), 3)
        }
        line(left - 6, top4 - 3, left + f(gap) * side - 2, top4 - 3, shade(0.5), 6)
        line(left + f(gap + 1) * side + 2, top4 - 3, end + 6, top4 - 3, shade(0.5), 6)
    }

    private func room(_ x: CGFloat, _ y: CGFloat, _ isLit: Bool, _ number: Int) {
        box(x + 1, y + 1, x + side - 1, y + side - 1, 1, shade(0.24))
        box(x + side * 0.2, y + side * 0.2, x + side * 0.8, y + side * 0.8, 3, tint(isLit, fill, shade(0.1)))
        if isLit && number % 4 == 1 {
            // Somebody is in
            clip(round(x + side * 0.2, y + side * 0.2, x + side * 0.8, y + side * 0.8, 3)) {
                circle(x + side * 0.5, y + side * 0.5, side * 0.12, onFill)
                oval(x + side * 0.5, y + side * 0.84, side * 0.2, side * 0.24, onFill)
            }
        } else {
            line(x + side * 0.5, y + side * 0.22, x + side * 0.5, y + side * 0.78, shade(0.24), 2.4)
        }
    }

    /// Where it would stand, or lie, if it was let go.
    private func shadow() {
        let wide = pick(isLandingUp, side / 2, side * 2) - 3
        let high = pick(isLandingUp, side * 2, side / 2) - 3
        let dashes = pick(isLandingUp, 9, 9)
        for dash in 0..<whole(dashes) {
            let part = f(dash) / dashes
            line(x - wide + 2 * wide * part, landing - high, x - wide + 2 * wide * (part + 0.06), landing - high, shade(0.8), 2.6)
            line(x - wide + 2 * wide * part, landing + high, x - wide + 2 * wide * (part + 0.06), landing + high, shade(0.8), 2.6)
            line(x - wide, landing - high + 2 * high * part, x - wide, landing - high + 2 * high * (part + 0.06), shade(0.8), 2.6)
            line(x + wide, landing - high + 2 * high * part, x + wide, landing - high + 2 * high * (part + 0.06), shade(0.8), 2.6)
        }
    }

    /// From the trolley under the arm to the hook: an empty one goes up again.
    private func cable() {
        box(x - 17, arm + 7, x + 17, arm + 17, 4, shade(0.7))
        let high = pick(up > 0.5, side * 2, side * 0.5)
        let hook = pick(isHung, y - high - 3, arm + 34)
        line(x, arm + 16, x, max(arm + 18, hook - 6), shade(0.7), 2.6)
        if !isHung {
            arc(x, hook, 6, -60, 240, shade(0.7), 3.6)
        }
    }

    /// Four storeys of lift, with a door on each.
    private func piece() {
        // Left alone it tries to stand up by itself, and falls back
        let effort = pick(isHung && up < 0.1 && !calm && haste == 0, max(0, sin(shown * 1.8)), 0)
        let turns = -90 * up - 11 * effort * effort + sin(shown * 50) * pick(haste > 0.7 && !calm, 2.4, 0)
        let high = pick(up > 0.5, side * 2, side * 0.5)
        at(x, y + high, 0, 1 + squash * 0.3, 1 - squash) {
            at(0, -high, turns) {
                box(-side * 2 - 2, -side / 2 - 2, side * 2 + 2, side / 2 + 2, 7, ground)
                box(-side * 2 + 1, -side / 2 + 1, side * 2 - 1, side / 2 - 1, 5, fill)
                for storey in 0..<4 {
                    let middle = (f(storey) - 1.5) * side
                    let isIn = lit > 0 && abs(lit - 0.5 - f(storey)) < 0.5
                    box(middle - side * 0.28, -side * 0.24, middle + side * 0.34, side * 0.24, 2, tint(isIn, ground, faded(onFill, 0.34)))
                    line(middle - side * 0.28, 0, middle + side * 0.34, 0, fill, 2)
                }
            }
        }
    }
}
