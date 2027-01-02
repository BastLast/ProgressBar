import UIKit

/// The pool of SwappedDigits, whose water is the bar, and its bathers. Drawn the same on Android, in PoolDrawing.kt.
extension Crayon {
    /// What does not move: the tiles of the floor, the parasol, the towel, and the tower the digits dive from, whose `board` is that high.
    func poolside(_ edge: CGFloat, _ low: CGFloat, _ board: CGFloat) {
        box(-edge, 150, edge, low + 4, 0, shade(0.09))
        line(-edge, 150, edge, 150, shade(0.24), 3)
        line(-edge, 184, edge, 184, shade(0.16), 2)
        each(13) { tile in
            let x = (tile - 6) * 78
            line(x * 0.9, 152, x, 183, shade(0.16), 2)
            line(x + 42, 185, x * 1.2 + 48, low, shade(0.16), 2)
        }
        // The parasol, in the back
        line(238, -104, 238, 150, shade(0.34), 5)
        each(5) { part in
            let x = 178 + part * 24
            fill(from(238, -116) {
                $0.bend(x + 4 - (2 - part) * 8, -106, x, -70)
                $0.bend(x + 12, -62, x + 24, -70)
                $0.bend(x + 20 - (2 - part) * 8, -106, 238, -116)
                $0.close()
            }, pick(mod(part, 2) == 0, fill, shade(0.8)))
        }
        disc(238, -117, 4, shade(0.5))
        // The tower, its board and its steps
        for side in [-1, 1] as [CGFloat] { line(side * 66, board + 5, side * 66, 150, shade(0.4), 7) }
        line(96, board + 5, 96, 150, shade(0.4), 5)
        each(14) { rung in if 146 - rung * 20 > board + 12 { line(66, 146 - rung * 20, 96, 146 - rung * 20, shade(0.4), 4) } }
        box(-108, board, 108, board + 9, 4, shade(0.62))
        // A towel, and slippers that wait
        fill(through(-262, 176, -168, 176, -184, 206, -282, 206), shade(0.3))
        each(3) { stripe in fill(through(-250 + stripe * 30, 176, -240 + stripe * 30, 176, -258 + stripe * 31, 206, -269 + stripe * 31, 206), shade(0.5)) }
        each(4) { shoe in
            let x = 130 + shoe * 15 + either(shoe > 1, 14, 0), y = 178 + 3 * sin(shoe * 2.3)
            oval(x - 5, y, x + 5, y + 19, pick(shoe > 1, fill, shade(0.75)))
            line(x - 4, y + 8, x, y + 4, ground, 2.5)
            line(x + 4, y + 8, x, y + 4, ground, 2.5)
        }
    }

    /// He sees to it that all goes well; he is asleep.
    func lifeguard(_ x: CGFloat) {
        let breath = sin(time * 1.7)
        for side in [-1, 1] as [CGFloat] { line(x + side * 17, -44, x + side * 27, 150, shade(0.4), 5) }
        each(4) { rung in line(x - 20 - rung * 2, -24 + rung * 40, x + 20 + rung * 2, -24 + rung * 40, shade(0.4), 4) }
        box(x - 28, -50, x + 28, -42, 3, shade(0.55))
        line(x - 24, -50, x - 26, -84, shade(0.55), 5)
        // His legs hang, his arms are crossed, his head nods
        for side in [-1, 1] as [CGFloat] {
            trace(from(x + 2 + side * 6, -54) { $0.bend(x + 24 + side * 5, -58, x + 22 + side * 6, -30) }, ground, 11)
            trace(from(x + 2 + side * 6, -54) { $0.bend(x + 24 + side * 5, -58, x + 22 + side * 6, -30) }, shade(0.8), 7)
        }
        fill(from(x - 17, -50) {
            $0.curve(x - 21, -92 - breath, x + 15, -92 - breath, x + 13, -50)
            $0.close()
        }, fill)
        line(x - 8, -70, x + 10, -66, ground, 11)
        line(x - 8, -70, x + 10, -66, shade(0.8), 7)
        at(x + 2, -90 - breath, turn: 12 + 5 * breath) {
            disc(0, 0, 15, ground)
            disc(0, 0, 12, shade(0.88))
            box(1, -4, 6, 1.5, 2, ground)
            box(7.5, -4, 12.5, 1.5, 2, ground)
            line(-10, -3, 8, -3, ground, 2)
            oval(6, 4, 9 + breath, 7 + breath, ground)
            fill(from(-13, -5) { $0.curve(-13, -19, 11, -19, 12, -7); $0.close() }, ink)
            line(4, -7, 19, -6, ink, 4)
        }
    }

    /// Where the water ends, and how steep it is there: a pool that is full has a wall instead.
    private func slant(_ full: CGFloat) -> CGFloat { 34 * min(1, (1 - full) * 7) }

    /// Seen from the side. Of what moves, `rolled` is how far it has gone, on wheels if it has some.
    func pool(_ reach: CGFloat, _ rolled: CGFloat, _ isOnWheels: Bool) {
        if isOnWheels {
            each(4) { wheel in
                let x = (wheel - 1.5) * reach * 0.56
                fill(through(x - 16, 82, x + 16, 82, x + 5, 132, x - 5, 132), shade(0.34))
                at(x, 132, turn: rolled / 17 * 57.3) {
                    disc(0, 0, 17, shade(0.55))
                    disc(0, 0, 11, shade(0.16))
                    line(-10, 0, 10, 0, shade(0.55), 4)
                    line(0, -10, 0, 10, shade(0.55), 4)
                }
            }
        } else {
            each(6) { foot in box((foot - 2.5) * reach * 0.36 - 7, 80, (foot - 2.5) * reach * 0.36 + 7, 150, 2, shade(0.28)) }
        }
        box(-reach - 15, 0, reach + 15, 88, 12, shade(0.34))
        for side in [-1, 1] as [CGFloat] { box(side * (reach + 10) - 5, -18, side * (reach + 10) + 5, 40, 5, shade(0.34)) }
        box(-reach - 5, -2, reach + 5, 78, 6, shade(0.16))
        each(3) { row in line(-reach - 4, 24 + row * 18, reach + 4, 24 + row * 18, ground.faded(0.5), 2) }
        each(25) { tile in line((tile - 12) * reach / 12.3, 9, (tile - 12) * reach / 12.3, 77, ground.faded(0.5), 2) }
    }

    /// Over who is in it, up to where it stands; its front rolls over, in `foam`.
    func water(_ reach: CGFloat, _ full: CGFloat, _ foam: UIColor) {
        let front = -reach + 2 * reach * full, slant = slant(full), swell = 3 * sin(time * 2.4) * min(1, slant / 20)
        let body = from(-reach - 5, 0) {
            $0.to(front + 5 - min(5, slant), 0)
            $0.curve(front + 5 - slant * 0.1, 26, front + 5 - slant * 0.8 + swell, 34, front + 5 - slant + swell, 76)
            $0.to(-reach - 5, 76)
            $0.close()
        }
        fill(body, fill.faded(0.46))
        // Small waves, seen through it
        each(7) { ray in
            let x = -reach + 40 + mod(ray * 109 + time * 7, 2 * reach - 60)
            if x < front - 50 { line(x, 62 - mod(ray, 3) * 13, x + 22, 62 - mod(ray, 3) * 13, ink.faded(0.28), 2.5) }
        }
        if slant > 4 {
            each(8) { drop in
                let along = drop / 7
                disc(front + 4 - slant * power(along, 0.8) + swell * along, 12 + along * 59, 6 - mod(drop, 3) * 1.4 + 0.9 * sin(time * 5 + drop * 2), foam)
            }
        }
    }

    /// Somebody in the water, which is over the chin: `kind` is how they enjoy it, `seen` how much of them is out, `up` how far they jump.
    func swimmer(_ x: CGFloat, _ kind: CGFloat, _ seen: CGFloat, _ up: CGFloat) {
        let bob = 1.8 * sin(time * 2.6 + kind * 1.9) + (1 - seen) * 34 - up, kick = sin(time * 7 + kind * 2)
        let skin = shade(0.72 + 0.1 * mod(kind, 3))
        if mod(kind, 5) == 2 {
            // Upside down
            for side in [-1, 1] as [CGFloat] {
                line(x + side * 5, 14 + bob, x + side * (7 + kick * 2), -18 + bob, ground, 12)
                line(x + side * 5, 14 + bob, x + side * (7 + kick * 2), -18 + bob, skin, 8)
                oval(x + side * (10 + kick * 2) - 7, -24 + bob, x + side * (10 + kick * 2) + 7, -16 + bob, skin)
            }
            box(x - 9, 12 + bob, x + 9, 42 + bob, 6, skin)
            box(x - 10, 11 + bob, x + 10, 24 + bob, 4, ink)
            line(x - 8, 38 + bob, x - 17, 54 + bob, skin, 6)
            line(x + 8, 38 + bob, x + 17, 54 + bob, skin, 6)
            disc(x, 50 + bob, 8, skin)
            return
        }
        for side in [-1, 1] as [CGFloat] {
            line(x + side * 4, 36 + bob, x + side * 6 + kick * side * 4, 57 + bob, skin, 7)
            trace(from(x + side * 8, 12 + bob) { $0.bend(x + side * 20, 12 + bob, x + side * 17, 5 + bob - kick * side * 3) }, skin, 6)
        }
        box(x - 9, 8 + bob, x + 9, 32 + bob, 6, skin)
        box(x - 9, 24 + bob, x + 9, 38 + bob, 4, pick(mod(kind, 2) == 0, ink, shade(0.4)))
        disc(x, -14 + bob, 14, ground)
        disc(x, -14 + bob, 11, skin)
        fill(from(x - 12, -16 + bob) { $0.curve(x - 12, -32 + bob, x + 12, -32 + bob, x + 12, -16 + bob); $0.close() }, pick(mod(kind, 3) == 0, fill, pick(mod(kind, 3) == 1, ink, shade(0.45))))
        for side in [-1, 1] as [CGFloat] { disc(x + side * 4, -12 + bob, 1.9, ground) }
        if mod(kind, 5) == 3 { trace(from(x + 7, -2 + bob) { $0.bend(x + 17, 0 + bob, x + 16, -26 + bob) }, fill, 4) }
    }

    /// A rubber duck, its beak on the bottom until the water comes.
    func duck(_ x: CGFloat, _ afloat: CGFloat, _ up: CGFloat) {
        at(x, 61 - 67 * afloat - up + 1.8 * sin(time * 2.3) * afloat, turn: 27 * (1 - afloat) + 7 * sin(time * 1.7) * afloat) {
            fill(through(-19, 2, -27, -13, -8, -6), fill)
            oval(-20, -8, 19, 12, fill)
            disc(10, -14, 11, fill)
            fill(through(19, -17, 29, -12, 19, -9), ink)
            disc(13, -17, 2.2, ground)
            arc(-2, 1, 7, 10, 150, ground.faded(0.5), 2.5)
        }
    }

    /// The one free place: a rubber ring, which lies on the bottom until the water comes.
    func rubberRing(_ x: CGFloat, _ afloat: CGFloat, _ isBehind: Bool) {
        let y = -4 + (1 - afloat) * 66 + 1.5 * sin(time * 2.6) * afloat
        at(x, y, turn: 4 * sin(time * 1.9) * afloat) {
            if isBehind {
                oval(-23, -13, 23, 5, ground)
                oval(-20, -10, 20, 2, shade(0.7))
                oval(-11, -7, 11, -1, ground)
            } else {
                let front = from(-20, -4) {
                    $0.curve(-20, 13, 20, 13, 20, -4)
                    $0.curve(16, 3, -16, 3, -20, -4)
                    $0.close()
                }
                trace(front, ground, 5)
                fill(front, ink)
                clip(-5, -3, 5, 12) { fill(front, fill) }
            }
        }
    }

    /// A digit that came to bathe, in its cap and its goggles: it looks at the other one, `look` being from -1 to 1. Its feet
    /// hang as it is `held`.
    func bather(_ digit: String, _ look: CGFloat, _ down: CGFloat, _ held: CGFloat, _ body: UIColor, _ cap: UIColor) {
        let shiver = sin(time * 19) * max(0, sin(time * 0.9 + look)) * 0.7 * (1 - held)
        let tap = max(0, sin(time * 6 - look)) * max(0, sin(time * 1.1 + look * 1.6)) * (1 - held)
        for side in [-1, 1] as [CGFloat] {
            let swing = sin(time * 11 + side) * 7 * held, lift = either(side * look > 0, tap * 4, 0)
            line(side * 11, 32, side * 12 + swing, 44 - lift + held * 8, body, 6)
            oval(side * 15 - 9 + swing, 41 - lift + held * 8, side * 15 + 9 + swing, 49 - lift + held * 8, body)
        }
        at(shiver, 0, turn: look * 3 * sin(time * 1.3)) {
            write(digit, 0, 0, 100, body)
            let hood = from(-25, -29) { $0.curve(-27, -60, 27, -60, 25, -29); $0.bend(0, -37, -25, -29); $0.close() }
            trace(hood, ground, 6)
            fill(hood, cap)
            line(-15, -43, 15, -43, ground.faded(0.35), 3)
            let isShut = mod(time + look * 1.3, 3.7) < 0.13
            line(-23, -26, 23, -26, ground, 5)
            for side in [-1, 1] as [CGFloat] {
                disc(side * 10.5, -26, 11, ground)
                disc(side * 10.5, -26, 8.7, cap)
                disc(side * 10.5, -26, 6.3, pick(isShut, shade(0.55), shade(1)))
                if !isShut { disc(side * 10.5 + look * 2.6, -26 + down * 2.6, 3.2, ground) }
            }
        }
    }

    /// What a dive throws up, `age` seconds ago.
    func splash(_ x: CGFloat, _ age: CGFloat, _ foam: UIColor) {
        let left = 1 - age / 0.8
        if left <= 0 { return }
        each(3) { jet in
            let lean = (jet - 1) * 24, high = (92 - 30 * abs(jet - 1)) * sin(min(1, age * 2.2) * 3.14)
            fill(from(x - 15 + lean * 0.5, -4) {
                $0.bend(x + lean * 0.6, -high * 0.5, x + lean * 1.5, -6 - high)
                $0.bend(x + lean * 0.9 + 6, -high * 0.5, x + 15 + lean * 0.5, -4)
                $0.close()
            }, pick(jet == 1, foam, fill))
        }
        each(14) { drop in
            let way = (drop - 6.5) * 21
            disc(x + way * age * 1.7, -8 - age * (330 - abs(way) * 1.2 - mod(drop, 3) * 50) + 520 * age * age, 5.5 - mod(drop, 3) * 1.3, pick(mod(drop, 2) == 0, foam, fill))
        }
    }
}
