import UIKit

/// The two queues of OtherQueue, at the tills of a shop. Drawn the same on Android, in CheckoutDrawing.kt.
extension Crayon {
    /// A belt, which is a bar, and its till, whose light blinks as it serves.
    func checkout(_ left: CGFloat, _ right: CGFloat, _ y: CGFloat, _ filled: CGFloat, _ colour: UIColor, _ busy: CGFloat, _ rank: Int) {
        box(left - 8, y - 12, right + 6, y + 16, 12, shade(0.24))
        box(left, y - 9, right, y + 9, 9, track)
        box(left, y - 9, left + max(18, (right - left) * filled), y + 9, 9, colour)
        line(left + 22, y + 16, left + 22, y + 32, shade(0.24), 7)
        line(right - 30, y + 16, right - 30, y + 32, shade(0.24), 7)
        line(left + 8, y + 33, right - 14, y + 33, shade(0.16), 3)
        // The till, and the number of the queue on its pole
        line(right - 4, y - 14, right - 4, y - 70, shade(0.34), 4)
        box(right - 17, y - 88, right + 9, y - 66, 5, pick(busy > 0.05, colour, shade(0.34)))
        write(pick(rank == 0, "1", "2"), right - 4, y - 77, 15, pick(busy > 0.05, ground, shade(0.8)))
    }

    /// Somebody in a queue, from their feet: one of four heads, looking at the other queue or ahead, up in the air when they
    /// hop, and leaning when they cannot stand it any more.
    func customer(_ x: CGFloat, _ y: CGFloat, _ kind: CGFloat, _ colour: UIColor, _ colourOfFace: UIColor, _ look: CGFloat, _ itch: CGFloat, _ glad: CGFloat) {
        at(x, y, turn: sin(time * 22) * itch * 6 + itch * look * 8) {
            let beat = sin(time * 3 + kind * 2) * 0.8
            line(-5, -9, -5, -2, colour, 6)
            line(5, -9, 5, -2, colour, 6)
            box(-12, -31 - beat, 12, -6, 9, colour)
            // An arm on the basket, or both in the air
            if glad > 0.3 {
                for side in [-1, 1] as [CGFloat] { line(side * 10, -24, side * 18, -42 + 4 * sin(time * 16 + side), colour, 5) }
            } else {
                line(9, -22, 18, -15, colour, 5)
            }
            disc(0, -41 - beat, 11, colour)
            if kind == 1 {
                box(-13, -50 - beat, 13, -45 - beat, 2, shade(0.85))
                box(-8, -60 - beat, 8, -48 - beat, 3, shade(0.85))
            }
            if kind == 2 {
                disc(0, -54 - beat, 6, shade(0.85))
            }
            if kind == 3 {
                each(3) { hair in line(-5 + hair * 5, -50 - beat, -7 + hair * 7, -57 - beat, shade(0.85), 3) }
            }
            for side in [-1, 1] as [CGFloat] { disc(3 + side * 4, -42 - beat + look * 2.5, 1.9, colourOfFace) }
            if itch > 0.2 { line(0, -35 - beat, 7, -36 - beat, colourOfFace, 2) }
            if glad > 0.3 { arc(3, -38 - beat, 4, 20, 140, colourOfFace, 2) }
        }
    }

    /// The basket they push along, with what they buy.
    func basket(_ x: CGFloat, _ y: CGFloat, _ colour: UIColor, _ kind: CGFloat) {
        fill(through(x - 9, y - 17, x + 11, y - 17, x + 8, y - 5, x - 6, y - 5), shade(0.55))
        disc(x - 4, y - 2.5, 2.5, shade(0.7))
        disc(x + 6, y - 2.5, 2.5, shade(0.7))
        if mod(kind, 2) == 0 {
            box(x - 6, y - 26, x, y - 17, 1.5, colour)
            disc(x + 5, y - 20, 4, shade(0.85))
        } else {
            line(x - 3, y - 17, x + 2, y - 29, shade(0.85), 4)
            box(x + 2, y - 23, x + 9, y - 17, 1.5, colour)
        }
    }

    /// Not that queue! What bursts over a head that has had enough.
    func hadEnough(_ x: CGFloat, _ y: CGFloat, _ seen: CGFloat) {
        each(3) { ray in
            let way = -CGFloat.pi / 2 + (ray - 1) * 0.6
            let (dx, dy) = (sin(way + CGFloat.pi / 2), -abs(sin(way)))
            line(x + dx * 8, y + dy * 8, x + dx * 17, y + dy * 17, ink.faded(seen), 3)
        }
    }
}
