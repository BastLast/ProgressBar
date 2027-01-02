import UIKit

/// The liar of LyingBar, whose nose is the bar. Drawn the same on Android, in PuppetDrawing.kt.
extension Crayon {
    /// The workbench he was made on, and three more to come, who follow the end of the nose with their eyes: [lie] is how much
    /// of it is left, [boast] how much they have to listen to.
    func workbench(_ right: CGFloat, _ low: CGFloat, _ tip: CGFloat, _ lie: CGFloat, _ boast: CGFloat, _ glee: CGFloat) {
        box(-right - 8, 204, right + 8, low + 4, 0, shade(0.09))
        // Shavings
        each(7) { curl in
            let x = -150 + curl * 83 + 12 * sin(curl * 5), y = 211 + 6 * sin(curl * 3)
            arc(x, y, 7, curl * 50, 230, shade(0.3), 2.5)
            arc(x, y, 3, curl * 50 + 150, 200, shade(0.3), 2.5)
        }
        for leg in [-96, 292] as [CGFloat] { box(leg - 8, 140, leg + 8, 206, 3, shade(0.2)) }
        box(-122, 168, 318, 176, 0, shade(0.16))
        box(-134, 130, 330, 144, 5, shade(0.32))
        // A saw, just in case
        at(262, 128, turn: -7) {
            fill(through(-52, -5, 26, -25, 26, 0, -52, 0), shade(0.5))
            each(13) { tooth in fill(through(26 - tooth * 6, -0.5, 20 - tooth * 6, -0.5, 20 - tooth * 6, 4), shade(0.5)) }
            frame(27, -28, 52, 1, 9, shade(0.72), 7)
        }
        each(3) { one in
            let x = -74 + one * 92, shakes = sin(time * 9 + one) * boast * 3.5
            let hop = glee * abs(sin(time * 7 + one * 1.1)) * 7
            unfinished(x, 110 - hop, shakes, min(1, max(-1, (tip - x) / 130)), lie, glee, one)
        }
    }

    /// A head without a hat yet, on a peg: its nose is a button, as it has not lied so far.
    private func unfinished(_ x: CGFloat, _ y: CGFloat, _ shakes: CGFloat, _ gaze: CGFloat, _ lie: CGFloat, _ glee: CGFloat, _ one: CGFloat) {
        box(x - 4, y + 10, x + 4, 130, 0, shade(0.45))
        box(x - 11, 123, x + 11, 131, 3, shade(0.45))
        disc(x, y, 22, ground)
        disc(x, y, 19, shade(0.55))
        let middle = x + shakes + gaze * 3
        let blinks = mod(time + one * 1.3, 3.7) < 0.12
        for side in [-1, 1] as [CGFloat] {
            if blinks {
                line(middle + side * 7 - 3, y - 4, middle + side * 7 + 3, y - 4, ground, 2)
            } else {
                disc(middle + side * 7, y - 4, 4.6, ink)
                disc(middle + side * 7 + gaze * 2, y - 5.5, 2.3, ground)
            }
        }
        disc(middle, y + 3, 2.8, fill)
        // They frown at a lie, and smile at the truth
        smile(middle, y + 10, 5, glee * 2 - lie, ground, 2)
    }

    /// Bent up for a smile, down for a pout.
    private func smile(_ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ joy: CGFloat, _ colour: UIColor, _ width: CGFloat) {
        trace(from(x - wide, y - joy * wide * 0.3) { $0.bend(x, y + joy * wide * 0.9, x + wide, y - joy * wide * 0.3) }, colour, width)
    }

    /// The nose, as long as the lie, over the groove of a bar that is not that full. Its rings go in with it.
    func nose(_ face: CGFloat, _ long: CGFloat, _ end: CGFloat, _ seen: CGFloat) {
        if seen > 0 { box(face - 10, -7, end, 7, 7, track.faded(seen)) }
        let tip = face + long
        box(face - 20, -14, tip + 3, 14, 14, ground)
        box(face - 20, -10.5, tip, 10.5, 10.5, fill)
        each(12) { ring in
            let x = tip - 30 - ring * 54
            if x > face + 8 { arc(x - 14, 0, 16, -32, 64, onFill.faded(0.3), 2.5) }
        }
        if long > 30 { line(face + 12, -5.5, tip - 16, -5.5, ink.faded(0.3), 2.5) }
    }

    /// A twig has had the time to grow there.
    func twig(_ x: CGFloat, _ grown: CGFloat) {
        if grown < 0.05 { return }
        at(x, 9, turn: 4 * sin(time * 1.7), wide: grown, high: grown) {
            trace(from(0, 0) { $0.bend(2, 12, 11, 20) }, fill, 4)
            for side in [0, 1] as [CGFloat] {
                at(5 + side * 6, 10 + side * 10, turn: 70 - side * 75) {
                    fill(from(0, 0) {
                        $0.bend(9, -9, 20, 0)
                        $0.bend(9, 9, 0, 0)
                        $0.close()
                    }, shade(0.6))
                }
            }
        }
    }

    /// Somebody who took the nose for a branch.
    func bird(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat, _ flap: CGFloat) {
        at(x, y, wide: side) {
            if flap < 0.1 {
                line(-2, -6, -2, 0, shade(0.5), 2)
                line(3, -6, 3, 0, shade(0.5), 2)
            }
            fill(from(-7, -12) {
                $0.to(-22, -17)
                $0.to(-19, -9)
                $0.close()
            }, shade(0.6))
            oval(-12, -21, 10, -4, ink)
            disc(7, -20, 7.5, ink)
            fill(through(13, -23, 21, -19, 13, -16), fill)
            disc(9, -21.5, 1.6, ground)
            at(-3, -14, turn: flap * 50 * sin(time * 38)) { oval(-11, -5, 5, 4 - flap * 3, shade(0.6)) }
        }
    }

    /// Sitting on the log he comes from, a hand on his heart; and with that hand held out, once he has nothing to hide.
    func puppet(_ face: CGFloat, _ breath: CGFloat, _ glee: CGFloat) {
        let x = face - 42
        box(x - 44, 136, x + 34, 206, 6, shade(0.24))
        oval(x - 44, 127, x + 34, 145, shade(0.38))
        oval(x - 26, 131, x + 16, 141, shade(0.24))
        line(x - 30, 156, x - 30, 184, shade(0.14), 3)
        line(x - 8, 162, x - 8, 196, shade(0.14), 3)
        // Legs, which never stop swinging
        each(2) { leg in
            let knee = x + 36 + leg * 10, swing = 7 * sin(time * 2.1 + leg * 2.4) + leg * 9
            limb(x + 4, 128, knee, 134, 9, shade(pick(leg == 0, 0.42, 0.55)))
            limb(knee, 134, knee + swing, 176, 9, shade(pick(leg == 0, 0.42, 0.55)))
            box(knee + swing - 7, 172, knee + swing + 15, 184, 6, fill)
        }
        // A jacket with two buttons, and a collar
        let swell = breath * 4
        let coat = from(x - 15, 46) {
            $0.to(x + 13, 46)
            $0.curve(x + 24 + swell, 62, x + 24 + swell, 100, x + 23, 134)
            $0.to(x - 25, 134)
            $0.curve(x - 27 - swell, 100, x - 27 - swell, 62, x - 15, 46)
            $0.close()
        }
        trace(coat, ground, 7)
        fill(coat, shade(0.42))
        disc(x + 15, 92, 3.2, ground)
        disc(x + 16, 110, 3.2, ground)
        // The arm
        let elbowX = x + 26 + glee * 10, elbowY = 92 - glee * 18
        let handX = x + 4 + glee * 74, handY = 70 - glee * (30 + 3 * sin(time * 6))
        for more in [6, 0] as [CGFloat] {
            line(x - 9, 64, elbowX, elbowY, pick(more > 0, ground, shade(0.62)), 10 + more)
            line(elbowX, elbowY, handX, handY, pick(more > 0, ground, shade(0.62)), 10 + more)
            disc(handX, handY, 8 + more / 2, pick(more > 0, ground, shade(0.8)))
        }
        disc(elbowX, elbowY, 3, ground)
        disc(x - 9, 64, 3, ground)
        each(4) { ruff in disc(x - 16 + ruff * 10, 45, 8.5, ground) }
        each(4) { ruff in disc(x - 16 + ruff * 10, 45, 6.5, ink) }
    }

    private func limb(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat, _ wide: CGFloat, _ colour: UIColor) {
        line(x, y, toX, toY, ground, wide + 6)
        line(x, y, toX, toY, colour, wide)
        disc(toX, toY, 2.6, ground)
    }

    /// His head, in profile, [back] where the nose pushes it: where he looks, how wide his mouth is open, and how proud he is.
    func liar(_ face: CGFloat, _ back: CGFloat, _ lie: CGFloat, _ look: CGPoint, _ open: CGFloat, _ glee: CGFloat) {
        let x = face - 42
        box(x - 6, 26, x + 6, 44, 0, shade(0.5))
        at(x, 36, turn: -back) {
            at(-x, -36) {
                disc(x, 0, 45, ground)
                // Hair, then the face, whose chin is a part of its own
                disc(x - 7, 2, 39, shade(0.3))
                let skin = shade(0.68)
                fill(from(x - 20, -30) {
                    $0.curve(x + 14, -44, x + 43, -28, x + 42, 2)
                    $0.curve(x + 42, 20, x + 34, 38, x + 8, 39)
                    $0.curve(x - 18, 38, x - 26, 10, x - 20, -30)
                    $0.close()
                }, skin)
                // An ear, a cheek
                disc(x - 17, 4, 11, ground)
                disc(x - 17, 4, 8.5, skin)
                disc(x - 17, 4, 3.5, shade(0.4))
                disc(x + 8, 15, 7 + glee * 2, fill.faded(0.35 + 0.4 * lie + 0.3 * glee))
                mouth(x + 26, 25, lie, open, glee)
                eye(x + 19, -7, look, lie, glee)
                hat(x, glee)
            }
        }
    }

    private func mouth(_ x: CGFloat, _ y: CGFloat, _ lie: CGFloat, _ open: CGFloat, _ glee: CGFloat) {
        if open > 0.05 {
            // The jaw of a puppet: a piece of wood that drops
            oval(x - 11, y - 3 - open * 3, x + 11, y + 1 + open * 12, ground)
            oval(x - 6, y + open * 5, x + 8, y + open * 12, fill)
        } else if lie > 0.5 {
            // All teeth, and not at ease
            trace(from(x - 10, y + 1) {
                $0.bend(x - 6, y - 4, x - 2, y)
                $0.bend(x + 3, y + 5, x + 10, y - 3)
            }, ground, 3.5)
        } else {
            smile(x, y, 10, 1 - lie * 2 + glee * 0.6, ground, 3.5)
        }
    }

    private func eye(_ x: CGFloat, _ y: CGFloat, _ look: CGPoint, _ lie: CGFloat, _ glee: CGFloat) {
        if glee > 0.5 {
            arc(x, y + 3, 8, 200, 140, ground, 4)
        } else if mod(time, 3.1) < 0.12 {
            line(x - 8, y, x + 8, y, ground, 4)
        } else {
            oval(x - 10.5, y - 12.5, x + 10.5, y + 12.5, ground)
            oval(x - 8, y - 10, x + 8, y + 10, ink)
            disc(x + look.x * 4, y + look.y * 5.5, 4, ground)
        }
        // Raised in the middle as long as he lies
        line(x - 9, y - 17 + lie * 2, x + 9, y - 17 - lie * 5, shade(0.3), 4.5)
    }

    private func hat(_ x: CGFloat, _ glee: CGFloat) {
        let sway = 3 * sin(time * 1.9) + glee * 5 * sin(time * 8)
        let cone = from(x - 41, -20) {
            $0.curve(x - 44, -52, x - 40, -74, x - 30 + sway, -98)
            $0.curve(x - 8, -78, x + 18, -58, x + 31, -33)
            $0.curve(x + 8, -42, x - 18, -38, x - 41, -20)
            $0.close()
        }
        trace(cone, ground, 8)
        fill(cone, fill)
        trace(from(x - 42, -19) { $0.curve(x - 18, -38, x + 8, -42, x + 33, -32) }, ground, 15)
        trace(from(x - 42, -19) { $0.curve(x - 18, -38, x + 8, -42, x + 33, -32) }, shade(0.85), 9)
        // A feather
        at(x - 22, -38, turn: -58 + sway) {
            fill(from(0, 0) {
                $0.bend(14, -13, 36, -3)
                $0.bend(16, 8, 0, 0)
                $0.close()
            }, ink)
            line(2, 0, 26, -2, shade(0.45), 1.5)
        }
    }

    /// It is hard work to look innocent.
    func sweat(_ face: CGFloat, _ much: CGFloat) {
        if much < 0.05 { return }
        each(3) { drop in
            let way = mod(time * 1.1 + drop * 0.33, 1)
            disc(face - 78 - way * 16, -22 - 22 * sin(way * 3) + drop * 5 + way * 22, 3.2 * (1 - way * 0.5), ink.faded(much * (1 - way)))
        }
    }

    /// What he says: always the same thing. [seen] is how much of it is there, [says] whether he is saying it or about to.
    func boast(_ left: CGFloat, _ right: CGFloat, _ seen: CGFloat, _ says: Bool) {
        if seen < 0.02 { return }
        let middle = (left + right) / 2, half = (right - left) / 2
        at(left, -50, turn: pick(says, 1.6 * sin(time * 21), 0), wide: seen, high: seen) {
            at(-left, 50) {
                fill(through(left - 22, -34, left + 8, -70, left + 34, -60), ink)
                box(left, -112, right, -52, 22, ink)
                if says {
                    write("100 %", middle, -94, 20, ground)
                    box(middle - half + 16, -76, middle + half - 16, -64, 6, fill)
                    frame(middle - half + 16, -76, middle + half - 16, -64, 6, ground, 2.5)
                } else {
                    each(3) { dot in disc(middle - 20 + dot * 20, -82 - 5 * max(0, sin(time * 14 - dot)), 5, ground) }
                }
            }
        }
    }
}
