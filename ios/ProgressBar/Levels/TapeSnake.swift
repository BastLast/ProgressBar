import UIKit

/// The tape of `TapeMeasure` is the bar, and what it measures a snake, exactly as long. It holds still as well as it can,
/// and recoils each time the tape slaps back.
final class TapeSnake: Chalk {
    /// How much of the tape is out, from 0 to 1, how far its button is pushed, and whether the snake is measured.
    var out: CGFloat = 0
    var pushed: CGFloat = 0
    var isDone = false

    /// In the hard version, where the tape has to be stopped, and how many of these are done.
    var marks = floats(0, 0)
    var stopped = 0
    private var clack: CGFloat = 0
    private var recoil: CGFloat = 0
    private var done: CGFloat = 0

    /// Where the tape comes out of its case.
    var mouth: CGFloat { -reach + 100 }

    func slap(_ hard: CGFloat) {
        clack = hard
        recoil = hard
    }

    override func live(_ seconds: CGFloat) {
        clack = max(0, clack - seconds * 2)
        recoil = near(recoil, 0, 2.4, seconds)
        done = pick(isDone, min(1, done + seconds * 4), 0)
    }

    override func picture() {
        measured()
        snake()
        ribbon()
        at(-reach - abs(sin(clack * 5 * pi)) * clack * 9, 0) { housing() }
    }

    /// From its nose and its tail up to the tape.
    private func measured() {
        for dash in 0..<7 {
            let y = -30 + f(dash) * 17
            line(reach, y, reach, y + 7, shade(0.5), 3.5)
        }
        for dash in 0..<4 {
            let y = 50 + f(dash) * 15
            line(mouth + 4, y, mouth + 4, y + 6, shade(0.3), 3)
        }
        for mark in marks.indices {
            let x = mouth + marks[mark] * (reach - mouth)
            let isNext = mark == stopped
            let lit = tint(isNext, ink, shade(0.35))
            let beat = pick(isNext, max(0, wave(1.2)) * 4, 0)
            part(start(x - 9 - beat, -40 - beat * 2) {
                $0.to(x + 9 + beat, -40 - beat * 2)
                $0.to(x, -22)
                $0.close()
            }, tint(mark < stopped, fill, lit), 3)
        }
    }

    private func backY(_ along: CGFloat) -> CGFloat { 122 + sin(along * 15 + wave(0.3) * 0.5) * (7 + recoil * 26) * (1 - along * 0.7) }
    private func backX(_ along: CGFloat) -> CGFloat { mouth + 4 + along * (reach - mouth - 30) * (1 - recoil * 0.16) }

    private func snake() {
        let skin = shade(0.56)
        // Its back is a wave, thinner towards its tail
        for layer in 0..<2 {
            for step in 0..<44 {
                let along = f(step) / 44
                let next = f(step + 1) / 44
                let thick = 8 + 26 * min(1, along * 2.6)
                line(backX(along), backY(along), backX(next), backY(next), tint(layer == 0, ground, skin), thick + pick(layer == 0, 8, 0))
            }
        }
        for ring in 0..<13 {
            let along = 0.14 + f(ring) * 0.063
            let half = (4 + 13 * min(1, along * 2.6)) * 0.9
            line(backX(along), backY(along) - half, backX(along + 0.008), backY(along) + half, fill, 7)
        }
        at(backX(1), backY(1) - done * 10, done * -10, 1.25, 1.25) { face(skin) }
    }

    private func face(_ skin: Ink) {
        // It sticks its tongue out now and then, and for good once it is measured
        let lick = pick(isDone, 1, max(0, sin(time * 2.3) - 0.7) * 3.3) * pick(recoil > 0.2, 0, 1)
        if lick > 0.02 {
            let tip = 30 + 14 * lick
            trace(start(24, 4) { $0.to(tip, 5) }, fill, 3)
            trace(start(tip + 6 * lick, 0) {
                $0.to(tip, 5)
                $0.to(tip + 6 * lick, 10)
            }, fill, 3)
        }
        part(start(-16, -17) {
            $0.curve(4, -24, 28, -16, 30, 2)
            $0.curve(28, 17, 2, 20, -16, 17)
            $0.close()
        }, skin, 0)
        arc(14, 1, 11, 20, 70, ground, 2.6)
        circle(25, -3, 1.8, ground)
        // Its eyes follow the hook, and nearly leave their sockets when it slaps
        let hook = within(out * 2 - 1, -1, 1)
        for eye in 0..<2 {
            let x = -4 + f(eye) * 15
            let size = 8 + recoil * 4
            circle(x, -17 - recoil * 3, size + 2.5, ground)
            circle(x, -17 - recoil * 3, size, ink)
            if isDone {
                arc(x, -14, 5, 200, 140, ground, 3)
            } else {
                circle(x + hook * 2.6, -19 - recoil * 3, 3.6 - recoil, ground)
            }
        }
    }

    private func ribbon() {
        let peek = pick(out == 0, max(0, sin(time * 2.5)) * 14, 0)
        let end = mouth + out * (reach - mouth) + peek
        box(mouth - 20, -15, end, 15, 0, fill)
        var tick = 1
        while mouth + f(tick) * 18 < end {
            // It is printed from the hook, and comes out with it
            let x = end - f(tick) * 18
            line(x, 13, x, pick(tick % 5 == 0, -4, 5), onFill, 2.5)
            tick += 1
        }
        part(round(end - 3, -17, end + 6, 26, 3), ink, 3)
    }

    private func housing() {
        // The button jumps with the clack, for the eye to find it
        let button = -80 + 15 * pushed - sin(clack * pi) * 9
        box(24, button, 72, -50, 9, fill)
        for ridge in 0..<3 {
            line(38 + f(ridge) * 10, button + 6, 38 + f(ridge) * 10, button + 11, onFill, 3)
        }
        part(round(3, -58, 100, 42, 26), ink, 5)
        box(8, -53, 95, 37, 21, shade(0.3))
        circle(50, -8, 28, ground)
        // The spring turns with the tape
        for turn in 0..<3 {
            arc(50, -8, 18, out * 1200 + f(turn) * 120, 70, fill, 5)
        }
        circle(50, -8, 5, ink)
    }
}
