import UIKit

/// What only the HARDCORE version of some levels has. Drawn the same on Android, in levels/hard/Lot5Hard.kt.
extension Crayon {
    /// On the wall of GameAsleep: how long to sleep, and how long that is, once round; then how long it was, from 0 on.
    func tenSeconds(_ x: CGFloat, _ y: CGFloat, _ slept: CGFloat) {
        for side in [-1, 1] as [CGFloat] {
            disc(x + side * 19, y - 33, 10, shade(0.5))
            line(x + side * 22, y + 32, x + side * 27, y + 41, shade(0.5), 5)
        }
        disc(x, y, 38, shade(0.5))
        disc(x, y, 32, ground)
        each(10) { second in
            let way = second * CGFloat.pi / 5
            let isPast = slept < 0 ? mod(time, 10) >= second : slept > second
            disc(x + 26 * sin(way), y - 26 * cos(way), 2.8, pick(isPast, fill, shade(0.35)))
        }
        write(slept < 0 ? "10 s" : "\(Int(slept)) s", x, y, slept < 0 ? 17 : 21, ink)
    }
}
