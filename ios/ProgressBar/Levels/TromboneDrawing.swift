import UIKit

/// The trombone of SliderStop. Drawn the same on Android, in TromboneDrawing.kt.
extension Crayon {
    /// The trombone, whose slide is pulled out to there: blown, its bell swells with how right the note is, and quivers when it is
    /// not.
    func trombone(_ slide: CGFloat, _ blow: CGFloat, _ right: CGFloat, _ grip: CGFloat) {
        let brass = shade(0.72)
        let dark = shade(0.42)
        let sour = blow * (1 - right)
        // What stays: the pipe from the mouth, the turn at the back, the bell
        for y in [142, 170] as [CGFloat] { line(-232, y, slide + 190, y, dark, 6) }
        line(-296, 170, -232, 170, brass, 7)
        fill(through(-312, 159, -294, 166, -294, 174, -312, 181), brass)
        arc(-232, 110, 32, 90, 180, brass, 9)
        line(-232, 142, -196, 142, brass, 9)
        line(-232, 78, 60, 78, brass, 9)
        line(-150, 78, -150, 142, dark, 5)
        box(-238, 73, -226, 83, 3, ink)
        at(60, 78, turn: sin(time * 34) * sour * 2.2, wide: 1 + 0.06 * blow * right * abs(sin(time * 9)), high: 1 + 0.1 * blow * right) {
            fill(from(-20, -4.5) {
                $0.curve(60, -6, 104, -12, 142, -46)
                $0.to(142, 46)
                $0.curve(104, 12, 60, 6, -20, 4.5)
                $0.close()
            }, brass)
            oval(135, -47, 149, 47, ink)
            oval(138, -42, 147, 42, dark)
        }
        // What slides, and is held
        let end = slide + 225
        for y in [142, 170] as [CGFloat] { line(slide, y, end, y, fill, 9) }
        arc(end, 156, 14, -90, 180, fill, 9)
        line(slide, 142, slide, 170, fill, 8)
        disc(slide, 156, 21 + grip * 2, ground)
        disc(slide, 156, 18 + grip * 2, fill)
        each(3) { mark in line(slide - 6 + mark * 6, 150, slide - 6 + mark * 6, 162, onFill.faded(0.6), 2.5) }
    }

    /// What comes out of the bell: wide and even waves for the right note, short and broken ones for the others.
    func soundOf(_ x: CGFloat, _ y: CGFloat, _ blow: CGFloat, _ right: CGFloat, _ edge: CGFloat) {
        if blow < 0.02 { return }
        each(4) { wave in
            let way = mod(time * 1.5 + wave * 0.25, 1)
            let long = 30 + right * 34
            arc(x - 40, y + sin(time * 30 + wave) * (1 - right) * 4, 54 + way * (30 + right * 70), -long / 2, long, pick(right > 0.9, fill, ink).faded(blow * (1 - way) * (0.25 + right * 0.75)), 3 + right * 3)
        }
        // A note rises from it, upright when it is right
        each(3) { note in
            let way = mod(time * 0.55 + note / 3, 1)
            let seen = blow * sin(way * CGFloat.pi)
            let size = 0.6 + right * 0.6
            at(x + 24 + (edge - x - 40) * way, y - 4 - way * 16 + sin(way * 9 + note) * 6, turn: sin(time * 9 + note) * (1 - right) * 50 + 8, wide: size, high: size) {
                oval(-9, -6, 7, 6, ink.faded(seen))
                line(6, 0, 6, -32, ink.faded(seen), 3.5)
                line(6, -32, 17, -24, ink.faded(seen), 4)
            }
        }
    }
}
