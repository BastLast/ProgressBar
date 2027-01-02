import UIKit

/// The bar of PouringGlasses, and who keeps it. Drawn the same on Android, in BarmanDrawing.kt.
extension Crayon {
    /// The cups behind, one on the other, out of the light, on both sides of the one who serves.
    func cups(_ left: CGFloat, _ right: CGFloat, _ y: CGFloat) {
        for side in [-1, 1] as [CGFloat] {
            let start = either(side < 0, left, 96)
            let end = either(side < 0, -96, right)
            line(start, y, end, y, shade(0.2), 4)
            each(7) { one in
                let x = start + 20 + one * (end - start - 40) / 6
                each(sin(one * 2.3 + side) > 0 ? 3 : 2) { high in
                    let low = y - 2 - high * 21
                    box(x + 6, low - 15, x + 18, low - 4, 5, shade(0.2))
                    box(x + 9, low - 12, x + 15, low - 7, 2, ground)
                    box(x - 12, low - 19, x + 12, low, 5, shade(0.15))
                }
            }
        }
    }

    /// The barman, seen over the number he leans on: he follows what is poured, holds his head when it overflows, and throws his
    /// arms up when the glass is exactly full.
    func barman(_ x: CGFloat, _ y: CGFloat, _ lookX: CGFloat, _ lookY: CGFloat, _ worry: CGFloat, _ glad: CGFloat) {
        let hop = glad * abs(sin(time * 12)) * 7
        at(x, y - hop) {
            // His shirt, his waistcoat and his bow tie
            box(-32, 27, 32, 62, 14, shade(0.85))
            fill(through(-32, 34, -12, 28, 0, 62, -32, 62), shade(0.3))
            fill(through(32, 34, 12, 28, 0, 62, 32, 62), shade(0.3))
            fill(through(-12, 26, 0, 32, -12, 39), fill)
            fill(through(12, 26, 0, 32, 12, 39), fill)
            for side in [-1, 1] as [CGFloat] {
                // On the number, on his cheeks, or in the air
                let handX = side * (40 - 16 * worry + 12 * glad)
                let handY = 58 - 52 * worry - 74 * glad
                line(side * 30, 42, side * (46 + 4 * worry), 50 - 20 * worry - 34 * glad, shade(0.85), 10)
                line(side * (46 + 4 * worry), 50 - 20 * worry - 34 * glad, handX, handY, shade(0.85), 9)
                disc(handX, handY, 7.5, ink)
            }
            disc(0, 0, 27, ground)
            disc(0, 0, 24, ink)
            // Parted hair, and a moustache
            fill(from(-24, -3) {
                $0.curve(-24, -32, 24, -32, 24, -3)
                $0.curve(16, -18, 2, -16, -4, -20)
                $0.curve(-10, -12, -20, -14, -24, -3)
                $0.close()
            }, shade(0.34))
            for side in [-1, 1] as [CGFloat] {
                let wide = 3.2 + 2.2 * worry
                if glad > 0.5 {
                    arc(side * 9, -1, 4.5, 200, 140, ground, 3)
                } else {
                    disc(side * 9 + lookX * 4, -2 + lookY * 4, wide, ground)
                }
                fill(from(0, 9) {
                    $0.bend(side * 9, 4, side * 17, 12)
                    $0.bend(side * 8, 16, 0, 12)
                    $0.close()
                }, shade(0.34))
            }
            if worry > 0.3 { disc(0, 17, 3.5, ground) }
            if worry > 0.3 {
                each(3) { drop in
                    let way = mod(time * 1.8 + drop / 3, 1)
                    disc(either(drop == 1, 1, -1) * (26 + way * 18), -22 + way * way * 30, 3, ink.faded(1 - way))
                }
            }
        }
    }
}
