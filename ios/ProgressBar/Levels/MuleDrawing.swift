import UIKit

/// The mule of WrongOnPurpose, whose road is the bar, and the farmer who gives it orders. Drawn the same on Android, in MuleDrawing.kt.
extension Crayon {
    /// What does not move: hills, a fence, the stable the mule comes from, the crate of carrots it goes to, and the field under the road.
    func countryside(_ edge: CGFloat, _ reach: CGFloat, _ low: CGFloat) {
        fill(from(-edge, 8) {
            $0.to(-edge, -42)
            $0.curve(-edge * 0.6, -98, -edge * 0.3, -66, -edge * 0.1, -40)
            $0.curve(edge * 0.25, -112, edge * 0.55, -92, edge * 0.72, -46)
            $0.curve(edge * 0.82, -66, edge * 0.93, -68, edge, -58)
            $0.to(edge, 8)
            $0.close()
        }, shade(0.1))
        // A mill on the hill, and a few trees
        fill(through(reach * 0.5 - 12, -72, reach * 0.5 + 12, -72, reach * 0.5 + 8, -112, reach * 0.5 - 8, -112), shade(0.24))
        fill(through(reach * 0.5 - 11, -110, reach * 0.5, -124, reach * 0.5 + 11, -110), shade(0.36))
        each(4) { tree in
            let x = -reach * 0.56 + tree * 31, y = -62 + 7 * sin(tree * 2)
            line(x, y + 14, x, y, shade(0.26), 4)
            disc(x, y - 8, 11 - mod(tree, 2) * 3, shade(0.22))
        }
        // The fence
        for rail in [-36, -22] as [CGFloat] { line(-reach + 70, rail, reach - 30, rail, shade(0.2), 4) }
        each(12) { post in
            let x = -reach + 84 + post * (2 * reach - 128) / 11
            box(x - 4, -46, x + 4, -4, 2, shade(0.27))
        }
        // The stable
        box(-reach + 2, -48, -reach + 64, -6, 0, shade(0.3))
        fill(through(-reach - 6, -46, -reach + 33, -76, -reach + 72, -46), shade(0.46))
        box(-reach + 18, -38, -reach + 48, -6, 0, ground)
        box(-reach + 18, -24, -reach + 48, -6, 0, shade(0.42))
        line(-reach + 20, -22, -reach + 46, -8, shade(0.3), 3)
        // The carrots
        each(3) { one in carrot(reach - 41 + one * 13, -28 - mod(one, 2) * 4, -10 + one * 10, 1) }
        box(reach - 53, -30, reach - 3, -6, 2, ground)
        for plank in [-27, -15] as [CGFloat] { box(reach - 50, plank, reach - 6, plank + 9, 2, shade(0.52)) }
        // The field, its stones and its cabbages
        box(-edge, 14, edge, low + 4, 0, shade(0.07))
        each(16) { stone in
            let x = (mod(stone * 0.618, 1) * 2 - 1) * edge, y = 30 + mod(stone * 0.37, 1) * (low - 70)
            oval(x - 7 - mod(stone, 3) * 3, y - 4, x + 7 + mod(stone, 3) * 3, y + 4, shade(0.13))
        }
        each(17) { one in
            let x = (one - 8) * edge / 8
            disc(x - 11, low - 3, 15, shade(0.16))
            disc(x + 11, low - 3, 15, shade(0.16))
            disc(x, low - 7, 16, shade(0.25))
            arc(x, low - 7, 9, 200, 130, shade(0.14), 2.5)
        }
    }

    /// Its wings turn slowly.
    func wings(_ x: CGFloat) {
        each(4) { wing in
            at(x, -114, turn: time * 24 + wing * 90) {
                line(0, 0, 0, -34, shade(0.45), 2.5)
                box(1, -33, 9, -9, 1, shade(0.34))
            }
        }
        disc(x, -114, 3.5, shade(0.55))
    }

    /// Its point is there, and its leaves that way.
    func carrot(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ size: CGFloat) {
        at(x, y, turn: turn, wide: size, high: size) {
            each(3) { leaf in line(0, -15, (leaf - 1) * 7, -26 + 2 * abs(leaf - 1), shade(0.6), 4) }
            let root = from(-6.5, -14) { $0.curve(-6, -4, -2, 8, 0, 13); $0.curve(2, 8, 6, -4, 6.5, -14); $0.bend(0, -20, -6.5, -14); $0.close() }
            trace(root, ground, 5)
            fill(root, fill)
            line(-4, -8, 1, -8, ground.faded(0.4), 2)
            line(0, -2, 4, -2, ground.faded(0.4), 2)
        }
    }

    /// It looks to the right, its feet on the road. `walked` is how far it went, `pace` how fast, below 0 when it goes back; `no` is how hard
    /// it shakes its head, `cross` how much it was teased, and `eats` whether it has got there.
    func mule(_ x: CGFloat, _ walked: CGFloat, _ pace: CGFloat, _ no: CGFloat, _ cross: CGFloat, _ eats: Bool) {
        let hurry = min(1, abs(pace)), back = min(1, max(0, -pace)), coat = shade(0.58), dark = shade(0.3), breath = sin(time * 2)
        let trot = abs(sin(walked * 0.11)) * 5 * hurry, kick = cross * abs(sin(cross * 12))
        at(x, -8 - trot * 0.88, wide: 0.88, high: 0.88) {
            // Its tail chases a fly
            let swish = 10 * sin(time * 3.1) * max(0.25, sin(time * 0.7)) + 16 * back
            trace(from(-47, -62) { $0.bend(-64, -64, -66 - swish * 0.4, -40 + back * 10) }, coat, 6)
            oval(-73 - swish * 0.5, -44 + back * 10, -60 - swish * 0.5, -18 + back * 10, dark)
            // The legs of the other side, then those of this one
            each(4) { leg in
                let isNear = leg > 1.5, isFront = mod(leg, 2) == 1
                let hip = either(isFront, 29, -36) + either(isNear, 5, -4), swing = sin(walked * 0.11 + leg * 1.7) * 13 * hurry
                let foot = hip + swing + back * 9 - either(isFront, 0, kick * 30), lift = max(0, cos(walked * 0.11 + leg * 1.7)) * 7 * hurry + either(isFront, 0, kick * 20)
                let skin = pick(isNear, coat, shade(0.4))
                trace(from(hip, -44) { $0.bend(hip + 3, -22, foot, -5 - lift + trot) }, pick(isNear, ground, skin), either(isNear, 17, 10))
                trace(from(hip, -44) { $0.bend(hip + 3, -22, foot, -5 - lift + trot) }, skin, 10)
                box(foot - 7, -8 - lift + trot, foot + 7, -lift + trot, 3, dark)
            }
            at(0, -44, turn: -5 * back + 3 * kick) {
                at(0, 44) {
                    let trunk = from(-50, -58) {
                        $0.curve(-46, -86, -14, -72, 8, -74)
                        $0.curve(26, -78, 48, -84, 47, -58)
                        $0.curve(46, -36, 20, -28 - breath, -8, -29 - breath)
                        $0.curve(-36, -30, -54, -36, -50, -58)
                        $0.close()
                    }
                    trace(trunk, ground, 7)
                    fill(trunk, coat)
                    // What it carries: a blanket, and its fringe
                    let blanket = from(-24, -75) { $0.bend(-4, -71, 15, -75); $0.to(17, -46); $0.bend(-4, -41, -26, -46); $0.close() }
                    fill(blanket, fill)
                    line(-22, -66, 14, -66, ground.faded(0.45), 3)
                    line(-23, -56, 15, -56, ground.faded(0.45), 3)
                    each(6) { thread in line(-23 + thread * 7.6, -44, -23 + thread * 7.6, -39, fill, 3) }
                    // Its neck and its mane
                    each(6) { tuft in
                        let up = tuft / 5
                        disc(23 + up * 24, -80 - up * 38, 8, dark)
                    }
                    let neck = from(22, -66) {
                        $0.curve(32, -82, 40, -100, 48, -122)
                        $0.to(70, -106)
                        $0.curve(64, -88, 58, -64, 45, -48)
                        $0.close()
                    }
                    fill(neck, coat)
                    let chew = either(eats, 6 * sin(time * 15), 0)
                    at(58, -113, turn: 14 - 20 * back - 16 * cross + 11 * sin(time * 26) * no + either(eats, 42 + chew, 2 * breath)) { muleHead(back, no, cross, chew) }
                }
            }
        }
    }

    /// Around the top of its neck. It closes its eyes when it does not want to.
    private func muleHead(_ back: CGFloat, _ no: CGFloat, _ cross: CGFloat, _ chew: CGFloat) {
        let shout = max(back * 0.8, cross), dark = shade(0.3), pale = shade(0.9), twitch = 9 * sin(time * 21) * max(0, sin(time * 1.3) - 0.9) * 10
        for side in [1, 0] as [CGFloat] {
            at(-4 - side * -9, -15, turn: -14 + side * 24 - 46 * max(back, cross) + twitch * side) {
                oval(-9, -48, 9, 6, ground)
                oval(-6, -45, 6, 4, pick(side == 1, shade(0.42), shade(0.58)))
                oval(-3, -38, 3, -6, pick(side == 1, dark, fill))
            }
        }
        // Its lower jaw, and its teeth
        at(14, 10, turn: 20 * shout + abs(chew) * 1.4) {
            fill(from(-8, -4) { $0.curve(0, 12, 26, 16, 36, 10); $0.curve(40, 4, 34, -2, 26, -2); $0.close() }, shade(0.75))
            if shout > 0.15 { box(16, -5, 34, 2, 2, ink) }
        }
        let skull = from(-15, -8) {
            $0.curve(-10, -22, 12, -20, 24, -10)
            $0.curve(36, -3, 52, -2, 54, 8)
            $0.curve(55, 18, 42, 20, 30, 17)
            $0.curve(14, 15, -4, 20, -14, 8)
            $0.close()
        }
        trace(skull, ground, 6)
        fill(skull, shade(0.58))
        clip(29, -30, 60, 30) { fill(skull, pale) }
        disc(46, 5, 2.4, dark)
        if shout > 0.15 { box(30, 14, 50, 19, 2, ink) } else { trace(from(34, 13) { $0.bend(42, 16, 50, 12) }, dark, 2.5) }
        // A heavy eye under a stubborn brow
        disc(12, -6, 7.5, ink)
        disc(14 + cross * 2, -5, 3.4, ground)
        let lid = -14 + 7 * max(no, 0.45) + either(mod(time, 4.1) < 0.14, 8, 0) + 5 * no
        clip(3, -15, 21, lid) { disc(12, -6, 8, shade(0.42)) }
        line(4, lid, 20, lid + 2, ground, 2.5)
        // Its fringe
        each(3) { lock in line(-4 + lock * 4, -18, 3 + lock * 6, -12 + lock, dark, 5) }
    }

    /// The dust it raises as it digs its heels in.
    func muleDust(_ x: CGFloat, _ back: CGFloat) {
        if back < 0.05 { return }
        each(5) { puff in
            let way = mod(time * 2.3 + puff * 0.2, 1)
            disc(x + 44 + way * 34 - puff * 17, -12 - way * 15, 4 + way * 7, ink.faded(0.35 * back * (1 - way)))
        }
    }

    /// The farmer, seen down to his belt; the middle of his head is at 0. He holds up what the keys say, `isMinusLeft` telling the side;
    /// `turned` is what is left of the time he takes to turn them over, `shaky` how near he is to do it again.
    func farmer(_ low: CGFloat, _ isMinusLeft: Bool, _ turned: CGFloat, _ shaky: CGFloat, _ shout: CGFloat, _ hop: CGFloat, _ isLost: Bool) {
        let breath = sin(time * 2.1)
        // Shirt, then dungarees
        fill(from(-44, low) { $0.curve(-44, 46, -34, 28 - breath, 0, 28 - breath); $0.curve(34, 28 - breath, 44, 46, 44, low); $0.close() }, shade(0.48))
        for side in [-1, 1] as [CGFloat] {
            line(side * 20, 32, side * 17, 62, fill, 9)
            let hand = 24 + 3 * sin(time * 2.1 + side) - 9 * shout, tremble = 5 * sin(time * 41 + side) * shaky
            trace(from(side * 37, 50) { $0.bend(side * 76, 66, side * 80, hand) }, ground, 22)
            trace(from(side * 37, 50) { $0.bend(side * 76, 66, side * 80, hand) }, shade(0.48), 15)
            let isMinus = (side < 0) == isMinusLeft
            at(side * 80, hand, turn: side * 7 + tremble) {
                line(0, 4, 0, -24, shade(0.66), 5)
                at(0, -42, wide: abs(cos(turned * 3.1416))) {
                    disc(0, 0, 25, ground)
                    disc(0, 0, 21, shade(0.92))
                    line(-9, 0, 9, 0, ground, 6)
                    if !isMinus { line(0, -9, 0, 9, ground, 6) }
                }
                disc(0, 3, 9, shade(0.82))
            }
        }
        box(-25, 54, 25, low, 5, fill)
        box(-10, 66, 10, 80, 3, ground.faded(0.3))
        for side in [-1, 1] as [CGFloat] { disc(side * 17, 61, 3, ground) }
        // His head, which looks from one sign to the other when it is too much
        at(either(isLost, 3 * sin(time * 5), 0), -2 * shout, turn: either(isLost, 6 * sin(time * 5), 2 * breath)) {
            disc(0, 2, 30, ground)
            for side in [-1, 1] as [CGFloat] { disc(side * 25, 3, 6, shade(0.72)) }
            disc(0, 2, 25, shade(0.84))
            for side in [-1, 1] as [CGFloat] {
                disc(side * 9, -2, 2.8, ground)
                line(side * 14, -9 - 3 * shout, side * 5, -8 + 2 * shout, shade(0.4), 3.5)
            }
            oval(-7, 16 - 2 * shout, 7, 19 + 9 * shout, ground)
            fill(from(0, 9) {
                $0.curve(8, 7, 20, 10, 23, 19)
                $0.curve(14, 21, 5, 19, 0, 14)
                $0.curve(-5, 19, -14, 21, -23, 19)
                $0.curve(-20, 10, -8, 7, 0, 9)
                $0.close()
            }, shade(0.4))
            disc(0, 7, 6.5, shade(0.68))
            // His straw hat, which jumps
            at(0, -12 - hop * 20, turn: 14 * sin(hop * 9) * hop) {
                oval(-44, -7, 44, 8, ground)
                oval(-41, -5, 41, 6, shade(0.72))
                fill(from(-23, -1) { $0.curve(-24, -32, 24, -32, 23, -1); $0.close() }, shade(0.72))
                line(-21, -4, 21, -4, fill, 6)
            }
            if isLost {
                for side in [-1, 1] as [CGFloat] {
                    let way = mod(time * 1.4 + side * 0.25, 1)
                    disc(side * (32 + way * 14), -14 - 14 * sin(way * 3.1416) + way * 20, 4 * (1 - way * 0.5), fill.faded(1 - way))
                }
            }
        }
    }

    /// The order on its way to an ear.
    func order(_ x: CGFloat, _ y: CGFloat, _ isMinus: Bool, _ size: CGFloat) {
        each(2) { coat in
            let colour = pick(coat == 0, ground, ink), wide = (13 - coat * 6) * size
            line(x - 10 * size, y, x + 10 * size, y, colour, wide)
            if !isMinus { line(x, y - 10 * size, x, y + 10 * size, colour, wide) }
        }
    }
}
