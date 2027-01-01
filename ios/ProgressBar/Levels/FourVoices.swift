import UIKit

/// The squares of `Melody` are four singers, from the lowest voice to the highest, under a curtain that hangs from the
/// bar: they sing a tune, and wait to be made to sing it again.
final class FourVoices: Chalk {
    /// How far apart they are, and where the stage is.
    let apart: CGFloat = 118
    var stage: CGFloat = 190

    /// Whether it is the turn of the player, and whether all is sung.
    var isListening = false
    var isDone = false
    private var voices = floats(4, 0)
    private var awake: CGFloat = 0
    private var wince: CGFloat = 0

    /// They take their place from the left, the largest first.
    func place(_ which: Int) -> CGFloat { (f(which) - 1.5) * apart }
    func height(_ which: Int) -> CGFloat { 124 - f(which) * 13 }

    func sing(_ which: Int) {
        voices[which] = 1
        if !calm {
            bit(place(which) + 20, stage - height(which) - 6, 16, -46, 0.8, 1)
        }
    }

    /// A wrong note hurts all four.
    func suffer() {
        wince = 1
    }

    override func live(_ seconds: CGFloat) {
        for which in 0..<4 {
            voices[which] = pick(isDone, 1, max(0, voices[which] - seconds * 2.4))
        }
        awake = near(awake, pick(isListening || isDone, 1, 0), 9, seconds)
        wince = max(0, wince - seconds * 1.3)
    }

    override func picture() {
        curtain()
        box(-right - 4, stage, right + 4, low + 4, 0, shade(0.17))
        box(-right - 4, stage, right + 4, stage + 7, 0, shade(0.34))
        for which in 0..<4 {
            singer(which)
        }
        for note in bits {
            at(note.x + sin(note.gone * 7) * 5, note.y, sin(note.gone * 7) * 12) {
                oval(-3, 0, 7, 5, faded(ink, 1.6 * (1 - note.gone)))
                line(3.4, 0, 3.4, -22, faded(ink, 1.6 * (1 - note.gone)), 3)
                line(3.4, -22, 12, -16, faded(ink, 1.6 * (1 - note.gone)), 4)
            }
        }
    }

    /// Drawn aside, on its rings.
    private func curtain() {
        for side in both {
            let sway = wave(0.16, side) * 4
            for fold in 0..<5 {
                let x = side * (reach - 4 - f(fold) * 15)
                let to = side * (reach + 8 - f(fold) * 8)
                paint(start(x - 9, 4) {
                    $0.to(x + 9, 4)
                    $0.curve(x + 9 + sway, 60, to + 7, 70, to + 7, stage)
                    $0.to(to - 7, stage)
                    $0.curve(to - 7, 70, x - 9 + sway, 60, x - 9, 4)
                    $0.close()
                }, tint(fold % 2 == 0, shade(0.3), shade(0.22)))
            }
            for ring in 0..<5 {
                circle(side * (reach - 4 - f(ring) * 15), 9, 3.4, shade(0.6))
            }
        }
    }

    /// Dim while another sings, bright when asked; the mouth says how loud.
    private func singer(_ which: Int) {
        let x = place(which)
        let voice = voices[which]
        let high = height(which) * (1 + voice * 0.05)
        let wide = 38 - f(which) * 4.5
        let isBright = voice > 0.05
        let bright = pick(isBright, 1, 0.34 + awake * 0.36)
        let robe = tint(isBright, fill, faded(fill, 0.3 + awake * 0.38))
        let skin = shade(bright)
        let head = stage - high + 20
        let lean = wave(0.25, f(which)) * 1.5 + sin(wince * 30) * wince * 3
        at(x + lean, 0) {
            part(start(-wide * 0.62, head + 20) {
                $0.curve(-wide, head + 34, -wide, stage - 20, -wide * 1.08, stage)
                $0.to(wide * 1.08, stage)
                $0.curve(wide, stage - 20, wide, head + 34, wide * 0.62, head + 20)
                $0.close()
            }, ground, 0)
            paint(start(-wide * 0.62, head + 20) {
                $0.curve(-wide, head + 34, -wide, stage - 20, -wide * 1.08, stage)
                $0.to(wide * 1.08, stage)
                $0.curve(wide, stage - 20, wide, head + 34, wide * 0.62, head + 20)
                $0.close()
            }, robe)
            // A score, held with both hands, and what it stands on
            box(-17, head + 42, 17, head + 62, 3, ground)
            box(-14.5, head + 44.5, 14.5, head + 59.5, 2, skin)
            line(0, head + 45, 0, head + 59, ground, 2)
            for side in both {
                circle(side * 18, head + 54, 5.4, ground)
                circle(side * 18, head + 54, 4, skin)
            }
            at(0, head, voice * -4) { face(which, voice, skin) }
        }
    }

    private func face(_ which: Int, _ voice: CGFloat, _ skin: Ink) {
        circle(0, 0, 24.5, ground)
        circle(0, 0, 21.5, skin)
        hair(which)
        for side in both {
            if wince > 0.1 {
                line(side * 10, -6, side * 5, -2, ground, 2.6)
                line(side * 10, 2, side * 5, -2, ground, 2.6)
            } else if voice > 0.05 {
                arc(side * 7.5, -1, 3.6, 200, 140, ground, 2.6)
            } else {
                circle(side * 7.5, -2, pick(mod(time + f(which) * 0.9, 3.7) < 0.12, 0.8, 2.6), ground)
            }
        }
        oval(0, 9, 3 + voice * 3.4, 1.6 + voice * 7, ground)
        if which == 0 {
            // The bass has a moustache
            limb(start(-10, 6) { $0.bend(-4, 2, 0, 5); $0.bend(4, 2, 10, 6) }, ground, 3.4, 0)
        }
    }

    private func hair(_ which: Int) {
        let colour = shade(0.42)
        if which == 0 {
            for side in both {
                circle(side * 20, -4, 6, colour)
            }
        } else if which == 1 {
            paint(start(-22, -4) {
                $0.curve(-22, -30, 22, -30, 22, -4)
                $0.bend(8, -18, -22, -4)
                $0.close()
            }, colour)
        } else if which == 2 {
            paint(start(-22, 0) {
                $0.curve(-24, -30, 24, -30, 22, 0)
                $0.bend(0, -26, -22, 0)
                $0.close()
            }, colour)
            circle(0, -27, 9, colour)
        } else {
            for side in both {
                circle(side * 23, -10, 8, colour)
            }
            paint(start(-21, -6) {
                $0.curve(-20, -27, 20, -27, 21, -6)
                $0.bend(0, -19, -21, -6)
                $0.close()
            }, colour)
        }
    }
}
