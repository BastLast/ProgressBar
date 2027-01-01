import UIKit

/// The button that runs away in RunawayButton, and is found in the snow in HoldButton. Drawn the same on Android, in BuddyDrawing.kt.
extension Crayon {
    /// What a button needs to be somebody: two eyes over its top edge, and two legs under it, which run as it does. The button
    /// itself is that of the phone. [shut] closes its eyes, [worn] makes it sweat.
    func buddy(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ lookX: CGFloat, _ lookY: CGFloat, _ shut: CGFloat, _ run: CGFloat, _ air: CGFloat, _ worn: CGFloat) {
        at(x, y, wide: size, high: size) {
            for side in [-1, 1] as [CGFloat] {
                let step = sin(run + side * CGFloat.pi / 2)
                let footX = side * 24 + step * 12
                let footY = 46 - max(0, cos(run + side * CGFloat.pi / 2)) * 7 * min(1, abs(run)) + air * 5
                line(side * 22, 28, footX, footY, shade(0.7), 7)
                line(footX, footY, footX + 9, footY, shade(0.7), 7)
                disc(side * 19, -33, 14, ground)
                disc(side * 19, -33, 12, ink)
                if shut > 0.6 {
                    arc(side * 19, -36, 7, 20, 140, ground, 3)
                } else {
                    disc(side * 19 + lookX * 5, -34 + lookY * 5, 5, ground)
                }
            }
            if worn > 0.1 {
                each(3) { drop in
                    let way = mod(time * 1.4 + drop / 3, 1)
                    let side = either(drop == 1, 1, -1)
                    disc(side * (38 + way * 26), -40 - 26 * sin(way * CGFloat.pi) + drop * 4, 2 + worn * 2.5, ink.faded(worn * (1 - way)))
                }
            }
        }
    }

    /// One of the ledges it runs to, which gives a little under it.
    func ledge(_ x: CGFloat, _ y: CGFloat, _ half: CGFloat, _ weight: CGFloat, _ called: CGFloat) {
        let low = y + weight * 4
        box(x - half, low, x + half, low + 12, 6, shade(0.34))
        line(x - half + 8, low + 2.5, x + half - 8, low + 2.5, pick(called > 0, fill, shade(0.55)), 3)
        for side in [-1, 1] as [CGFloat] { line(x + side * (half - 16), low + 12, x + side * (half - 30), low + 26, shade(0.24), 6) }
    }

    /// The dust of a start.
    func dust(_ x: CGFloat, _ y: CGFloat, _ age: CGFloat) {
        if age > 0.4 { return }
        each(5) { puff in disc(x + (puff - 2) * (14 + age * 70), y - 4 - age * 24 * mod(puff, 2), 3 + age * 16, ink.faded(0.5 - age * 1.25)) }
    }
}
