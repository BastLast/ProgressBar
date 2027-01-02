import UIKit

/// The bottle of ShakePhone, whose drink is the bar, and who waits for it. Drawn the same on Android, in BottleDrawing.kt.
extension Crayon {
    /// A table with its cloth, too high for the guests.
    func table(_ right: CGFloat) {
        clip(-right - 8, 48, right + 8, 84) {
            each(23) { fold in disc((fold - 11) * 44, 50, 21, shade(pick(mod(fold, 2) == 0, 0.2, 0.13))) }
        }
        box(-right - 8, 38, right + 8, 51, 0, shade(0.3))
    }

    /// Around what is inside, or [more] than that: a body, its shoulders and a neck, up to [lip].
    private func flask(_ left: CGFloat, _ lip: CGFloat, _ more: CGFloat) -> UIBezierPath {
        let body = 30 + more, neck = 12 + more, start = left - more
        return from(start + 16, -body) {
            $0.to(lip - 140, -body)
            $0.curve(lip - 98, -body, lip - 104, -neck, lip - 56, -neck)
            $0.to(lip, -neck)
            $0.to(lip, neck)
            $0.to(lip - 56, neck)
            $0.curve(lip - 104, neck, lip - 98, body, lip - 140, body)
            $0.to(start + 16, body)
            $0.bend(start, body, start, body - 16)
            $0.to(start, 16 - body)
            $0.bend(start, -body, start + 16, -body)
            $0.close()
        }
    }

    /// Half of the height inside, there.
    private func girth(_ x: CGFloat, _ lip: CGFloat) -> CGFloat {
        let way = min(1, max(0, (x - lip + 140) / 84))
        return 30 - 18 * way * way * (3 - 2 * way)
    }

    /// Lying down, [full] of foam up to there. [fizz] is how much the drink is stirred, [clock] how far its bubbles have gone.
    func bottle(_ left: CGFloat, _ lip: CGFloat, _ full: CGFloat, _ fizz: CGFloat, _ clock: CGFloat) {
        let glass = flask(left, lip, 6)
        trace(glass, ground, 8)
        fill(glass, shade(0.42))
        let inside = flask(left, lip, 0)
        fill(inside, ground)
        fill(inside, track)
        // The drink at rest, under its waves
        let drink = fill.faded(0.5)
        clip(left, 1, lip, 32) { fill(inside, drink) }
        let waves = through(left, 1, isClosed: false)
        each(80) { wave in
            let x = left + (lip - left) * wave / 79
            waves.to(x, 1 - min(10, 1.5 + 8 * fizz) * (0.5 + 0.5 * sin(x * 0.045 + time * (2 + 5 * fizz))))
        }
        waves.to(lip, 1)
        fill(waves, drink)
        each(44) { one in
            let x = left + 12 + mod(one * 0.618, 1) * (lip - left - 24), low = girth(x, lip) - 4
            let way = mod(clock * (0.6 + mod(one * 0.37, 0.5)) + one * 0.29, 1)
            let seen = min(1, max(0, (0.16 + fizz - one / 44) * 8))
            if seen > 0 { disc(x + 2 * sin(way * 9 + one), low + (2 - low) * way, 1.4 + mod(one * 0.77, 1) * 2.6, ink.faded(0.75 * seen)) }
        }
        foam(left, lip, full, inside)
        // The light on the glass
        line(left + 22, -21, lip - 150, -21, ink.faded(0.4), 3.5)
        line(left + 8, -18, left + 8, -6, ink.faded(0.4), 3.5)
        line(lip - 48, -6, lip - 14, -6, ink.faded(0.4), 3)
        box(lip - 12, -21, lip, 21, 4, ground)
        box(lip - 9, -20, lip, 20, 4, shade(0.62))
        label(left + 132)
    }

    private func foam(_ left: CGFloat, _ lip: CGFloat, _ full: CGFloat, _ inside: UIBezierPath) {
        if full < 0.005 { return }
        let front = left + (lip - left) * full
        clip(left, -32, front - 4, 32) { fill(inside, fill) }
        // Its edge, never the same
        let high = girth(front, lip)
        each(7) { puff in
            let y = (puff - 3) / 3, size = min(high * 0.36, 5 + full * 20) * (0.85 + 0.15 * sin(time * 7 + puff * 2))
            disc(min(lip - size, front - size * 0.5 + 3 * sin(puff * 2.7 + time * 3)), y * (high - size), size, fill)
        }
        each(56) { bead in
            let x = left + 8 + mod(bead * 0.618, 1) * (lip - left - 16), y = mod(bead * 0.445 - time * 0.06, 1) * 2 - 1
            if x < front - 8 { ring(x, y * (girth(x, lip) - 6), 1.5 + mod(bead * 0.71, 1) * 3, onFill.faded(0.28), 1.6) }
        }
    }

    /// What is in it: an orange, and all that is written small.
    private func label(_ x: CGFloat) {
        box(x - 47, -25, x + 47, 25, 9, ground)
        box(x - 44, -22, x + 44, 22, 7, ink)
        disc(x - 21, 2, 17, ground)
        disc(x - 21, 2, 14.5, fill)
        fill(from(x - 21, -12) {
            $0.bend(x - 16, -22, x - 3, -19)
            $0.bend(x - 7, -8, x - 21, -12)
            $0.close()
        }, shade(0.45))
        arc(x - 21, 2, 10, 110, 70, onFill.faded(0.45), 2.5)
        line(x + 6, -10, x + 34, -10, ground.faded(0.8), 5)
        each(3) { small in line(x + 6, 1 + small * 6, x + 32 - small * 7, 1 + small * 6, ground.faded(0.45), 2) }
    }

    /// Held by nothing but habit.
    func cork(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat) {
        at(x, y, turn: turn) {
            box(-17, -11, 8, 11, 2, shade(0.58))
            box(1, -19, 31, 19, 11, ground)
            box(4, -16, 28, 16, 9, shade(0.78))
            line(12, -7, 12, -3, shade(0.5), 2.5)
            line(19, 2, 19, 6, shade(0.5), 2.5)
        }
    }

    /// Once the cork is gone, for so many seconds: all that was waiting behind it, back from the [edge] of the screen too.
    func spray(_ lip: CGFloat, _ edge: CGFloat, _ since: CGFloat) {
        each(60) { drop in
            let late = mod(drop * 0.618, 1) * 0.3, t = since - late
            if t > 0 {
                let way = (mod(drop * 0.381, 1) - 0.56) * 2.3, fast = 240 + 420 * mod(drop * 0.73, 1)
                let x = lip + cos(way) * fast * t, y = sin(way) * fast * t + 430 * t * t
                disc(either(x > edge, edge - (x - edge) * 0.6, x), y, (3 + 6 * mod(drop * 0.29, 1)) * (1 - t * 0.5), pick(mod(drop, 3) == 0, ink, fill))
            }
        }
        let grown = min(1, since * 7)
        each(8) { puff in disc(lip + 4 + grown * (6 + puff * 5), grown * 15 * sin(puff * 2.2 + since * 9), grown * (16 - puff), fill) }
    }

    /// Three who are thirsty: where they look, how much they fear the worst, and how glad they are of it.
    func guests(_ low: CGFloat, _ look: CGFloat, _ fear: CGFloat, _ joy: CGFloat, _ hops: [CGFloat]) {
        each(3) { one in
            let x = -205 + one * 205, hop = 26 * sin(hops[Int(one)] * 3.14) + joy * abs(sin(time * 9 + one)) * 12
            guest(x, 122 + 7 * mod(one, 2) - hop, low, min(1, max(-1, (look - x) / 170)), fear, joy, one)
        }
    }

    private func guest(_ x: CGFloat, _ y: CGFloat, _ low: CGFloat, _ gaze: CGFloat, _ fear: CGFloat, _ joy: CGFloat, _ one: CGFloat) {
        let skin = shade(0.68), quiver = fear * 1.2 * sin(time * 40 + one)
        box(x - 35, y + 22, x + 35, low + 40, 28, shade(0.3 + 0.07 * one))
        each(2) { button in disc(x, y + 48 + button * 18, 3, ground) }
        // Ears, or a bun on either side
        for side in [-1, 1] as [CGFloat] { disc(x + side * 27, y + 2 - one * 3, pick(one == 1, 11, 8), pick(one == 1, shade(0.4), skin)) }
        disc(x + quiver, y, 31, ground)
        disc(x + quiver, y, 28, skin)
        partyHat(x + quiver, y - 22 - joy * 14, (one - 1) * 9 + joy * 16 * sin(time * 8 + one), one)
        for side in [-1, 1] as [CGFloat] {
            let eyeX = x + quiver + side * 10 + gaze * 4, eyeY = y - 5
            if joy > 0.5 {
                arc(eyeX, eyeY + 3, 6, 200, 140, ground, 3.5)
            } else if mod(time + one * 1.1, 3.4) < 0.12 {
                line(eyeX - 5, eyeY, eyeX + 5, eyeY, ground, 3)
            } else {
                disc(eyeX, eyeY, 7.5 + fear * 1.5, ink)
                disc(eyeX + gaze * 3, eyeY - 3, 3.6 - fear, ground)
            }
        }
        let mouthX = x + quiver + gaze * 4
        if joy > 0.5 {
            fill(from(mouthX - 10, y + 8) {
                $0.to(mouthX + 10, y + 8)
                $0.curve(mouthX + 9, y + 23, mouthX - 9, y + 23, mouthX - 10, y + 8)
                $0.close()
            }, ground)
        } else if fear > 0.3 {
            oval(mouthX - 4, y + 9, mouthX + 4, y + 12 + fear * 8, ground)
        } else {
            trace(from(mouthX - 7, y + 11) { $0.bend(mouthX, y + 17, mouthX + 7, y + 11) }, ground, 3)
        }
        if one == 2 { trace(from(mouthX - 12, y + 7) { $0.curve(mouthX - 4, y + 1, mouthX + 4, y + 1, mouthX + 12, y + 7) }, shade(0.3), 5) }
        // Hands on the ears, then in the air
        for side in [-1, 1] as [CGFloat] {
            let up = max(fear, joy), handX = x + side * (38 - 4 * fear + 16 * joy), handY = y + 58 - up * 54 - joy * 22
            line(x + side * 30, y + 50, handX, handY, ground, 16)
            line(x + side * 30, y + 50, handX, handY, shade(0.3 + 0.07 * one), 10)
            disc(handX, handY, 9.5, ground)
            disc(handX, handY, 7.5, skin)
        }
    }

    private func partyHat(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ one: CGFloat) {
        at(x, y, turn: turn) {
            trace(through(-17, 0, 0, -36, 17, 0), ground, 8)
            fill(through(-17, 0, 0, -36, 17, 0), fill)
            if one == 1 {
                each(3) { dot in disc(-6 + dot * 7, -6 - mod(dot, 2) * 10, 2.6, onFill.faded(0.6)) }
            } else {
                line(-11, -9, 8, -16, onFill.faded(0.6), 3)
                line(-5, -21, 4, -24, onFill.faded(0.6), 3)
            }
            disc(0, -36, 6, ink)
        }
    }
}
