import UIKit

/// What only the HARDCORE version of some levels has. Drawn the same on Android, in levels/hard/Lot5Hard.kt.
extension Crayon {
    /// On the wall of GameAsleep: how long to sleep, and how long that is, once round.
    func tenSeconds(_ x: CGFloat, _ y: CGFloat) {
        for side in [-1, 1] as [CGFloat] {
            disc(x + side * 19, y - 33, 10, shade(0.5))
            line(x + side * 22, y + 32, x + side * 27, y + 41, shade(0.5), 5)
        }
        disc(x, y, 38, shade(0.5))
        disc(x, y, 32, ground)
        each(10) { second in
            let way = second * CGFloat.pi / 5
            let isPast = mod(time, 10) >= second
            disc(x + 26 * sin(way), y - 26 * cos(way), 2.8, pick(isPast, fill, shade(0.35)))
        }
        write("10 s", x, y, 17, ink)
    }

    /// The fog that hides the tower of MinuteStrike, as far over it as told: nothing is seen of the hour any more.
    func fog(_ left: CGFloat, _ right: CGFloat, _ over: CGFloat) {
        let away = (1 - over) * 420
        let wide = right - left
        each(24) { puff in
            let column = mod(puff, 4)
            let row = (puff - column) / 4
            let x = left + wide * (column + 0.5) / 4 + away + 9 * sin(time * 0.9 + puff * 1.7)
            let y = -128 + row * 54 + 5 * cos(time * 1.1 + puff * 2)
            disc(x, y, 48 + 7 * sin(puff * 2.3), shade(0.26))
        }
        each(7) { puff in
            let x = left + wide * (0.16 + 0.7 * mod(puff * 0.38, 1)) + away + 11 * sin(time * 0.7 + puff * 1.7)
            let y = -118 + puff * 42
            arc(x, y, 26, 190, 130, shade(0.42), 6)
        }
        write("?", (left + right) / 2 + away, 4, 54, shade(0.6))
    }
}
