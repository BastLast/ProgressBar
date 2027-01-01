import UIKit

/// Each of the seven keys of `PianoKeys` lights a candle on top of an old piano, the bar: none burns for long, and all
/// have to at once.
final class CandlePiano: Chalk {
    /// From the middle of a key to that of the next one, and where they start and end.
    var pitch: CGFloat = 84
    var keyTop: CGFloat = 48
    var keyLow: CGFloat = 166

    /// How much of its flame each candle still has, from 0 to 1.
    var flames = floats(7, 0)

    /// Whether a finger plays.
    var isPlayed = false
    private var rest: CGFloat = 0
    private var pressed = floats(7, 0)
    private var smoke = floats(7, 0)

    private func x(_ key: Int) -> CGFloat { f(key - 3) * pitch }

    override func live(_ seconds: CGFloat) {
        rest = pick(isPlayed, 0, rest + seconds)
        for key in 0..<7 {
            if flames[key] > 0 {
                smoke[key] = 1
            } else {
                smoke[key] = max(0, smoke[key] - seconds * 1.4)
            }
            pressed[key] = near(pressed[key], pick(flames[key] > 0, 1, 0), 20, seconds)
        }
    }

    override func picture() {
        body()
        for key in 0..<7 {
            white(key)
        }
        // The black keys are only there to say piano
        for key in 0..<6 {
            if key != 2 {
                let middle = x(key) + pitch / 2
                let y = (lift(key) + lift(key + 1)) / 2
                let high = (keyLow - keyTop) * 0.5
                box(middle - pitch * 0.25, keyTop - 4 + y, middle + pitch * 0.25, keyTop + high + y, 7, ground)
                box(middle - pitch * 0.2, keyTop - 2 + y, middle + pitch * 0.2, keyTop + high - 4 + y, 5, shade(0.5))
            }
        }
        for key in 0..<7 {
            candle(key)
        }
    }

    /// From time to time, a wave goes through the keys the way the finger should.
    private func lift(_ key: Int) -> CGFloat {
        if rest <= 0 || calm {
            return 0
        }
        let now = mod(rest, 3) * 12 - 9
        return max(0, 1 - abs(now - f(key)) / 1.6) * -12
    }

    private func body() {
        box(-reach - 20, -12, reach + 20, low + 30, 14, shade(0.2))
        box(-reach - 30, -15, reach + 30, 15, 15, shade(0.34))
        box(-pitch * 3.5 - 14, keyTop - 14, pitch * 3.5 + 14, keyLow + 20, 10, ground)
        box(-pitch * 3.5 - 14, keyTop - 14, pitch * 3.5 + 14, keyTop - 5, 4, faded(fill, 0.5))
        for side in both {
            // Its ends, carved as they were
            let x = side * (pitch * 3.5 + 14 + (reach + 20 - pitch * 3.5 - 14) / 2)
            if reach + 20 - pitch * 3.5 > 46 {
                ring(x, (keyTop + keyLow) / 2 - 16, 14, shade(0.34), 4)
                circle(x, (keyTop + keyLow) / 2 - 16, 5, shade(0.34))
                line(x, (keyTop + keyLow) / 2 + 8, x, keyLow + 6, shade(0.34), 4)
            }
        }
    }

    private func white(_ key: Int) {
        let y = lift(key) + pressed[key] * 7
        let half = pitch / 2 - 3.5
        let isLit = flames[key] > 0
        let path = start(x(key) - half, keyTop + y) {
            $0.to(x(key) + half, keyTop + y)
            $0.to(x(key) + half, keyLow + y - 11)
            $0.bend(x(key) + half, keyLow + y, x(key) + half - 11, keyLow + y)
            $0.to(x(key) - half + 11, keyLow + y)
            $0.bend(x(key) - half, keyLow + y, x(key) - half, keyLow + y - 11)
            $0.close()
        }
        paint(path, tint(isLit, fill, shade(0.8)))
        line(x(key) - half + 8, keyLow + y - 8, x(key) + half - 8, keyLow + y - 8, tint(isLit, faded(onFill, 0.3), shade(0.55)), 4)
    }

    /// Burnt down by many evenings, and the lowest under the number.
    private func candle(_ key: Int) {
        let x = x(key)
        let high = pick(key == 3, 9, 14 + f(key * 5 % 3) * 6)
        box(x - 13, -19, x + 13, -14, 2.5, shade(0.6))
        box(x - 7, -19 - high, x + 7, -18, 3, ink)
        line(x - 4.5, -17 - high, x - 4.5, -17 - high * 0.5, shade(0.7), 3)
        let wick = -19 - high
        line(x, wick, x, wick - 4, shade(0.5), 2)
        let flame = flames[key]
        if flame > 0 {
            let grown = pick(key == 3, 0.55, 1) * (0.45 + 0.55 * flame)
            let lean = wave(2.3, f(key) * 2) * 3
            circle(x, wick - 9 * grown, 21 * grown, faded(fill, 0.22))
            paint(start(x, wick - 27 * grown) {
                $0.curve(x + 3 + lean, wick - 17 * grown, x + 9 * grown, wick - 11 * grown, x + 7 * grown, wick - 4)
                $0.curve(x + 5 * grown, wick + 1, x - 5 * grown, wick + 1, x - 7 * grown, wick - 4)
                $0.curve(x - 9 * grown, wick - 11 * grown, x - 3 + lean, wick - 17 * grown, x, wick - 27 * grown)
                $0.close()
            }, fill)
            oval(x, wick - 5 * grown, 2.6 * grown, 5 * grown, ground)
        } else if smoke[key] > 0 {
            let up = (1 - smoke[key]) * 16
            trace(start(x, wick - 5 - up) { $0.curve(x + 7, wick - 11 - up, x - 7, wick - 15 - up, x, wick - 21 - up) }, faded(ink, 0.5 * smoke[key]), 2.6)
        }
    }
}
