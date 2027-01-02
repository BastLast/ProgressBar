import UIKit

/// The bar of `MissingPiece` is a bridge over a river, and a van cannot cross until the piece that is on the barge is
/// back in its hole.
final class GapBridge: Chalk {
    /// The middle of the hole, half as long as it is, and where the barge has the piece.
    var gap: CGFloat = 0
    var half: CGFloat = 61
    var home: CGFloat = 105

    /// Whether the piece is in, and how far the van has gone since, from 0 to 1.
    var isFitted = false
    var gone: CGFloat = 0

    /// From 1 to 0 once the piece was touched: the edges of the hole light up.
    var glow: CGFloat = 0

    /// From 1 to 0 once the piece fell beside the hole.
    var splash: CGFloat = 0
    private var hop: CGFloat = 0

    /// Where the front of the van is, never in front of the number while it waits, and what is full behind it.
    private var stop: CGFloat { min(gap - half - 36, -76) }
    private var front: CGFloat { stop + (right + 110 - stop) * gone }

    /// The horn: a van that is asked nothing waits with patience, then less.
    private var honks: CGFloat { pick(!isFitted && !calm && mod(time, 4.2) > 3.7, 1, 0) }

    private var wasHonking = false

    override func live(_ seconds: CGFloat) {
        if honks > 0 && !wasHonking { Sounds.shared.play(.horn) }
        wasHonking = honks > 0
        glow = max(0, glow - seconds * 1.3)
        splash = max(0, splash - seconds * 1.4)
        hop = near(hop, pick(gone > 0 && gone < 1, 1, honks), 12, seconds)
    }

    override func picture() {
        river()
        barge()
        piers()
        deck(-reach, gap - half, true)
        deck(gap + half, reach, false)
        if isFitted {
            deck(gap - half - 2, gap + half + 2, true)
        }
        edges()
        van()
    }

    private func river() {
        let from = home + 34
        box(-right - 4, from, right + 4, low + 4, 0, shade(0.1))
        for wave in 0..<22 {
            let x = mod(f(wave * 137 % 100) / 100 * right * 2 + pick(calm, 0, time * 12), right * 2) - right
            let y = from + 9 + f(wave * 53 % 100) / 100 * max(10, low - from - 14)
            line(x - 13, y, x + 13, y, shade(0.2), 3)
        }
    }

    /// Flat, for what it carries to be seen.
    private func barge() {
        let y = home + 26
        part(start(-half - 34, y) {
            $0.to(half + 62, y)
            $0.bend(half + 56, y + 24, half + 34, y + 24)
            $0.to(-half - 16, y + 24)
            $0.bend(-half - 30, y + 24, -half - 34, y)
            $0.close()
        }, shade(0.42), 0)
        box(half + 18, y - 34, half + 50, y, 5, shade(0.55))
        box(half + 25, y - 27, half + 43, y - 13, 3, ground)
        line(-half - 26, y + 8, half + 54, y + 8, shade(0.25), 3)
        line(half + 44, y - 36, half + 44, y - 46, shade(0.42), 7)
    }

    private func piers() {
        for side in both {
            let x = side * reach * 0.8
            part(start(x - 17, 20) {
                $0.to(x + 17, 20)
                $0.to(x + 24, home + 46)
                $0.to(x - 24, home + 46)
                $0.close()
            }, shade(0.3), 0)
            line(x - 26, home + 46, x + 26, home + 46, shade(0.34), 6)
        }
    }

    /// A road on top, and a row of arches cut out of what carries it.
    private func deck(_ from: CGFloat, _ to: CGFloat, _ isFull: Bool) {
        if to - from < 12 {
            return
        }
        let path = round(from, -24, to, 24, 7)
        paint(path, track)
        clip(path) {
            let full = pick(isFull, to, front - 40)
            if full > from {
                box(from, -24, full, 24, 0, fill)
            }
            let arches = max(1, f(whole((to - from) / 40)))
            let wide = (to - from) / arches
            for arch in 0..<whole(arches) {
                let x = from + wide * (f(arch) + 0.5)
                paint(start(x - wide * 0.34, 28) {
                    $0.to(x - wide * 0.34, 12)
                    $0.curve(x - wide * 0.34, -8, x + wide * 0.34, -8, x + wide * 0.34, 12)
                    $0.to(x + wide * 0.34, 28)
                    $0.close()
                }, faded(ground, 0.55))
            }
        }
    }

    /// What is torn off, and lights up when the piece that fits is in hand.
    private func edges() {
        if isFitted {
            return
        }
        for side in both {
            let x = gap + side * half
            for bar in 0..<3 {
                line(x, -15 + f(bar) * 14, x - side * (9 + f(bar % 2) * 6), -15 + f(bar) * 14, shade(0.5), 3.4)
            }
        }
        if glow > 0 {
            trace(round(gap - half + 3, -24, gap + half - 3, 24, 7), faded(ink, glow), 4)
        }
        if splash > 0 {
            for drop in 0..<7 {
                let way = 1 - splash
                let x = gap + (f(drop) - 3) * 22 * (0.4 + way)
                circle(x, home + 40 - sin(way * pi) * (70 - abs(f(drop) - 3) * 14), 5 * splash + 1, shade(0.7))
            }
        }
    }

    /// Its front first, seen from its side.
    private func van() {
        let bounce = abs(sin(time * 24)) * hop * 2.4 + wave(3.4) * 0.4
        if honks > 0 {
            for sound in 0..<2 {
                arc(front + 4, -44, 11 + f(sound) * 9, -36, 72, shade(0.7), 3.4)
            }
        }
        at(front, -24 - bounce) {
            for wheel in both {
                circle(-44 + wheel * 25, -7 + bounce, 12.5, ground)
            }
            part(start(-88, -11) {
                $0.to(-88, -50)
                $0.bend(-88, -57, -81, -57)
                $0.to(-25, -57)
                $0.bend(-15, -57, -9, -37)
                $0.bend(0, -34, 0, -24)
                $0.to(0, -11)
                $0.close()
            }, ink, 3)
            box(-88, -28, -32, -21, 0, fill)
            paint(start(-28, -50) {
                $0.to(-24, -50)
                $0.bend(-18, -50, -14, -36)
                $0.to(-28, -36)
                $0.close()
            }, ground)
            circle(-4, -25, 3.6, fill)
            line(-32, -52, -32, -14, shade(0.6), 2.4)
            box(-91, -15, 3, -9, 3, shade(0.5))
        }
        for wheel in both {
            circle(front - 44 + wheel * 25, -31, 9.5, shade(0.5))
            at(front - 44 + wheel * 25, -31, front * 6) { line(-4, 0, 4, 0, ground, 3.4) }
        }
    }
}
