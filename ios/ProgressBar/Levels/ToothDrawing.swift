import UIKit

/// The tooth that waits for its Toothpaste, and its bathroom. Drawn the same on Android, in ToothDrawing.kt.
extension Crayon {
    /// The bar is a shelf over the basin: what stands on it, and what holds it.
    func bathroom(_ reach: CGFloat) {
        for side in [-1, 1] as [CGFloat] {
            box(side * (reach - 46) - 5, 8, side * (reach - 46) + 5, 26, 3, shade(0.34))
            disc(side * (reach - 46), 27, 5, shade(0.34))
        }
        // A glass with two brushes, a soap on its dish, a bottle
        line(-reach + 62, -34, -reach + 46, -86, shade(0.5), 5)
        line(-reach + 66, -34, -reach + 82, -80, fill, 5)
        line(-reach + 46, -86, -reach + 50, -72, shade(0.8), 11)
        line(-reach + 82, -80, -reach + 78, -67, shade(0.8), 11)
        box(-reach + 44, -50, -reach + 86, -9, 5, shade(0.3))
        box(reach - 176, -16, reach - 112, -9, 4, shade(0.34))
        box(reach - 168, -32, reach - 120, -16, 9, shade(0.6))
        box(reach - 86, -56, reach - 50, -9, 7, shade(0.3))
        box(reach - 76, -70, reach - 60, -54, 3, shade(0.5))
        line(reach - 68, -70, reach - 88, -74, shade(0.5), 6)
    }

    /// The brush held out under the neck, its hairs up.
    func brush(_ left: CGFloat, _ right: CGFloat, _ y: CGFloat) {
        each(11) { tuft in
            let x = left + 8 + tuft * 9
            if x < right - 20 { line(x, y + 4, x, y + 17, shade(0.85), 6) }
        }
        line(left + 4, y + 23, right + 60, y + 23, shade(0.45), 11)
    }

    /// The tooth, which holds the handle: it opens its mouth wider and wider as the paste comes, sulks when it is taken back, and
    /// shines at the end.
    func tooth(_ x: CGFloat, _ y: CGFloat, _ come: CGFloat, _ sulk: CGFloat, _ glad: CGFloat) {
        let hop = glad * abs(sin(time * 12)) * 8 + come * abs(sin(time * 7)) * 2
        // An arm on the handle, and the other one in the air when all is well
        line(x - 20, y - hop, x - 36, y + 42 - hop * 0.5, ink, 6)
        line(x - 36, y + 42 - hop * 0.5, x - 24, y + 78, ink, 6)
        disc(x - 24, y + 78, 6, ink)
        line(x + 20, y - hop, x + 36, y + 16 - hop - 34 * glad, ink, 6)
        at(x, y - hop, turn: 3 * sin(time * 2)) {
            fill(from(-27, -24) {
                $0.curve(-27, -44, -8, -40, 0, -34)
                $0.curve(8, -40, 27, -44, 27, -24)
                $0.curve(28, -4, 20, 4, 18, 30)
                $0.curve(14, 40, 6, 30, 5, 16)
                $0.curve(3, 10, -3, 10, -5, 16)
                $0.curve(-6, 30, -14, 40, -18, 30)
                $0.curve(-20, 4, -28, -4, -27, -24)
                $0.close()
            }, ink)
            for side in [-1, 1] as [CGFloat] {
                if glad > 0.5 {
                    arc(side * 10, -18, 5, 200, 140, ground, 3)
                } else {
                    // It looks at the tube
                    disc(side * 10 - 2, -19, 4, ground)
                }
                if sulk > 0.3 { line(side * 15, -29, side * 5, -25, ground, 3) }
            }
            let open = 2 + 5 * come
            if sulk > 0.3 {
                arc(0, 2, 6, 200, 140, ground, 3)
            } else {
                oval(-6, -7, 6, -7 + open * 1.6, ground)
            }
            if glad > 0.1 {
                for side in [-1, 1] as [CGFloat] { star(side * 36, -34 + side * 8, 9 * glad) }
            }
        }
    }

    /// A gleam, with four points.
    func star(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
        at(x, y, turn: 20 * sin(time * 5)) {
            fill(through(0, -size, size * 0.24, -size * 0.24, size, 0, size * 0.24, size * 0.24, 0, size, -size * 0.24, size * 0.24, -size, 0, -size * 0.24, -size * 0.24), ink)
        }
    }
}
