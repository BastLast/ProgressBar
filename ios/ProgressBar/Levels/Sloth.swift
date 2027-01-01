import UIKit

/// The bar of `Lullaby` is a hammock, and who lies in it a sloth that cannot sleep. A lantern swings at the right pace,
/// and goes out once it is asleep.
final class Sloth: Chalk {
    /// How deep it sleeps and how full its hammock is, from 0 to 1.
    var sleep: CGFloat = 0

    /// How far the phone leans, from -1 to 1, and whether it was just shaken.
    var lean: CGFloat = 0
    var isStartled = false
    var isDone = false

    private var swing: CGFloat = 0
    private var open: CGFloat = 0.5
    private var startled: CGFloat = 0
    private var shown: CGFloat = 0
    private var nextZ: CGFloat = 1
    private var dark: CGFloat = 0

    override func live(_ seconds: CGFloat) {
        swing = near(swing, lean, 7, seconds)
        startled = near(startled, pick(isStartled, 1, 0), pick(isStartled, 22, 5), seconds)
        open = near(open, pick(isStartled, 1, 0.55 * (1 - sleep)), pick(isStartled, 20, 4), seconds)
        shown = near(shown, sleep, 8, seconds)
        dark = near(dark, pick(isDone, 1, 0), 9, seconds)
        nextZ -= seconds
        if nextZ < 0 && sleep > 0.3 && !isStartled {
            nextZ = 1.1 - 0.5 * sleep
            bit(clothX(0) - 84, clothY(0) - 84, 16, -34, 2, 7 + 8 * sleep)
        }
    }

    private func clothX(_ along: CGFloat) -> CGFloat { along * (reach - 6) + (swing * 62 + wave(0.37) * 5) * (1 - along * along) }
    private func clothY(_ along: CGFloat) -> CGFloat { -2 + 116 * (1 - along * along) - abs(swing) * 10 * (1 - along * along) - startled * 8 }

    override func picture() {
        trees()
        lantern()
        let tilt = swing * -9 + wave(0.37) * -1
        cloth(-15, shade(0.2), 30, 1)
        at(clothX(0), clothY(0) - 6 - startled * 14, tilt) { body() }
        // Its near side, which fills along with its sleep
        cloth(0, ground, 40, 1)
        cloth(0, track, 30, 1)
        if shown > 0.005 {
            cloth(0, fill, 30, shown)
        }
        for knot in 0..<9 {
            let along = -0.8 + f(knot) * 0.2
            line(clothX(along), clothY(along) - 7, clothX(along), clothY(along) + 7, faded(ground, 0.45), 2.4)
        }
        at(clothX(0), clothY(0) - 6 - startled * 14, tilt) { arm() }
        for z in bits {
            letter(z.x + wave(0.5, z.y / 20) * 6, z.y, z.size * (0.6 + z.gone * 0.6), faded(ink, 1.6 * (1 - z.gone)))
        }
    }

    /// From its left end, so far along.
    private func cloth(_ lower: CGFloat, _ colour: Ink, _ width: CGFloat, _ far: CGFloat) {
        trace(start(clothX(-1), clothY(-1) + lower) {
            for step in 1..<33 {
                let along = -1 + 2 * far * f(step) / 32
                $0.to(clothX(along), clothY(along) + lower * (1 - along * along))
            }
        }, colour, width)
    }

    private func trees() {
        for side in both {
            let x = side * (reach + 16)
            let bark = shade(0.2)
            paint(start(x - 13, top - 4) {
                $0.bend(x - 7, 20, x - 18, low + 4)
                $0.to(x + 18, low + 4)
                $0.bend(x + 7, 20, x + 13, top - 4)
                $0.close()
            }, bark)
            for mark in 0..<4 {
                let y = top + 40 + f(mark) * 74
                line(x - 7, y, x + 4, y + 4, shade(0.34), 3)
            }
            line(x - side * 12, -2, x + side * 12, -6, shade(0.5), 7)
            for leaf in 0..<4 {
                at(x - side * 8, top + 4 + f(leaf) * 9, side * (-62 - f(leaf) * 30) + wave(0.2, f(leaf)) * 3, side, 1) {
                    paint(start(0, 0) {
                        $0.bend(-34, -16, -76, 2)
                        $0.bend(-36, 16, 0, 0)
                        $0.close()
                    }, shade(0.16 + 0.05 * f(leaf % 2)))
                }
            }
        }
    }

    /// It gives the pace.
    private func lantern() {
        let x = -reach * 0.62
        at(x, top - 4, sin(time * 2 * pi / 2.7) * 13) {
            let long = -top - 70
            line(0, 0, 0, long, shade(0.4), 2.4)
            circle(0, long + 24, 46, faded(fill, 0.13 * (1 - dark)))
            circle(0, long + 24, 30, faded(fill, 0.16 * (1 - dark)))
            box(-9, long - 2, 9, long + 5, 2, shade(0.5))
            part(round(-14, long + 5, 14, long + 42, 8), tint(isDone, shade(0.25), shade(0.34)))
            oval(0, long + 25, 7 - dark * 7, 12 - dark * 12 + wave(2), fill)
            box(-10, long + 41, 10, long + 47, 2, shade(0.5))
        }
    }

    private func body() {
        let fur = shade(0.5)
        let light = shade(0.84)
        oval(-84, -20, 50, 20, fill)
        // The leg that sticks out, then its belly
        limb(start(66, -20) { $0.bend(98, -34, 112, -66 - startled * 16) }, fur, 21)
        claws(112, -72 - startled * 16, 190)
        let breath = wave(0.28 - 0.1 * sleep) * 2.5
        part(start(-62, 0) {
            $0.curve(-66, -58 - breath, -10, -72 - breath, 30, -62 - breath)
            $0.curve(72, -54, 92, -20, 84, 6)
            $0.close()
        }, fur)
        paint(start(-34, -44) {
            $0.curve(-20, -66 - breath, 34, -66 - breath, 56, -36)
            $0.curve(30, -18, -14, -18, -34, -44)
            $0.close()
        }, shade(0.64))
        at(-82, -46 + wave(0.28), -14 + 6 * sleep - startled * 10) { face(fur, light) }
    }

    private func face(_ fur: Ink, _ light: Ink) {
        for lock in 0..<3 {
            limb(start(-4 + f(lock) * 7, -26) { $0.bend(-6 + f(lock) * 9, -38 - startled * 8, -12 + f(lock) * 13, -41 - startled * 12) }, fur, 6, 0)
        }
        part(disc(0, 0, 37, 32), fur)
        oval(0, 3, 29, 24, light)
        for side in both {
            at(side * 14, 0, side * 24) {
                oval(side * 5, 0, 15, 8.5, shade(0.3))
            }
            eye(side * 13)
        }
        oval(0, 8, 6, 4.4, ground)
        if startled > 0.5 {
            oval(0, 19, 5, 5, ground)
        } else {
            arc(0, 6, 13, 40, 100, ground, 2.6)
        }
    }

    private func eye(_ x: CGFloat) {
        if open < 0.1 {
            arc(x, -4, 6.5, 25, 130, ink, 3)
            return
        }
        circle(x, -1, 7.5 + startled * 2, ink)
        circle(x + 1, 0, 3.6 - startled, ground)
        // Its lid, as heavy as it is sleepy
        if open < 0.92 {
            let lid = -9.5 + 17 * (1 - open)
            clip(round(x - 10, -11, x + 10, lid, 0)) { circle(x, -1, 8.5, shade(0.3)) }
            line(x - 7, lid, x + 7, lid, shade(0.16), 2.4)
        }
    }

    /// It hangs out of the hammock, and up in the air when it is woken.
    private func arm() {
        let fur = shade(0.5)
        let hang = 1 - startled
        let handX = -6 + swing * 26 - startled * 20
        let handY = 52 * hang - 96 * startled
        limb(start(-20, -36) { $0.bend(4, 4 * hang - 70 * startled, handX, handY) }, fur, 20)
        claws(handX, handY + 6 * hang - 6 * startled, 180 * startled)
    }

    private func claws(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat) {
        at(x, y, turn) {
            for claw in 0..<3 {
                limb(start(-7 + f(claw) * 7, 0) { $0.bend(-9 + f(claw) * 7, 10, -5 + f(claw) * 7, 17) }, ink, 4, 1.5)
            }
        }
    }

    private func letter(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ colour: Ink) {
        trace(start(x - size / 2, y - size / 2) {
            $0.to(x + size / 2, y - size / 2)
            $0.to(x - size / 2, y + size / 2)
            $0.to(x + size / 2, y + size / 2)
        }, colour, max(2.4, size / 5))
    }
}
