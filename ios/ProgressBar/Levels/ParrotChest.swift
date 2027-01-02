import UIKit

/// The bar of `NumberPadlock` bars a chest, and its padlock hangs from it. The parrot of the house reads the number of
/// the level again and again: that is the code.
final class ParrotChest: Chalk {
    var isOpen = false

    /// How full the bar is, from 0 to 1.
    var full: CGFloat = 0

    /// What is left of a jolt of the padlock, and of a word of the parrot, from 1 to 0.
    private var jolt: CGFloat = 0
    private var word: CGFloat = 0
    private var nextWord: CGFloat = 1.4

    /// In the hard version, how near the number is to changing, from 0 to 1.
    var alarm: CGFloat = 0
    private var open: CGFloat = 0
    private var flight: CGFloat = 0

    func resist() {
        jolt = 1
    }

    func speak() {
        word = 1
        Sounds.shared.play(.parrot)
    }

    override func live(_ seconds: CGFloat) {
        jolt = max(0, jolt - seconds * 2.2)
        word = max(0, word - seconds * 1.6)
        nextWord -= seconds
        if nextWord < 0 && !isOpen {
            nextWord = 3.2
            speak()
        }
        open = pick(isOpen, min(1, open + seconds * 4.5), 0)
        flight = pick(isOpen, flight + seconds, 0)
        if isOpen && bits.count < 14 {
            let coin = f(bits.count)
            bit(-150 + coin * 24, 20, (coin - 6) * 14, -150 - 30 * abs(sin(coin * 7)), 0.7, 6)
        }
    }

    override func picture() {
        let lift = ease(open)
        // What shines inside once it is ajar
        if lift > 0 {
            paint(start(-214, 60) {
                $0.to(-290, -40 * lift)
                $0.to(290, -40 * lift)
                $0.to(214, 60)
                $0.close()
            }, faded(fill, 0.3 * lift))
            for coin in bits {
                circle(coin.x, coin.y + coin.gone * coin.gone * 90, coin.size, fill)
            }
        }
        chest(lift)
        box(-reach, 54, reach, 70, 8, ground)
        box(-reach, 54, reach, 70, 8, track)
        if full > 0 {
            box(-reach, 54, -reach + 2 * reach * full, 70, 8, fill)
        }
        hooks()
        at(-reach + 62 + flight * 60, 49 - flight * flight * 300) { parrot() }
        padlock(lift)
    }

    private func chest(_ lift: CGFloat) {
        let wood = shade(0.27)
        let iron = shade(0.5)
        part(round(-236, 62, 236, min(low - 10, 214), 10), wood)
        for board in 0..<3 {
            line(-226, 98 + f(board) * 32, 226, 98 + f(board) * 32, shade(0.18), 3)
        }
        at(0, 60 - lift * 26, lift * -5) {
            part(start(-242, 2) {
                $0.curve(-242, -56, -206, -52, -180, -52)
                $0.to(180, -52)
                $0.curve(206, -52, 242, -56, 242, 2)
                $0.close()
            }, shade(0.33))
            line(-222, -24, 222, -24, shade(0.22), 3)
            for side in both {
                box(side * 176 - 13, -52, side * 176 + 13, 2, 0, iron)
                circle(side * 176, -40, 3.4, ground)
                circle(side * 176, -14, 3.4, ground)
            }
        }
        for side in both {
            box(side * 176 - 13, 64, side * 176 + 13, min(low - 10, 214), 2, iron)
            circle(side * 176, 112, 3.4, ground)
            circle(side * 176, 150, 3.4, ground)
            circle(side * 176, 188, 3.4, ground)
        }
    }

    /// What the bar rests in.
    private func hooks() {
        for side in both {
            limb(start(side * 176, 88) { $0.bend(side * 180, 74, side * 176, 48) }, shade(0.66), 9, 2)
        }
    }

    private func padlock(_ lift: CGFloat) {
        let shakes = sin(jolt * 22) * jolt * 5
        at(shakes, 0, shakes * 0.6) {
            let up = lift * 24 + jolt * abs(sin(jolt * 14)) * 7
            limb(start(-34, 100) {
                $0.to(-34, 62 - up)
                $0.curve(-34, 20 - up, 34, 20 - up, 34, 62 - up)
                $0.to(34, 100 - lift * 22)
            }, ink, 13)
            part(round(-94, 86, 94, 190, 28), fill, 5)
            line(-62, 96, 62, 96, faded(onFill, 0.3), 3.5)
        }
    }

    /// Its feet are on the bar; it looks at the number, and says it.
    private func parrot() {
        let says = sin(word * pi * 3) * word
        let beak = max(0, says) * 24
        let flaps = pick(isOpen, sin(time * 40) * 50, alarm * sin(time * 30) * 14)
        let leaning = 8 + max(0, says) * 10 + wave(0.3) * 3
        paint(start(-12, -14) {
            $0.to(-40, 42)
            $0.to(-26, 44)
            $0.to(2, -6)
            $0.close()
        }, shade(0.42))
        line(-3, -4, -3, 1, shade(0.7), 5)
        line(7, -4, 7, 1, shade(0.7), 5)
        at(0, -2, leaning) {
            part(start(-14, 0) {
                $0.curve(-30, -30, -18, -58, 2, -62)
                $0.curve(26, -62, 24, -18, 12, 0)
                $0.close()
            }, shade(0.62))
            for feather in 0..<3 {
                limb(start(-2, -76) { $0.bend(-10 - f(feather) * 6, -92 - alarm * 8, -20 - f(feather) * 9, -90 + f(feather) * 9 - alarm * 12) }, fill, 6, 0)
            }
            part(disc(4, -68, 19, 18), shade(0.8))
            // Its beak, upper then lower
            at(14, -62, beak) {
                part(start(-2, 0) {
                    $0.to(14, 2)
                    $0.bend(8, 13, -4, 10)
                    $0.close()
                }, shade(0.5), 2)
            }
            part(start(12, -79) {
                $0.curve(32, -80, 36, -62, 27, -52)
                $0.curve(26, -60, 20, -62, 12, -62)
                $0.close()
            }, fill, 2.5)
            circle(7, -71, 6, ink)
            if mod(time, 4.1) > 0.14 {
                circle(8, -72, 3, ground)
            } else {
                line(3, -71, 11, -71, ground, 3)
            }
            at(-8, -44, flaps) {
                part(start(6, -6) {
                    $0.curve(-20, -10, -22, 24, -12, 44)
                    $0.curve(6, 38, 14, 12, 6, -6)
                    $0.close()
                }, fill, 2.5)
            }
        }
        // It says what it reads
        if word > 0.1 && !isOpen {
            for ring in 0..<3 {
                arc(34, -76, 12 + f(ring) * 9, -58, 62, faded(ink, word * (1 - f(ring) * 0.28)), 3.4)
            }
        }
    }

    /// How low the bar is, and the middle of the wheels of its padlock.
    let bar: CGFloat = 62
    let wheels: CGFloat = 142
}
