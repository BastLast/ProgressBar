import UIKit

/// The cuckoo clock of WrongClock. Drawn the same on Android, in CuckooDrawing.kt.
extension Crayon {
    /// The chalet around the dial, whose middle and radius are told, down to the plate that gives the hour.
    func chalet(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ hasPlate: Bool) {
        let (eaves, top) = (y - size - 8, y - size - 76)
        let half = size + 16
        box(x - half + 8, eaves - 6, x + half - 8, y + size + 16, 8, shade(0.22))
        each(5) { plank in line(x - half + 16, eaves + 22 + plank * 40, x + half - 16, eaves + 22 + plank * 40, shade(0.15), 2.5) }
        fill(through(x - half + 12, eaves, x, top + 4, x + half - 12, eaves), shade(0.22))
        // The door of the cuckoo, dark inside
        box(x - 25, eaves - 46, x + 25, eaves + 6, 22, shade(0.5))
        box(x - 20, eaves - 41, x + 20, eaves + 6, 18, ground)
        // Its roof, with snow on it
        for side in [-1, 1] as [CGFloat] {
            line(x, top, x + side * (half + 10), eaves + 8, shade(0.5), 13)
            line(x + side * 3, top - 5, x + side * (half - 6), eaves - 12, shade(0.85), 6)
            disc(x + side * (half + 4), eaves + 22, 5, fill)
        }
        if hasPlate {
            box(x - 46, y + size + 4, x + 46, y + size + 34, 7, shade(0.5))
            box(x - 42, y + size + 8, x + 42, y + size + 30, 5, ground)
        }
    }

    /// The dial alone: seen in a mirror, its figures are back to front.
    func cuckooDial(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ isMirrored: Bool) {
        disc(x, y, size, ground)
        ring(x, y, size - 1, shade(0.85), 5)
        each(12) { hour in
            let turn = hour * CGFloat.pi / 6
            if mod(hour, 3) != 0 { disc(x + (size - 15) * sin(turn), y - (size - 15) * cos(turn), 3, shade(0.6)) }
        }
        at(x, y, wide: either(isMirrored, -1, 1)) {
            write("12", 0, -size + 21, 21, shade(0.85))
            write("3", size - 20, 0, 21, shade(0.85))
            write("6", 0, size - 21, 21, shade(0.85))
            write("9", -size + 20, 0, 21, shade(0.85))
        }
    }

    /// A hand, carved at its end, turned by some degrees.
    func carvedHand(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ long: CGFloat, _ width: CGFloat, _ colour: UIColor) {
        at(x, y, turn: turn) {
            line(0, 8, 0, -long + 8, ground, width + 5)
            line(0, 8, 0, -long + 8, colour, width)
            fill(through(-width, -long + 14, 0, -long - 2, width, -long + 14, 0, -long + 24), colour)
        }
    }

    /// What swings under it, and the two cones that wind it up.
    func pendulum(_ x: CGFloat, _ top: CGFloat, _ low: CGFloat) {
        for side in [-1, 1] as [CGFloat] {
            let end = top + (low - top) * (0.5 + side * 0.14)
            line(x + side * 62, top - 4, x + side * 62, end, shade(0.4), 2)
            fill(through(x + side * 62 - 7, end, x + side * 62 + 7, end, x + side * 62 + 4, end + 24, x + side * 62, end + 28, x + side * 62 - 4, end + 24), shade(0.55))
        }
        at(x, top - 30, turn: 13 * sin(time * 3.2)) {
            line(0, 20, 0, low - top + 22, shade(0.5), 3.5)
            disc(0, low - top + 20, 11, fill)
            disc(-3, low - top + 17, 3, onFill.faded(0.3))
        }
    }

    /// The cuckoo, as far out of its door as told. It looks that way; it shakes its head when the hour is wrong, and sings when
    /// it is right.
    func cuckoo(_ x: CGFloat, _ y: CGFloat, _ out: CGFloat, _ look: CGFloat, _ no: CGFloat, _ song: CGFloat) {
        if out < 0.03 { return }
        let shaken = sin(no * 26) * no * 7
        clip(x - 120, y - 120, x + 120, y + 6) {
            at(x + shaken, y + 34 * (1 - out) - song * 3 * abs(sin(time * 14)), wide: 1 + 0.25 * song, high: 1 + 0.25 * song) {
                // What it stands on
                line(0, 4, 0, 30, shade(0.5), 5)
                for side in [-1, 1] as [CGFloat] {
                    at(side * 9, -14, turn: -side * (16 + 70 * song * abs(sin(time * 13)))) { oval(-5, -2, 5, 20, fill) }
                }
                oval(-13, -25, 13, 7, fill)
                oval(-8, -12, 8, 6, shade(0.9))
                disc(0, -27, 11.5, fill)
                line(-2, -38, -5, -44, fill, 3)
                line(2, -38, 3, -45, fill, 3)
                for side in [-1, 1] as [CGFloat] {
                    disc(side * 5 + look * 2, -30, 4, ink)
                    disc(side * 5 + look * 3.4, -30, 1.9, ground)
                }
                // Its beak, which opens
                fill(through(look * 3 - 4.5, -25, look * 3 + 4.5, -25, look * 8, -19 - 4 * song), onFill)
                fill(through(look * 3 - 4, -25, look * 3 + 4, -25, look * 3, -20), ink)
            }
        }
    }

    /// The notes of its song, away on both sides.
    func cuckooSong(_ x: CGFloat, _ y: CGFloat, _ song: CGFloat) {
        each(4) { note in
            let way = mod(time * 1.6 + note * 0.25, 1)
            let side = either(mod(note, 2) == 0, -1, 1)
            let seen = song * (1 - way)
            at(x + side * (34 + 60 * way), y - 14 - 26 * sin(way * 4), turn: side * 12) {
                oval(-6, -4, 5, 4, ink.faded(seen))
                line(4, 0, 4, -20, ink.faded(seen), 2.5)
                line(4, -20, max(4, 11), -14, ink.faded(seen), 2.5)
            }
        }
    }
}
