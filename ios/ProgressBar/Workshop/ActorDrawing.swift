import UIKit

/// What an actor is doing at this instant.
private struct Acting {
    let isHappy, isSurprised, isAsleep: Bool
    /// From 0 to 1: how far it has fallen asleep, and what is left of its start.
    let doze, start: CGFloat
    /// How high it is off the ground, and how flat it is.
    let hop, squash: CGFloat
    /// Where its legs are in their stride, and how wide that is.
    let step, stride: CGFloat
    let isBlinking: Bool
    let lookX, lookY: CGFloat
}

/// The characters of the game, for the levels of its players. Drawn the same on Android, in ActorDrawing.kt.
extension Crayon {
    /// One of them in the square from -50 to 50, its feet at 46, looking to the right: `since` is how long it has been in this mood, in
    /// seconds, `walk` how far it has gone on foot, and `gaze` where it looks, from -1 to 1 both ways.
    func actor(_ name: String, _ mood: String, _ since: CGFloat, _ walk: CGFloat, _ gaze: CGPoint) {
        let isHappy = mood == "happy", isSurprised = mood == "surprised", isAsleep = mood == "asleep"
        let falls = min(1, max(0, since / 0.8)), leaps = min(1, max(0, since / 0.34)), jig = abs(sin(time * 5.5))
        let breath = sin(time * either(isAsleep, 1.7, 2.2))
        let a = Acting(
            isHappy: isHappy, isSurprised: isSurprised, isAsleep: isAsleep,
            doze: either(isAsleep, falls * falls * (3 - 2 * falls), 0), start: either(isSurprised, max(0, 1 - since / 0.9), 0),
            hop: either(isSurprised, 6 * sin(leaps * 3.1416), either(isHappy, 5 * jig, 0)),
            squash: either(isSurprised, -0.03 * sin(leaps * 3.1416), either(isHappy, 0.05 * (1 - jig), either(isAsleep, 0.016, 0.01) * (1 + breath))),
            step: walk * 0.15, stride: min(1, abs(walk) / 12), isBlinking: mod(time, 3.7) < 0.13,
            lookX: min(1, max(-1, gaze.x)), lookY: min(1, max(-1, gaze.y))
        )
        // Smaller than the square, which a hop must not leave
        at(0, 46 - a.hop, wide: 0.92 * (1 + a.squash * 0.6), high: 0.92 * (1 - a.squash)) {
            at(0, -46) {
                switch name {
                case "mouse": mouseActor(a)
                case "snail": snailActor(a, walk)
                case "penguin": penguinActor(a)
                case "crab": crabActor(a)
                case "mole": moleActor(a)
                case "fox": foxActor(a)
                case "mule": muleActor(a)
                case "bear": bearActor(a)
                case "puppet": puppetActor(a)
                default: catActor(a)
                }
            }
        }
        if isAsleep { snores(a) }
    }

    // MARK: What they share

    private func slide(_ from: CGFloat, _ to: CGFloat, _ share: CGFloat) -> CGFloat { from + (to - from) * share }

    /// A flat part, cut out from what is behind it.
    private func part(_ path: UIBezierPath, _ colour: UIColor, _ edge: CGFloat = 5) {
        trace(path, ground, edge)
        fill(path, colour)
    }

    private func limb(_ path: UIBezierPath, _ colour: UIColor, _ width: CGFloat) {
        trace(path, ground, width + 5)
        trace(path, colour, width)
    }

    /// From a hip to the ground, a foot at its end.
    private func leg(_ a: Acting, _ hip: CGFloat, _ top: CGFloat, _ phase: CGFloat, _ width: CGFloat, _ colour: UIColor, _ shoe: UIColor) {
        let low = 45 - width / 2, swing = sin(a.step + phase) * 7 * a.stride, lift = max(0, cos(a.step + phase)) * 5 * a.stride, high = min(top, low - 1)
        limb(from(hip, high) { $0.bend(hip + swing * 0.2, (high + low - lift) / 2, hip + swing, low - lift) }, colour, width)
        line(hip + swing, low - lift, hip + swing + 3, low - lift, shoe, width)
    }

    /// Round while it is open, a line bent up for joy or down for sleep otherwise.
    private func eye(_ a: Acting, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ white: UIColor, _ dark: UIColor, _ edge: CGFloat = 1.6) {
        if a.isHappy {
            arc(x, y + size * 0.45, size * 0.9, 198, 144, dark, size * 0.45)
        } else if a.doze > 0.5 || a.isBlinking && !a.isSurprised {
            arc(x, y - size * 0.4, size * 0.9, 25, 130, dark, size * 0.4)
        } else {
            let round = size * either(a.isSurprised, 1.2, 1), lid = 1 - a.doze, pupil = size * either(a.isSurprised, 0.34, 0.55)
            at(x, y, high: lid) {
                disc(0, 0, round + edge, dark)
                disc(0, 0, round, white)
                let eyeX = a.lookX * (round - pupil) * 0.8, eyeY = a.lookY * (round - pupil) * 0.7
                oval(eyeX - pupil, eyeY - pupil * 1.15, eyeX + pupil, eyeY + pupil * 1.15, dark)
            }
        }
    }

    /// A smile, which opens for joy; an "o" for a surprise, or for a deep sleep.
    private func mouth(_ a: Acting, _ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ dark: UIColor) {
        if a.isHappy {
            fill(from(x - wide, y - 1) { $0.bend(x, y + 1, x + wide, y - 1); $0.curve(x + wide * 0.8, y + wide * 1.3, x - wide * 0.8, y + wide * 1.3, x - wide, y - 1); $0.close() }, dark)
        } else if a.isSurprised {
            oval(x - wide * 0.45, y - wide * 0.3, x + wide * 0.45, y + wide * 0.9, dark)
        } else if a.isAsleep {
            let open = wide * (0.3 + 0.1 * sin(time * 1.7))
            oval(x - open, y - open * 0.5, x + open, y + open * 1.2, dark)
        } else {
            trace(from(x - wide * 0.8, y) { $0.bend(x, y + wide * 0.9, x + wide * 0.8, y) }, dark, 2.4)
        }
    }

    /// What a start draws in the air, over a head.
    private func rays(_ a: Acting, _ x: CGFloat, _ y: CGFloat, _ turn: CGFloat) {
        if !a.isSurprised { return }
        let far = 2.5 * (1 - a.start)
        at(x, y, turn: turn) {
            for way in [-32, 0, 32] as [CGFloat] { at(0, 0, turn: way) { line(0, -5 - far, 0, -12 - far, fill, 3.4) } }
        }
    }

    /// Two z go up, one after the other.
    private func snores(_ a: Acting) {
        each(2) { letter in
            let way = mod(time * 0.36 + letter * 0.5, 1), size = 3.2 + way * 3
            let x = 32 + way * 7 + 2 * sin(way * 7), y = -10 - way * 30, seen = a.doze * min(1, way * 6) * min(1, (1 - way) * 3)
            let z = through(x - size, y - size, x + size, y - size, x - size, y + size, x + size, y + size, isClosed: false)
            trace(z, ground.faded(seen), 7)
            trace(z, fill.faded(seen), 3.2)
        }
    }

    // MARK: Each of them

    /// That of the bar it sleeps on, on its feet.
    private func catActor(_ a: Acting) {
        let down = 13 * a.doze, arch = either(a.isSurprised, 3, 0), wag = sin(time * either(a.isHappy, 7, 1.9)) * either(a.isHappy, 6, 3) * (1 - a.doze)
        let far = shade(0.62)
        leg(a, -20, 26 + down, 3.1, 8, far, far)
        leg(a, 13, 26 + down, 0, 8, far, far)
        if !a.isAsleep {
            limb(from(-28, 18) { $0.curve(-46, 20, -46, 0, -38 + wag * 0.5, -10); $0.bend(-33 + wag, -18, -39 + wag * 1.6, -26) }, ink, either(a.isSurprised, 12, 7.5))
        }
        leg(a, -26, 26 + down, 0, 8, ink, ink)
        leg(a, 19, 26 + down, 3.1, 8, ink, ink)
        part(from(-34, 22 + down) {
            $0.curve(-36, 4 + down - arch, -20, 4 + down - arch * 2, -4, 5 + down - arch * 2)
            $0.curve(12, 7 + down - arch, 26, 2 + down, 27, 18 + down)
            $0.curve(27, 33 + down, 12, 33 + down, 0, 33 + down)
            $0.curve(-20, 33 + down, -33, 37 + down * 0.7, -34, 22 + down)
            $0.close()
        }, ink)
        each(3) { one in line(-26 + one * 7, 7 + down - arch * 1.4, -24 + one * 7, 16 + down - arch, ground, 3) }
        if a.isAsleep { limb(from(-31, 38) { $0.curve(-34, 46, -16, 43, -2 + 2 * sin(time * 1.1), 41) }, ink, 7.5) }
        at(14, -7 + 24 * a.doze + sin(time * 2.2) * 0.6, turn: 3 * sin(time * 1.3) * (1 - a.doze) + 7 * a.doze, wide: 0.8, high: 0.8) { catHead(a) }
        rays(a, -14, -30, -32)
    }

    private func catHead(_ a: Acting) {
        part(from(-29, 2) {
            $0.curve(-31, -8, -31, -30, -27, -42)
            $0.bend(-25, -46, -21, -42)
            $0.to(-9, -26)
            $0.bend(0, -28, 9, -26)
            $0.to(21, -42)
            $0.bend(25, -46, 27, -42)
            $0.curve(31, -30, 31, -8, 29, 2)
            $0.curve(28, 18, 13, 23, 0, 23)
            $0.curve(-13, 23, -28, 18, -29, 2)
            $0.close()
        }, ink, 6)
        for side in [-1, 1] as [CGFloat] {
            line(side * 21, -33, side * 18, -26, ground, 4)
            for whisker in [-1, 1] as [CGFloat] {
                line(side * 20, 9 + whisker * 2, side * 39, 8 + whisker * 6, ground, 5)
                line(side * 29, 8.6 + whisker * 4, side * 40, 8 + whisker * 6, ink, 2)
            }
            eye(a, side * 12.5, -2, 8.5, fill, ground, 2)
        }
        for mark in [-1, 0, 1] as [CGFloat] { line(mark * 7, -21, mark * 6, -14 + 3 * (1 - abs(mark)), ground, 3.2) }
        fill(from(-4, 7.5) { $0.bend(0, 6, 4, 7.5); $0.to(0, 11.5); $0.close() }, ground)
        mouth(a, 0, 14, 6.5, ground)
    }

    /// The thief of the cheese.
    private func mouseActor(_ a: Acting) {
        let grey = shade(0.65), down = 4 * a.doze, sniff = sin(time * 9) * max(0, sin(time * 1.3)) * (1 - a.doze), perk = either(a.isSurprised, 3, 0)
        limb(from(-27, 38) {
            $0.curve(-42, 44 - 2 * a.doze, -47, 30 + 10 * a.doze, -40, slide(14, 40, a.doze) - 8 * a.start)
            $0.bend(-36, slide(2, 41, a.doze) + 3 * sin(time * 3), -44 + 14 * a.doze, slide(-6, 43, a.doze))
        }, grey, 4)
        disc(21, -7 + down - perk, 12.5, ground)
        disc(21, -7 + down - perk, 10, shade(0.6))
        each(4) { foot in leg(a, -20 + foot * 9 + either(foot > 1.5, 6, 0), 36, foot * 1.7, 6, grey, grey) }
        part(from(-31, 28 + down) {
            $0.curve(-32, 4 + down, -10, -4 + down, 8, 0 + down)
            $0.curve(26, 2 + down, 33, 15, 43, 25 + down * 0.5)
            $0.curve(47, 31, 34, 38 + down * 0.8, 14, 39 + down * 0.8)
            $0.curve(-8, 40 + down * 0.8, -31, 41 + down * 0.8, -31, 28 + down)
            $0.close()
        }, ink)
        at(1, -5 + down - perk, turn: -14 * a.doze) {
            disc(0, 0, 17.5, ground)
            disc(0, 0, 15, ink)
            disc(0, 0, 10.5, ground)
            disc(0, 0, 8.8, fill)
        }
        eye(a, 24, 15 + down * 0.6, 4.8, ink, ground, 2)
        for whisker in [-1, 0, 1] as [CGFloat] { line(33, 25 + sniff, 22, 25 + whisker * 4 + sniff, shade(0.5), 1.6) }
        mouth(a, 30.5, 31.5, 4, ground)
        disc(42.5, 25 + down * 0.5 + sniff, 6, ground)
        disc(42.5, 25 + down * 0.5 + sniff, 4.4, fill)
        rays(a, 33, -2, 38)
    }

    /// In its shell at the first fright, where it goes on looking.
    private func snailActor(_ a: Acting, _ walk: CGFloat) {
        let crawl = sin(walk * 0.3) * a.stride, out = either(a.isSurprised, max(0, a.start * 3 - 2), 1)
        if out > 0.05 {
            at(-4, 45, wide: out * (1 + crawl * 0.04), high: 0.5 + out / 2) { at(4, -45) { snailBody(a, walk, crawl) } }
        }
        at(-11 - crawl, 43, turn: crawl * 3 + 4 * a.doze + 4 * sin(time * 50) * a.start) {
            part(from(-31, -4) {
                $0.curve(-50, -34, -24, -66, 4, -61)
                $0.curve(34, -56, 42, -20, 23, -4)
                $0.bend(0, 2, -31, -4)
                $0.close()
            }, fill)
            let spiral = from(22, -22) {
                $0.curve(28, -44, 8, -56, -8, -53)
                $0.curve(-28, -49, -30, -22, -13, -14)
                $0.curve(4, -8, 16, -22, 10, -33)
                $0.curve(4, -43, -14, -40, -13, -29)
                $0.curve(-12, -22, -3, -22, -2, -28)
            }
            trace(spiral, onFill, 4)
            if a.isSurprised && out < 0.35 {
                oval(-7, -33, 30, -3, ground)
                for side in [-1, 1] as [CGFloat] {
                    disc(12 + side * 7.5, -18, 6.5, ink)
                    disc(13 + side * 7.5 + a.lookX * 2, -18 + a.lookY * 2, 2.8, ground)
                }
            }
        }
        rays(a, 24, -6, 34)
    }

    private func snailBody(_ a: Acting, _ walk: CGFloat, _ crawl: CGFloat) {
        let nod = sin(time * 1.6) + crawl * 1.4 + 11 * a.doze, high = either(a.isHappy, 1.15, 1 - 0.75 * a.doze)
        snailHorn(a, 29, -1 + nod, 1.5, -18 * high, shade(0.6))
        part(from(-47, 45) {
            $0.curve(-36, 37, -20, 32, -4, 32)
            $0.curve(14, 32, 17, 24, 20, 10 + nod)
            $0.curve(22, -6 + nod, 46, -7 + nod, 47, 10 + nod)
            $0.curve(47, 24 + nod * 0.5, 41, 36, 38, 45)
            $0.close()
        }, ink)
        snailHorn(a, 37, -1 + nod, 5, -17 * high, ink)
        mouth(a, 39, 14 + nod, 4.6, ground)
        disc(28.5, 13 + nod, 3, shade(0.6))
        // The folds of its foot run backwards
        each(5) { fold in
            let x = -32 + mod(fold * 13 - walk, 65)
            if x < 30 { line(x, 41.5, x + 3, 38, shade(0.55), 2) }
        }
    }

    private func snailHorn(_ a: Acting, _ x: CGFloat, _ y: CGFloat, _ across: CGFloat, _ up: CGFloat, _ colour: UIColor) {
        let tipX = x + across + sin(time * 2.1 + across) * 1.6 * (1 - a.doze), tipY = y + up
        trace(from(x, y + 5) { $0.bend(x + across * 0.2, y + up * 0.5, tipX, tipY) }, colour, 3.6)
        disc(tipX, tipY, 8, ground)
        disc(tipX, tipY, 6.3, colour)
        if a.isHappy {
            arc(tipX, tipY + 1.6, 3.2, 200, 140, ground, 2)
        } else if a.isBlinking || a.doze > 0.4 {
            line(tipX - 3, tipY + 0.5, tipX + 3, tipY + 0.5, ground, 2)
        } else {
            disc(tipX + 0.6 + a.lookX * 2, tipY + a.lookY * 2, 2.8, ground)
        }
    }

    /// One of those of the mirror of ice, in its scarf.
    private func penguinActor(_ a: Acting) {
        let isDark = on.isInkDark, coat = pick(isDark, ink, shade(0.42)), belly = pick(isDark, ground, ink), face = 2.4 + a.lookX * 2.2
        let flap = either(a.isHappy, 9 + 5 * sin(time * 17), either(a.isSurprised, 12, 0)), waddle = sin(a.step) * 7 * a.stride
        for side in [-1, 1] as [CGFloat] {
            let lift = max(0, side * cos(a.step)) * 5 * a.stride
            oval(side * 12 - 12 + 2, 38 - lift, side * 12 + 12 + 2, 46.5 - lift, fill)
        }
        at(0, 40, turn: waddle + 5 * a.doze, wide: 1.72, high: 1.72 - 0.1 * a.doze) {
            for side in [-1, 1] as [CGFloat] {
                part(from(side * 12, -29) {
                    $0.bend(side * (20 + flap * 0.4), -26 - flap * 0.6, side * (20 + flap * 0.35), -11 - flap * 1.5)
                    $0.bend(side * 15, -11, side * 12, -18)
                    $0.close()
                }, coat, 4)
            }
            part(from(0, -47) {
                $0.curve(15, -47, 15, -34, 16, -24)
                $0.curve(18, -6, 11, -1, 0, -1)
                $0.curve(-11, -1, -18, -6, -16, -24)
                $0.curve(-15, -34, -15, -47, 0, -47)
                $0.close()
            }, coat, 4)
            fill(from(1.5, -24) { $0.curve(12, -24, 13, -4, 1, -4); $0.curve(-11, -4, -9, -24, 1.5, -24); $0.close() }, belly)
            at(face, 1.2 * a.lookY + 2 * a.doze) {
                fill(from(0, -38) { $0.curve(3, -44, 12, -43, 11, -35); $0.curve(10, -28, 4, -27, 0, -27); $0.curve(-4, -27, -10, -28, -11, -35); $0.curve(-12, -43, -3, -44, 0, -38); $0.close() }, belly)
                for side in [-1, 1] as [CGFloat] { penguinEye(a, side * 5.2, -36.5, pick(isDark, ink, ground)) }
                part(through(-4, -33.5, 4, -33.5, 1.5, -28.5), fill, 1.6)
                if a.isHappy || a.isSurprised { fill(through(-3, -30.5, 3.4, -30.5, 1, -26), ground); line(-2.4, -29.6, 1, -26.6, fill, 1.4) }
            }
            // A scarf tells it from the ice
            line(-12.5, -25, 12.5, -25, ground, 7.5)
            at(-9, -24, turn: 16 + 6 * sin(time * 2.4) + 20 * a.stride) { box(-3.5, 0, 3.5, 11, 1.5, ground); box(-2.3, 0, 2.3, 10, 1, fill) }
            line(-12.5, -25, 12.5, -25, fill, 5)
        }
        rays(a, 26, -24, 46)
    }

    /// All in the pupil, as its face is white.
    private func penguinEye(_ a: Acting, _ x: CGFloat, _ y: CGFloat, _ dark: UIColor) {
        if a.isHappy {
            arc(x, y + 1.2, 2.6, 200, 140, dark, 1.6)
        } else if a.doze > 0.5 || a.isBlinking && !a.isSurprised {
            arc(x, y - 1.2, 2.6, 25, 130, dark, 1.5)
        } else if a.isSurprised {
            ring(x, y, 3.1, dark, 1.3)
            disc(x + a.lookX, y + a.lookY, 1.1, dark)
        } else {
            oval(x - 2, y - 2.6 * (1 - a.doze), x + 2, y + 2.6 * (1 - a.doze), dark)
        }
    }

    /// The one that cuts the bar out of the sand.
    private func crabActor(_ a: Acting) {
        let down = 6 * a.doze, skin = shade(0.5), rock = sin(a.step) * 2 * a.stride
        for side in [-1, 1] as [CGFloat] {
            each(3) { one in
                let lift = max(0, sin(a.step * 1.4 + one * 2.1 + side)) * 5 * a.stride, foot = side * (25 + one * 8.5)
                limb(from(side * 15, 28 + down) { $0.to(side * (25 + one * 6.5), 22 + one * 4 + down - lift); $0.to(foot + side * 2, 44 - lift) }, skin, 4)
            }
            let tipX = side * 9.5 + rock, tipY = slide(-13 - either(a.isSurprised, 4, 0), 6, a.doze) + sin(time * 2.2 + side)
            limb(from(side * 8, 12 + down) { $0.to(tipX, tipY + 4) }, skin, 4)
            disc(tipX, tipY, 11, ground)
            disc(tipX, tipY, 9, pick(a.isAsleep, skin, ink))
            crabEye(a, tipX, tipY)
        }
        part(from(-28 + rock, 23 + down) {
            $0.curve(-27 + rock, -3 + down, 27 + rock, -3 + down, 28 + rock, 23 + down)
            $0.curve(25 + rock, 37 + down, -25 + rock, 37 + down, -28 + rock, 23 + down)
            $0.close()
        }, fill)
        for side in [-1, 1] as [CGFloat] { disc(side * 17 + rock, 14 + down, 2.4, onFill.faded(0.4)) }
        mouth(a, rock + 2, 20 + down, 7.5, onFill)
        // The small claw waves, the large one cuts
        let raised = either(a.isHappy, 5 * abs(sin(time * 5.5)), 0) + either(a.isSurprised, 3, 0), low = 26 * a.doze
        let snip = either(a.isHappy, 24 * abs(sin(time * 11)), either(a.isSurprised, 22, either(a.isAsleep, 4, 6 + 14 * max(0, sin(time * 2.1)))))
        limb(from(-25, 24 + down) { $0.bend(-37, 20 + down, -38, 9 + low - raised) }, skin, 5)
        at(-38, 5 + low - raised, turn: -10 + 5 * sin(time * 1.6) - 30 * a.doze) { crabClaw(0.4, snip) }
        limb(from(25, 24 + down) { $0.bend(38, 20 + down, 37, 6 + low - raised) }, skin, 6)
        at(37, 2 + low - raised, turn: 2 + 20 * a.doze) { crabClaw(0.62, snip) }
        rays(a, 0, -32, 0)
    }

    private func crabEye(_ a: Acting, _ x: CGFloat, _ y: CGFloat) {
        if a.isHappy {
            arc(x, y + 3, 5.5, 200, 140, ground, 3)
        } else if a.isAsleep || a.isBlinking && !a.isSurprised {
            arc(x, y - 3, 5.5, 25, 130, ground, 2.8)
        } else {
            disc(x + a.lookX * 3.6, y + a.lookY * 3.6, either(a.isSurprised, 2.4, 4), ground)
        }
    }

    /// Two blades on a round hand, open so many degrees each.
    private func crabClaw(_ size: CGFloat, _ open: CGFloat) {
        at(0, 0, wide: size, high: size) {
            for side in [-1, 1] as [CGFloat] {
                at(side * 5, -8, turn: side * open) {
                    part(from(side * 7, 4) {
                        $0.curve(side * 15, -14, side * 9, -34, side * -3, -44)
                        $0.curve(side * -3, -28, side * -5, -14, side * -6, 4)
                        $0.close()
                    }, ink, 7)
                }
            }
            disc(0, 0, 16.5, ground)
            disc(0, 0, 13, fill)
        }
    }

    /// The digger of the golf course, behind its glasses.
    private func moleActor(_ a: Acting) {
        let coat = shade(0.42), turned = 3 + a.lookX * 2.5, waddle = sin(a.step) * 4 * a.stride, cheer = either(a.isHappy, 1, 0)
        for side in [-1, 1] as [CGFloat] {
            let lift = max(0, side * cos(a.step)) * 5 * a.stride
            oval(side * 13 - 9, 38 - lift, side * 13 + 13, 46.5 - lift, ink)
        }
        at(0, 41, turn: waddle + 4 * a.doze) {
            at(0, -44) {
                part(from(-26, 36) {
                    $0.curve(-31, 2, -25, -37, 0, -37)
                    $0.curve(25, -37, 31, 2, 26, 36)
                    $0.curve(22, 44, -22, 44, -26, 36)
                    $0.close()
                }, coat)
                oval(-15 + turned, 14, 17 + turned, 40, shade(0.56))
                at(turned, 2 * a.doze + a.lookY) {
                    // His teeth, under the snout
                    if a.isHappy || a.isSurprised { oval(-9, 3, 9, 16, ground) }
                    box(-6, 6, -0.6, 14, 1.5, ink)
                    box(0.6, 6, 6, 14, 1.5, ink)
                    oval(-16, -13, 16, 9, shade(0.74))
                    oval(-7, -13, 7, -3, ground)
                    oval(-6, -12, 6, -4, fill)
                    line(-6, -20, 6, -20, ink, 3)
                    for side in [-1, 1] as [CGFloat] { moleGlass(a, side * 12, -20) }
                }
                for side in [-1, 1] as [CGFloat] {
                    let hand = slide(24, -16 - 4 * abs(sin(time * 11)), cheer) - either(a.isSurprised, 12, 0) + 3 * a.doze - side * sin(a.step) * 5 * a.stride
                    let handX = side * slide(31, 36, cheer)
                    limb(from(side * 24, 12) { $0.bend(side * 33, 14, handX, hand) }, coat, 10)
                    let way = either(hand < 12, -1, 1)
                    each(3) { claw in line(handX - 4 + claw * 4, hand + way * 2, handX - 5 + claw * 5, hand + way * 8.5, ink, 2.8) }
                }
            }
        }
        rays(a, -23, -29, -40)
    }

    private func moleGlass(_ a: Acting, _ x: CGFloat, _ y: CGFloat) {
        disc(x, y, 11.5, ground)
        disc(x, y, 9.2, ink)
        if a.isHappy {
            arc(x, y + 2.8, 5.2, 200, 140, ground, 2.8)
        } else if a.doze > 0.5 || a.isBlinking && !a.isSurprised {
            arc(x, y - 2.4, 5.2, 25, 130, ground, 2.6)
        } else {
            disc(x + a.lookX * 3.8, y + a.lookY * 3.4, either(a.isSurprised, 2.3, 3.8), ground)
        }
    }

    /// The card player, up from his table.
    private func foxActor(_ a: Acting) {
        let down = 13 * a.doze, wag = sin(time * either(a.isHappy, 8, 1.7)) * either(a.isHappy, 9, 4) * (1 - a.doze)
        // A brush as large as he is, which keeps him warm at night
        if !a.isAsleep { at(-24, 22, turn: wag - 12 * a.start) { foxBrush() } }
        leg(a, -17, 28 + down, 3.1, 7, fill, shade(0.6))
        leg(a, 12, 28 + down, 0, 7, fill, shade(0.6))
        leg(a, -24, 28 + down, 0, 7, fill, ink)
        leg(a, 18, 28 + down, 3.1, 7, fill, ink)
        part(from(-31, 22 + down) {
            $0.curve(-31, 8 + down, -16, 9 + down, -3, 9 + down)
            $0.curve(12, 9 + down, 25, 4 + down, 25, 18 + down)
            $0.curve(25, 32 + down, 12, 32 + down, 0, 31 + down)
            $0.curve(-18, 31 + down, -31, 35 + down * 0.7, -31, 22 + down)
            $0.close()
        }, fill)
        part(from(6, 9 + down) { $0.bend(4, 24 + down, 15, 31 + down); $0.bend(26, 26 + down, 25, 12 + down); $0.close() }, ink, 3)
        at(14, -7 + 24 * a.doze + sin(time * 2.2) * 0.6, turn: 2.5 * sin(time * 1.4) * (1 - a.doze) + 8 * a.doze, wide: 0.54, high: 0.54) { foxHead(a) }
        if a.isAsleep { at(-33, 38, turn: 78 + sin(time * 1.1), wide: 0.9, high: 0.9) { foxBrush() } }
        rays(a, -14, -31, -34)
    }

    private func foxBrush() {
        part(from(2, 6) { $0.curve(-22, 12, -30, -12, -15, -41); $0.curve(-4, -30, 8, -14, 6, 2); $0.close() }, fill)
        fill(from(-23.5, -16) { $0.bend(-22, -30, -15, -41); $0.bend(-6, -31, -2, -20); $0.to(-8, -23); $0.to(-12, -17); $0.to(-17, -21); $0.close() }, ink)
    }

    private func foxHead(_ a: Acting) {
        for side in [-1, 1] as [CGFloat] {
            at(side * -28, -28, turn: side * (6 * a.start - 14 * a.doze), wide: side) {
                at(28, 28) {
                    part(from(-46, -12) { $0.bend(-52, -46, -46, -64); $0.bend(-22, -58, -6, -38); $0.close() }, fill, 8)
                    fill(from(-39, -32) { $0.bend(-41, -46, -39, -54); $0.bend(-29, -49, -21, -41); $0.close() }, ground)
                }
            }
        }
        part(from(0, -46) {
            $0.curve(28, -46, 48, -38, 50, -12)
            $0.to(62, 10)
            $0.curve(44, 18, 32, 42, 0, 42)
            $0.curve(-32, 42, -44, 18, -62, 10)
            $0.to(-50, -12)
            $0.curve(-48, -38, -28, -46, 0, -46)
            $0.close()
        }, fill, 8)
        part(from(-60, 9) {
            $0.curve(-36, 2, -18, 4, -10, 8)
            $0.bend(0, 0, 10, 8)
            $0.curve(18, 4, 36, 2, 60, 9)
            $0.curve(44, 18, 32, 42, 0, 42)
            $0.curve(-32, 42, -44, 18, -60, 9)
            $0.close()
        }, ink, 5)
        oval(-9, 7, 9, 19, ground)
        if a.isHappy || a.isSurprised || a.isAsleep { mouth(a, 2, 26, 11, ground) } else { trace(from(-13, 26) { $0.bend(4, 35, 16, 20) }, ground, 4.5) }
        for side in [-1, 1] as [CGFloat] {
            eye(a, side * 22, -13, 11, ink, ground, 3)
            if !a.isHappy && !a.isAsleep { line(side * 13, either(a.isSurprised, -36, -27), side * 30, -31, ground, 4.5) }
        }
    }

    /// As stubborn as on its road, its blanket on its back.
    private func muleActor(_ a: Acting) {
        let coat = shade(0.58), dark = shade(0.3), swish = 6 * sin(time * 3.1) * max(0.3, sin(time * 0.7)) * (1 - a.doze)
        trace(from(-34, 6) { $0.bend(-44, 6, -43 - swish * 0.3, 18) }, coat, 4.5)
        oval(-47 - swish * 0.4, 15, -38 - swish * 0.4, 32, dark)
        leg(a, -21, 24, 3.1, 7, shade(0.42), dark)
        leg(a, 9, 24, 0, 7, shade(0.42), dark)
        leg(a, -28, 24, 0, 7, coat, dark)
        leg(a, 15, 24, 3.1, 7, coat, dark)
        at(20, 4, turn: 30 * a.doze) {
            at(-20, -4) {
                each(5) { tuft in disc(3 + tuft * 2.6, 0 - tuft * 5.5, 5.5, dark) }
                part(from(4, 6) { $0.curve(8, -6, 10, -12, 11, -18); $0.to(27, -8); $0.curve(26, 2, 25, 12, 19, 20); $0.close() }, coat, 3)
            }
        }
        part(from(-36, 12) {
            $0.curve(-36, -6, -18, 0, -6, -1)
            $0.curve(8, -3, 23, -5, 23, 11)
            $0.curve(23, 28, 2, 29, -8, 29)
            $0.curve(-26, 29, -36, 26, -36, 12)
            $0.close()
        }, coat)
        let blanket = from(-21, -1) { $0.bend(-9, 1, 4, -2); $0.to(6, 18); $0.bend(-8, 22, -23, 18); $0.close() }
        fill(blanket, fill)
        line(-21, 5, 4.5, 5, ground.faded(0.45), 2.2)
        line(-21.5, 12, 5, 12, ground.faded(0.45), 2.2)
        each(5) { thread in line(-21 + thread * 6.4, 20, -21 + thread * 6.4, 23.5, fill, 2.2) }
        at(18 + 6 * a.doze, -10 + 17 * a.doze + sin(time * 2) * 0.6, turn: either(a.isHappy, -10 + 4 * sin(time * 11), either(a.isSurprised, -6, 4)) + 36 * a.doze, wide: 0.66, high: 0.66) { muleFace(a) }
        rays(a, -4, -30, -38)
    }

    private func muleFace(_ a: Acting) {
        let twitch = 9 * sin(time * 21) * max(0, sin(time * 1.3) - 0.9) * 10, dark = shade(0.3)
        for side in [1, 0] as [CGFloat] {
            at(-5 + side * 11, -11, turn: -16 + side * 26 + twitch * side - (34 - side * 16) * a.doze - 8 * a.start) {
                oval(-10, -41, 10, 6, ground)
                oval(-7, -38, 7, 4, pick(side == 1, shade(0.44), shade(0.58)))
                oval(-3.5, -32, 3.5, -6, pick(side == 1, dark, fill))
            }
        }
        // Its lower jaw, and its teeth
        let gape = either(a.isHappy, 21 + 6 * sin(time * 11), either(a.isSurprised, 15, 0))
        if gape > 0 {
            at(12, 10, turn: gape) {
                part(from(-8, -4) { $0.curve(0, 12, 20, 16, 29, 10); $0.curve(33, 4, 28, -2, 20, -2); $0.close() }, shade(0.75), 5)
                box(12, -4, 28, 2, 2, ink)
            }
        }
        let skull = from(-17, -6) {
            $0.curve(-12, -23, 12, -22, 23, -11)
            $0.curve(33, -4, 44, -4, 46, 6)
            $0.curve(47, 17, 37, 20, 27, 17)
            $0.curve(12, 15, -6, 21, -16, 9)
            $0.close()
        }
        part(skull, shade(0.58), 7)
        clip(25, -30, 60, 30) { fill(skull, shade(0.9)) }
        disc(39, 3, 2.6, dark)
        if gape > 0 { box(26, 14, 42, 19, 2, ink) } else { trace(from(29, 12.5) { $0.bend(36, 15, 43, 10.5) }, dark, 2.8) }
        eye(a, 9, -5, 8.5, ink, ground, 2)
        // Heavy under a stubborn brow
        if !a.isHappy && !a.isSurprised && a.doze < 0.5 && !a.isBlinking {
            clip(-3, -16, 21, -8) { disc(9, -5, 10.5, shade(0.44)) }
            line(0, -9, 18, -7, ground, 2.8)
        }
        each(3) { lock in line(-7 + lock * 4, -18, 0 + lock * 5, -12 + lock, dark, 5) }
    }

    /// The teddy bear that has lost its balloon.
    private func bearActor(_ a: Acting) {
        let fur = shade(0.72), down = 5 * a.doze, waddle = sin(a.step) * 4 * a.stride
        for side in [-1, 1] as [CGFloat] {
            let lift = max(0, side * cos(a.step)) * 5 * a.stride, footX = side * slide(11, 17, a.doze) + 2
            oval(footX - 12.5, 29.5 - lift, footX + 12.5, 48 - lift, ground)
            oval(footX - 10, 32 - lift, footX + 10, 46 - lift, fur)
            oval(footX - 5, 36 - lift, footX + 5, 43.5 - lift, shade(0.5))
        }
        at(0, 44, turn: waddle) {
            at(0, -44 + down) {
                oval(-21.5, -0.5, 21.5, 39, ground)
                oval(-19, 2, 19, 36.5, fur)
                oval(-10, 12, 13, 33, shade(0.9))
                for side in [-1, 1] as [CGFloat] {
                    let up = either(a.isHappy, 30 + 4 * sin(time * 11 + side), either(a.isSurprised, 15, 0)), swing = side * sin(a.step) * 4 * a.stride
                    limb(from(side * 16, 10) { $0.bend(side * 27, 14 - up * 0.5, side * (28 + up * 0.14), 23 - up + swing) }, fur, 11)
                }
                at(0, 4, turn: 4 * sin(time * 1.5) * (1 - a.doze) + 9 * a.doze) { at(0, -4) { bearHead(a, fur) } }
                part(through(0, 8, 11, 2, 11, 14, 0, 8, -11, 2, -11, 14), fill, 4)
                disc(0, 8, 3.4, ground)
                disc(0, 8, 2.2, fill)
            }
        }
        rays(a, 29, -27, 48)
    }

    private func bearHead(_ a: Acting, _ fur: UIColor) {
        for side in [-1, 1] as [CGFloat] {
            disc(side * 19, -31, 12, ground)
            disc(side * 19, -31, 9.5, fur)
            disc(side * 19, -31, 5, shade(0.5))
        }
        oval(-28.5, -38.5, 28.5, 7.5, ground)
        oval(-26, -36, 26, 5, fur)
        let x = 3 + a.lookX * 3, y = a.lookY * 2
        oval(x - 12, -14 + y, x + 12, 3 + y, shade(0.95))
        oval(x - 4.6, -12.5 + y, x + 4.6, -6.5 + y, ground)
        mouth(a, x, -3 + y, 4.6, ground)
        for side in [-1, 1] as [CGFloat] {
            let eyeX = x + side * 11.5, eyeY = -18.5 + y
            if a.isHappy || a.isSurprised || a.doze > 0.5 || a.isBlinking {
                eye(a, eyeX, eyeY, 4.6, ink, ground, 2)
            } else {
                oval(eyeX - 3.6, eyeY - 4.2 * (1 - a.doze), eyeX + 3.6, eyeY + 4.2 * (1 - a.doze), ground)
                disc(eyeX + 1.2, eyeY - 1.6, 1.3 * (1 - a.doze), ink)
            }
        }
    }

    /// The liar, whose nose grows with what he did not expect.
    private func puppetActor(_ a: Acting) {
        let down = 7 * a.doze, wood = shade(0.68), sleeve = shade(0.55), sway = 2 * sin(time * 1.9)
        each(2) { one in
            let phase = one * 3.1416, swing = sin(a.step + phase) * 8 * a.stride, lift = max(0, cos(a.step + phase)) * 5 * a.stride, hip = -9 + one * 9
            line(hip, 28 + down * 0.6, hip + swing, 40 - lift, ground, 10)
            line(hip, 28 + down * 0.6, hip + swing, 40 - lift, sleeve, 5.5)
            box(hip + swing - 5.5, 38 - lift, hip + swing + 11, 46.5 - lift, 4, ground)
            box(hip + swing - 4, 39.5 - lift, hip + swing + 9.5, 46 - lift, 3.2, fill)
        }
        part(from(-12, 9 + down) {
            $0.to(5, 9 + down)
            $0.curve(12, 18 + down, 12, 24 + down * 0.7, 11, 30 + down * 0.6)
            $0.to(-18, 30 + down * 0.6)
            $0.curve(-19, 26 + down * 0.7, -19, 18 + down, -12, 9 + down)
            $0.close()
        }, shade(0.42))
        disc(5, 21 + down, 2, ground)
        disc(5.5, 27 + down * 0.7, 2, ground)
        // A hand on his heart, or in the air
        let up = either(a.isHappy, 1, either(a.isSurprised, 0.6, 0)), pace = sin(a.step) * 5 * a.stride
        let elbowX = slide(-1, 14, up), elbowY = slide(26, 20, up) + down, handX = slide(7, 27, up) + pace, handY = slide(23, 9 - 3 * sin(time * 11), up) + down
        limb(from(-10, 15 + down) { $0.to(elbowX, elbowY); $0.to(handX, handY) }, sleeve, 6)
        disc(handX, handY, 6, ground)
        disc(handX, handY, 4.6, shade(0.8))
        each(4) { ruff in disc(-15 + ruff * 7, 9 + down, 6.6, ground) }
        each(4) { ruff in disc(-15 + ruff * 7, 9 + down, 5, ink) }
        at(-4, 6 + down, turn: 2 * sin(time * 1.4) * (1 - a.doze) + 13 * a.doze) { at(4, -6) { puppetHead(a, wood, sway) } }
        rays(a, 16, -30, 42)
    }

    private func puppetHead(_ a: Acting, _ wood: UIColor, _ sway: CGFloat) {
        let long = either(a.isSurprised, 31 - 12 * a.start, 22)
        disc(-6, -12, 23.5, ground)
        disc(-9, -11, 20, shade(0.3))
        fill(from(-15, -27) { $0.curve(2, -34, 16, -27, 16, -11); $0.curve(16, 0, 12, 8, -1, 8.5); $0.curve(-14, 8, -19, -6, -15, -27); $0.close() }, wood)
        disc(-14, -9, 6, ground)
        disc(-14, -9, 4.6, wood)
        disc(-1, -2, 4.2, fill.faded(0.45))
        // His nose, which is a bar
        box(11, -15.5, 15 + long, -4.5, 5.5, ground)
        box(9, -13.5, 13 + long, -6.5, 3.5, fill)
        mouth(a, 8, 1, 5, ground)
        eye(a, 5, -17, 5, ink, ground, 1.8)
        let cone = from(-26, -20) { $0.curve(-30, -28, -33, -36, -35 + sway, -46); $0.curve(-18, -46, 2, -42, 12, -27); $0.curve(0, -32, -14, -30, -26, -20); $0.close() }
        part(cone, fill, 5)
        let brim = from(-26, -19.5) { $0.curve(-14, -30, 0, -32, 13, -26.5) }
        trace(brim, ground, 8.5)
        trace(brim, shade(0.85), 5)
        at(-13, -31, turn: -30 + sway * 2) { part(from(0, 0) { $0.bend(8, -8, 21, -3); $0.bend(9, 4, 0, 0); $0.close() }, ink, 3) }
    }
}
