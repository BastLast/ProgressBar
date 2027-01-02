import UIKit

/// The hole of `CameraHole` is that of a golf course, with its flag; the club is the bar, and a mole who lives there
/// follows the ball with its eyes.
final class GolfMole: Chalk {
    /// The middle of the hole, half its size, and whether the screen has a real one there.
    var holeX: CGFloat = 0
    var holeY: CGFloat = 0
    var holeWide: CGFloat = 20
    var holeHigh: CGFloat = 20
    var isReal = false

    /// In the hard version, the mole has dug holes of its own, all along the way but for a path.
    var isDug = false
    var traps: [CGPoint] {
        let side: CGFloat = pick(holeX < 0, -1, 1)
        return isDug ? [(0.42, 62), (0.66, 106), (-0.22, 92), (0.32, -62), (-0.6, -56)].map { CGPoint(x: side * reach * $0.0, y: $0.1) } : []
    }

    /// The ball, how large it still is from 1 to 0 as it falls in, and how many were.
    var ballX: CGFloat = 0
    var ballY: CGFloat = 0
    var ballSize: CGFloat = 1
    var isBallOut = true
    var holed = 0

    private var rolled: CGFloat = 0
    private var turnedX: CGFloat = 0
    private var turnedY: CGFloat = 0
    private var beforeX: CGFloat = 0
    private var beforeY: CGFloat = 0
    private var cheer: CGFloat = 0
    private var counted = 0
    private var refusal: CGFloat = 0
    private var tremble: CGFloat = 0

    private var moleX: CGFloat { reach * 0.66 }
    private var moleY: CGFloat { low - 26 }

    /// Pushed with a finger, it only trembles, and the mole shakes its head: that is not golf.
    func refuse() {
        refusal = 1
        tremble = 1
    }

    override func live(_ seconds: CGFloat) {
        let moved = hypot(ballX - beforeX, ballY - beforeY)
        if moved < 80 {
            rolled += moved
            turnedX += ballX - beforeX
            turnedY += ballY - beforeY
        }
        beforeX = ballX
        beforeY = ballY
        if holed > counted {
            cheer = 1
            for scrap in 0..<9 {
                bit(holeX, holeY, sin(f(scrap) * 2.4) * 150, cos(f(scrap) * 2.4) * 150, 0.6, 5)
            }
        }
        counted = holed
        cheer = max(0, cheer - seconds * 0.8)
        refusal = max(0, refusal - seconds * 1.3)
        tremble = max(0, tremble - seconds * 2)
    }

    override func picture() {
        grass()
        club()
        for (index, trap) in traps.enumerated() {
            burrow(trap.x, trap.y, f(index))
        }
        hole()
        mole()
        if isBallOut {
            ball()
        }
        for scrap in bits {
            at(scrap.x, scrap.y, scrap.gone * 400) { box(-scrap.size, -2, scrap.size, 2, 1, faded(fill, 1.5 * (1 - scrap.gone))) }
        }
    }

    private func grass() {
        for band in 0..<8 {
            let x = -right + f(band) * right / 4
            if band % 2 == 0 {
                // Seen through, for the number to stay as it is
                box(x, top, x + right / 4, low, 0, faded(ink, 0.055))
            }
        }
        for tuft in 0..<15 {
            let x = -right + 30 + f(tuft * 43 % 100) / 100 * (right * 2 - 60)
            let y = 34 + f(tuft * 71 % 100) / 100 * (low - 60)
            let bends = wave(0.3, f(tuft)) * 2
            for blade in 0..<3 {
                let lean = f(blade - 1) * 5
                trace(start(x + lean, y) { $0.bend(x + lean, y - 7, x + lean * 2 + bends, y - 13) }, shade(0.2), 2.6)
            }
        }
    }

    /// The shaft is the bar, which is drawn under it: here are its grip and its head.
    private func club() {
        part(round(-reach - 12, -11, -reach + 74, 11, 9), shade(0.36))
        for ring in 0..<6 {
            line(-reach + 2 + f(ring) * 12, -8, -reach - 4 + f(ring) * 12, 8, shade(0.2), 3)
        }
        part(start(reach - 16, -9) {
            $0.to(reach + 4, -11)
            $0.curve(reach + 22, -8, reach + 26, 20, reach + 16, 44)
            $0.curve(reach + 6, 60, reach - 34, 60, reach - 44, 46)
            $0.curve(reach - 46, 30, reach - 22, 26, reach - 16, -9)
            $0.close()
        }, shade(0.62))
        for groove in 0..<3 {
            line(reach - 26 - f(groove) * 2, 32 + f(groove) * 8, reach + 10, 30 + f(groove) * 8, shade(0.4), 2.4)
        }
    }

    /// A hole in its heap of earth: nothing like that of the flag.
    private func burrow(_ x: CGFloat, _ y: CGFloat, _ index: CGFloat) {
        for clod in 0..<11 {
            let way = f(clod) / 11 * 2 * pi + index
            circle(x + cos(way) * 27, y + sin(way) * 23, 7 + 2.5 * sin(f(clod) * 5 + index), shade(pick(clod % 2 == 0, 0.3, 0.38)))
        }
        oval(x, y, 24, 20, shade(0.24))
        oval(x, y + 1, 19, 15, ground)
    }

    private func hole() {
        for ring in 0..<2 {
            let grown = mod(time / 1.6 + f(ring) * 0.5, 1)
            let more = 5 + 24 * grown
            trace(round(holeX - holeWide - more, holeY - holeHigh - more, holeX + holeWide + more, holeY + holeHigh + more, holeWide + more), faded(fill, 1 - grown), 3.4)
        }
        if !isReal {
            oval(holeX, holeY, holeWide, holeHigh, ground)
            trace(disc(holeX, holeY, holeWide, holeHigh), ink, 3)
        }
        // Its flag stands on the side of the green
        let side = pick(holeX < 0, 1, -1)
        let x = holeX + side * (holeWide + 15)
        let y = holeY + 8
        line(x, y, x, y - 92 - cheer * 6, ink, 4)
        oval(x, y, 7, 3, shade(0.3))
        let flies = wave(1.1) * 4
        paint(start(x, y - 92 - cheer * 6) {
            $0.bend(x + side * 24, y - 92 + flies, x + side * 48, y - 78 + flies)
            $0.bend(x + side * 24, y - 66 - flies, x, y - 60 - cheer * 6)
            $0.close()
        }, fill)
    }

    private func ball() {
        let size = 17 * ballSize
        let x = ballX + sin(tremble * 40) * tremble * 3
        oval(x + 3 * ballSize, ballY + size * 0.72, size * 0.95, size * 0.5, faded(ground, 0.7))
        circle(x, ballY, size + 3 * ballSize, ground)
        circle(x, ballY, size, ink)
        // Its dimples turn with it
        clip(disc(x, ballY, size, size)) {
            for row in 0..<5 {
                for column in 0..<5 {
                    let across = mod(f(column) * 9 + f(row % 2) * 4.5 + turnedX * 0.8 + 4500, 45) - 22.5
                    let down = mod(f(row) * 9 + turnedY * 0.8 + 4500, 45) - 22.5
                    circle(x + across * ballSize, ballY + down * ballSize, 2.1 * ballSize, shade(0.72))
                }
            }
        }
    }

    /// It comes out of its hill as far as it dares.
    private func mole() {
        let hill = moleY
        let far = hypot(ballX - moleX, ballY - moleY)
        let hides = pick(far < 90 && cheer == 0, 30, 0)
        let up = 44 - hides + cheer * 16 * abs(sin(cheer * 14)) + wave(0.25) * 2
        let turned = sin(refusal * 26) * refusal * 7
        clip(round(moleX - 70, top, moleX + 70, hill + 2, 0)) {
            at(moleX + turned, hill - up) {
                part(start(-29, 70) {
                    $0.curve(-32, 6, -24, -24, 0, -24)
                    $0.curve(24, -24, 32, 6, 29, 70)
                    $0.close()
                }, shade(0.42))
                oval(0, 12, 17, 13, shade(0.7))
                oval(turned * 0.5, 4, 7, 5, fill)
                line(-5, 20, -5, 25, ink, 6)
                line(5, 20, 5, 25, ink, 6)
                // Small eyes, behind large glasses, on the ball
                let lookX = within((ballX - moleX) / 90, -1, 1) * 3.4
                let lookY = within((ballY - moleY) / 90, -1, 1) * 3
                for side in both {
                    circle(side * 12, -7, 11, ground)
                    circle(side * 12, -7, 8.6, ink)
                    if cheer > 0.1 || refusal > 0.2 {
                        arc(side * 12, -4, 4.6, 200, 140, ground, 3)
                    } else {
                        circle(side * 12 + lookX, -7 + lookY, 3.4, ground)
                    }
                }
                for side in both {
                    let hand = pick(cheer > 0, -30 - abs(sin(cheer * 20)) * 8, 26)
                    limb(start(side * 26, 34) { $0.to(side * 31, hand + 8) }, shade(0.42), 13, 3)
                    for claw in 0..<3 {
                        line(side * 31 - 5 + f(claw) * 5, hand + 6, side * 31 - 6 + f(claw) * 6, hand - 2, ink, 3)
                    }
                }
            }
        }
        part(start(moleX - 62, hill + 16) {
            $0.curve(moleX - 44, hill - 8, moleX - 26, hill - 4, moleX - 8, hill - 6)
            $0.curve(moleX + 24, hill - 8, moleX + 42, hill - 2, moleX + 62, hill + 16)
            $0.close()
        }, shade(0.3), 2)
        for clod in 0..<4 {
            circle(moleX - 36 + f(clod) * 24, hill + 7 - f(clod % 2) * 5, 3.4, shade(0.44))
        }
    }
}
