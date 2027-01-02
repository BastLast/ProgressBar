import UIKit

/// The bar of `Rhythm` is the front of a stand where a crowd waits for its rhythm: once on the cymbal, twice on the drum.
/// The longer it holds, the more of them are up.
final class DrumStand: Chalk {
    /// How much of the stand is up, from 0 to 1.
    var full: CGFloat = 0

    /// Where the instruments are, and how many strokes each wants.
    var places: [CGFloat] = [-80, 80]
    var strokes = [2, 1]
    var axis: CGFloat = 105
    private var hits = floats(3, 0)
    private var beat: CGFloat = 0
    private var hush: CGFloat = 0
    private var ups = floats(13, 0)

    /// In the hard version, from 0 to 1, how long they have waited for the next stroke.
    var doubt: CGFloat = 0

    func hit(_ which: Int) {
        hits[which] = 1
        beat = 1
        // The one of three strokes is small, so higher
        Sounds.shared.play(strokes[which] == 1 ? .cymbal : .drum, degree: strokes[which] == 3 ? 4 : 0)
    }

    /// Out of rhythm: nobody moves any more.
    func miss() {
        hush = 1
        beat = 0
    }

    override func live(_ seconds: CGFloat) {
        for one in 0..<3 {
            hits[one] = max(0, hits[one] - seconds * 3.4)
        }
        beat = max(0, beat - seconds * 3.6)
        hush = max(0, hush - seconds * 0.8)
        for fan in 0..<13 {
            let isUp = f(fan) < full * 13 - 0.2
            ups[fan] = near(ups[fan], pick(isUp, 1 - doubt * 0.7, 0), 12, seconds)
        }
    }

    override func picture() {
        // The bar hides the rest of them
        clip(round(-right, top, right, 0, 0)) {
            for fan in 0..<13 {
                supporter(fan)
            }
        }
        line(-reach - 10, 19, reach + 10, 19, shade(0.2), 5)
        for post in 0..<9 {
            let x = -reach + f(post) * reach / 4
            line(x, 20, x, 34, shade(0.2), 5)
        }
        for which in 0..<places.count {
            if strokes[which] == 2 {
                drum(places[which], hits[which])
            } else if strokes[which] == 1 {
                cymbal(places[which], hits[which])
            } else {
                snare(places[which], hits[which])
            }
        }
    }

    private func supporter(_ fan: Int) {
        let x = (f(fan) - 6) * reach / 6.4
        let up = ups[fan]
        // Lower under the number
        let room = pick(abs(x) < 74, 0.3, 1)
        let jump = (beat * beat * 15 * up + abs(wave(0.35, f(fan) * 1.7)) * 2) * room
        let y = -20 - 9 * up * room - jump + hush * 5 + f(fan % 3) * 3 * room
        let skin = tint(up > 0.5, ink, shade(0.36))
        let coat = tint(up > 0.5, fill, shade(0.24))
        if up > 0.05 && room > 0.5 {
            for side in both {
                limb(start(x + side * 11, y + 14) { $0.bend(x + side * 20, y + 4, x + side * (17 - beat * 7), y - 15 * up - jump * 0.4) }, coat, 7, 2)
                circle(x + side * (17 - beat * 7), y - 17 * up - jump * 0.4, 4.4, skin)
            }
        }
        part(round(x - 14, y + 8, x + 14, y + 46, 9), coat, 2)
        circle(x, y, 12.5, ground)
        circle(x, y, 10, skin)
        if fan % 4 == 1 {
            // One in four wears a cap
            paint(start(x - 11, y - 2) {
                $0.bend(x - 10, y - 13, x, y - 13)
                $0.bend(x + 10, y - 13, x + 11, y - 2)
                $0.close()
            }, coat)
        }
        for eye in both {
            circle(x + eye * 3.6, y + 1, 1.5, ground)
        }
        if up > 0.5 {
            oval(x, y + 5, 3, 1 + beat * 2.6, ground)
        }
    }

    /// What its button says stands out on its skin.
    private func drum(_ x: CGFloat, _ hit: CGFloat) {
        for side in both {
            limb(start(x + side * 40, axis + 34) { $0.to(x + side * 60, axis + 70) }, shade(0.4), 7, 0)
        }
        circle(x, axis, 65, shade(0.34))
        for rod in 0..<8 {
            at(x, axis, f(rod) * 45 + 22.5) { box(-4, -69, 4, -54, 3, shade(0.7)) }
        }
        circle(x, axis, 54, ground)
        circle(x, axis, 51 - hit * 3, fill)
        ring(x, axis, 43 - sin(hit * 20) * hit * 5, faded(onFill, 0.25), 3)
        marks(x, axis, 2)
        mallet(x + 46, axis - 44, hit, 1)
    }

    /// Small and bright beside the drum, and seen from its side.
    private func cymbal(_ x: CGFloat, _ hit: CGFloat) {
        limb(start(x, axis) { $0.to(x, axis + 78) }, shade(0.4), 7, 0)
        limb(start(x - 26, axis + 82) { $0.to(x, axis + 62); $0.to(x + 26, axis + 82) }, shade(0.4), 7, 0)
        at(x, axis, -13 + sin(hit * 30) * hit * 15) {
            oval(0, 5, 53, 19, shade(0.55))
            oval(0, 0, 53, 19, ink)
            trace(disc(0, 0, 42, 13.5), shade(0.7), 2.2)
            oval(0, -11, 15, 9, ink)
            line(-9, 4, 9, 4, ground, 7)
        }
        if hit > 0.3 {
            for ray in 0..<5 {
                at(x, axis - 12, f(ray - 2) * 32) { line(0, -34 - (1 - hit) * 20, 0, -44 - (1 - hit) * 20, ink, 4) }
            }
        }
        mallet(x + 42, axis - 30, hit, 1)
    }

    /// Three strokes, for the hard version: a small drum with its snares.
    private func snare(_ x: CGFloat, _ hit: CGFloat) {
        part(round(x - 56, axis - 30, x + 56, axis + 40, 12), fill, 0)
        box(x - 60, axis - 38, x + 60, axis - 24 - hit * 2, 7, ink)
        box(x - 60, axis + 32, x + 60, axis + 46, 7, shade(0.6))
        marks(x, axis + 4, 3)
        for side in both {
            line(x + side * 34, axis + 48, x + side * 46, axis + 76, shade(0.4), 7)
        }
        mallet(x + 46, axis - 52, hit, 1)
    }

    private func marks(_ x: CGFloat, _ y: CGFloat, _ count: Int) {
        let apart = pick(count == 3, 27, 32)
        for mark in 0..<count {
            let middle = x + (f(mark) - f(count - 1) / 2) * apart
            line(middle - 7, y, middle + 7, y, onFill, 7)
        }
    }

    /// At rest against it, and down at each stroke.
    private func mallet(_ x: CGFloat, _ y: CGFloat, _ hit: CGFloat, _ side: CGFloat) {
        at(x, y, side * (18 - sin(hit * pi) * 46)) {
            limb(start(0, 0) { $0.to(36, -28) }, shade(0.75), 6, 2)
            circle(-3, 3, 11, ground)
            circle(-3, 3, 8.5, ink)
        }
    }
}
