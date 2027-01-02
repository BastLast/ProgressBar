import UIKit

/// The pump of FastButton, whose handle is the button, and the rubber bar it blows up. Drawn the same on Android, in PumpDrawing.kt.
extension Crayon {
    /// The rubber around the bar, more and more stretched, and its hole, until it is mended.
    func rubber(_ reach: CGFloat, _ full: CGFloat, _ beat: CGFloat, _ isMended: Bool) {
        let swell = 5 + full * 9 + beat * 3 + sin(time * 24) * full * 0.8
        box(-reach - 6 - swell, -8 - swell, reach + 6 + swell, 8 + swell, 8 + swell, shade(0.3))
        line(-reach + 20, -5 - swell, reach - 60, -5 - swell, shade(0.5), 2.5)
        let end = reach + 6 + swell
        if isMended {
            for turn in [-45, 45] as [CGFloat] { at(end - 8, 0, turn: turn) { box(-15, -5, 15, 5, 4, ink) } }
        } else {
            oval(end - 6, -4, end, 4, ground)
            // What it loses, and faster when it is full
            each(5) { puff in
                let way = mod(time * (1.2 + full * 1.6) + puff * 0.2, 1)
                disc(end + 6 + way * (26 + full * 34), sin(puff * 2.4 + time * 5) * way * 12, 2.5 + way * 6, ink.faded((0.15 + full * 0.5) * (1 - way)))
            }
        }
    }

    /// The pump on its feet, and its pipe up to the bar, where each stroke goes by. It comes in from below: a camera may be beside.
    func pump(_ reach: CGFloat, _ top: CGFloat, _ handle: CGFloat, _ strokes: [CGFloat]) {
        let left = -reach + 36
        let pipe = from(-24, 176) {
            $0.curve(-110, 206, left + 6, 190, left, 96)
            $0.curve(left - 2, 66, left, 40, left, 8)
        }
        trace(pipe, shade(0.45), 8)
        trace(pipe, shade(0.62), 2.5)
        for stroke in strokes {
            if stroke >= 0 && stroke < 1 {
                // First along the floor, then up
                let isLow = stroke < 0.65
                let t = either(isLow, stroke / 0.65, (stroke - 0.65) / 0.35)
                let u = 1 - t
                let x = either(isLow, mixed(u, t, -24, -110, left + 6, left), mixed(u, t, left, left - 2, left, left))
                let y = either(isLow, mixed(u, t, 176, 206, 190, 96), mixed(u, t, 96, 66, 40, 8))
                disc(x, y, 9, fill)
            }
        }
        // The rod, then the barrel over it
        line(0, handle, 0, 168, shade(0.8), 7)
        box(-24, top, 24, 184, 7, shade(0.3))
        box(-17, top + 12, -11, 172, 3, shade(0.45))
        box(-29, top - 7, 29, top + 5, 5, shade(0.5))
        line(-54, 188, 54, 188, shade(0.5), 7)
    }

    /// Along a curve between four places.
    func mixed(_ u: CGFloat, _ t: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
        let start = u * u * u * a + 3 * u * u * t * b
        return start + 3 * u * t * t * c + t * t * t * d
    }

    /// Air under the handle when it is pushed.
    func gasp(_ top: CGFloat, _ push: CGFloat) {
        if push < 0.05 { return }
        for side in [-1, 1] as [CGFloat] {
            each(2) { puff in disc(side * (36 + (1 - push) * 26), top - 2 - puff * 9, max(1, 6 * min(1, push * 1.5) - puff * 2), ink.faded(push * 0.5)) }
        }
    }
}
