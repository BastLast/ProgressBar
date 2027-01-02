import UIKit

/// The bar of `SliceBar`, too long for what fills it, and a crab that walks under it, snipping at the air with its large
/// claw: it would know what to do. What is cut off falls on its head.
final class CrabCut: Chalk {
    /// Where the bar ends, and how far it is full, as parts of its first length.
    var end: CGFloat = 1
    var full: CGFloat = 0.6
    var isDone = false
    private var x: CGFloat = 0
    private var walked: CGFloat = 0
    private var jolt: CGFloat = 0
    private var bump: CGFloat = 0
    private var bumpIn: CGFloat = -1
    private var joy: CGFloat = 0

    /// A piece that falls; what is full in it is told apart by its size, less than 0.
    func drop(_ from: CGFloat, _ to: CGFloat, _ isFull: Bool) {
        let length = (to - from) * reach * 2
        if length > 2 {
            bit(-reach + (from + to) * reach, 0, 0, 0, 0.95, pick(isFull, -length, length))
        }
        jolt = 1
        if abs(-reach + (from + to) * reach - x) < length / 2 + 30 {
            bumpIn = 0.4
        }
    }

    override func live(_ seconds: CGFloat) {
        weight = 1500
        jolt = max(0, jolt - seconds * 2.5)
        bump = max(0, bump - seconds * 1.2)
        if bumpIn > 0 {
            bumpIn -= seconds
            if bumpIn <= 0 {
                bump = 1
            }
        }
        joy = pick(isDone, joy + seconds, 0)
        // It goes as far as where the bar is full, then back
        let goal = sin(time * 0.55) * reach * 0.52
        let before = x
        if bump == 0 && !isDone {
            x = near(x, goal, 2, seconds)
        }
        walked += abs(x - before)
    }

    override func picture() {
        let sand = low - 20
        paint(start(-right, sand) {
            for dune in 0..<6 {
                let from = -right + f(dune) * right / 3
                $0.bend(from + right / 6, sand + pick(dune % 2 == 0, -12, 10), from + right / 3, sand)
            }
            $0.to(right, low + 4)
            $0.to(-right, low + 4)
            $0.close()
        }, shade(0.16))
        for shell in 0..<5 {
            circle(-right + 70 + f(shell * 173 % 100) / 100 * (right * 2 - 140), low - 9 - f(shell % 3) * 3, 3, shade(0.3))
        }
        for piece in bits {
            let half = abs(piece.size) / 2
            at(piece.x, piece.y, piece.y / 9) {
                box(-half, -17, half, 17, 6, ground)
                box(-half, -17, half, 17, 6, tint(piece.size < 0, fill, track))
            }
        }
        bar()
        at(x, sand + 4) { crab() }
    }

    private func bar() {
        let to = -reach + end * reach * 2
        let isWhole = end > 0.999
        clip(pipe(-reach, to, isWhole)) {
            box(-reach, -17, to, 17, 0, track)
            let edge = -reach + min(full, end) * reach * 2
            box(-reach, -17, edge, 17, 0, fill)
            if !isDone && full < end {
                // It pushes against nothing
                oval(edge, 0, 7, 17, fill)
            }
            line(-reach + 14, -9, edge - 14, -9, faded(onFill, 0.22), 4)
        }
        // A knot closes the end that nothing fills
        if isWhole && !isDone {
            limb(start(reach - 12, -19) { $0.bend(reach - 5, 0, reach - 12, 19) }, shade(0.55), 5, 1)
            limb(start(reach - 2, 2) { $0.bend(reach + 12, 12 + wave(0.5) * 3, reach + 10, 26 + wave(0.5) * 3) }, shade(0.55), 4, 1)
        }
    }

    private func pipe(_ from: CGFloat, _ to: CGFloat, _ isRound: Bool) -> UIBezierPath { start(from + 17, -17) {
        $0.to(to - pick(isRound, 17, 0), -17)
        if isRound {
            $0.curve(to + 6, -17, to + 6, 17, to - 17, 17)
        } else {
            $0.to(to, 17)
        }
        $0.to(from + 17, 17)
        $0.curve(from - 6, 17, from - 6, -17, from + 17, -17)
        $0.close()
    } }

    /// From the sand under it.
    private func crab() {
        let shell = fill
        let step = sin(walked * 0.22)
        let squash = bump * 0.3
        let hop = pick(isDone, abs(sin(joy * 12)) * 20, jolt * abs(sin(jolt * 9)) * 8)
        at(0, -hop, 0, 1 + squash * 0.4, 1 - squash) {
            for side in both {
                for leg in 0..<3 {
                    let lifts = max(0, sin(walked * 0.22 + f(leg) * 2.1)) * 7
                    let foot = side * (46 + f(leg) * 9)
                    limb(start(side * 24, -24 + f(leg) * 4) {
                        $0.to(side * (44 + f(leg) * 8), -34 + f(leg) * 9 - lifts)
                        $0.to(foot + side * 4, -2 - lifts)
                    }, shade(0.5), 6, 2.5)
                }
            }
            for side in both {
                let stalk = side * 13 + step * 1.5
                limb(start(side * 11, -46) { $0.to(stalk, -66 + bump * 14) }, shade(0.5), 5, 2)
                circle(stalk, -70 + bump * 14, 10.5, ground)
                circle(stalk, -70 + bump * 14, 8.5, ink)
                if bump > 0.3 {
                    line(stalk - 4, -74 + bump * 14, stalk + 4, -66 + bump * 14, ground, 2.6)
                    line(stalk + 4, -74 + bump * 14, stalk - 4, -66 + bump * 14, ground, 2.6)
                } else {
                    // It looks at what is empty
                    circle(stalk + 2.5, -73, 3.8, ground)
                }
            }
            part(start(-40, -26) {
                $0.curve(-38, -58, 38, -58, 40, -26)
                $0.curve(36, -8, -36, -8, -40, -26)
                $0.close()
            }, shell)
            arc(0, -28, 11, 30, 120, onFill, 3)
            circle(-20, -38, 3, faded(onFill, 0.4))
            circle(20, -40, 3, faded(onFill, 0.4))
            // The small claw waves, the large one cuts
            limb(start(-34, -30) { $0.bend(-56, -34, -58, -50) }, shade(0.5), 8, 2.5)
            at(-58, -54, -16 + step * 10) { claw(0.62, 12 + wave(0.8) * 8) }
            let snips = pick(isDone, abs(sin(joy * 24)), abs(sin(time * 3.4)))
            limb(start(34, -32) { $0.bend(62, -34, 62, -58) }, shade(0.5), 10, 2.5)
            at(62, -62, 6 + step * 6) { claw(1.25, 6 + 26 * snips) }
        }
    }

    /// Two blades on a round hand, open so many degrees each.
    private func claw(_ size: CGFloat, _ open: CGFloat) {
        at(0, 0, 0, size, size) {
            for side in both {
                at(side * 5, -8, side * open) {
                    part(start(side * 7, 4) {
                        $0.curve(side * 13, -14, side * 8, -34, side * -3, -44)
                        $0.curve(side * -3, -28, side * -5, -14, side * -6, 4)
                        $0.close()
                    }, ink, 3)
                }
            }
            part(disc(0, 0, 14, 13), fill, 3)
        }
    }
}
