import UIKit

/// Let go of the slide where the bar is full, which is not at its end: it is that of a trombone, and only one place gives
/// the right note.
///
/// HARDCORE: the right note wanders, and has to be held for two seconds. Letting go is a fall.
final class SliderStop: Level {
    /// Where the slide is at first, how far it goes, and how high it is.
    static let travel: CGFloat = 220
    private static let first: CGFloat = -130, slide: CGFloat = 156
    private static let almostFull = 92.0, lifting = 0.15, good = 93.0, holding = 2.0
    override var fuse: Double { 30 }

    private let thumb = Grip()
    private var horn: Picture!, air: Picture!
    private var age: CGFloat = 0
    /// Where the slide is and looks to be, from 0 to 1, and how right that is, from 0 to 100.
    private var position = 0.0, shown: CGFloat = 0, value = 0.0
    /// How right it was lately, and when: a finger slips as it is lifted.
    private var lately: [(at: Double, value: Double)] = []
    private var blow: CGFloat = 0, right: CGFloat = 0
    /// How long the right note has been held, in the HARDCORE mode.
    private var held = 0.0
    /// Where the right note is.
    var peak: Double { hard(0.62, 0.62 + 0.13 * sin(Double(age) * 0.45)) }

    override func build() {
        let left = W / 2 + SliderStop.first, reach = barWidth / 2
        air = Picture(self, CGRect(x: 120, y: 10, width: reach - 90, height: 140)) { [unowned self] in
            Crayon(on: $0, time: self.age).soundOf(205, 78, self.blow, self.right, reach + 20)
        }
        horn = Picture(self, CGRect(x: -320, y: 24, width: 680, height: 166)) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        thumb.sized(76, 76).named("thumb")
        thumb.isAccessibilityElement = true
        thumb.accessibilityLabel = text("slider")
        add(thumb, left, barY + SliderStop.slide)
        thumb.onMove = { [unowned self] centre, _ in
            self.thumb.center.x = centre.x.clamped(left, left + SliderStop.travel)
            self.position = Double((self.thumb.center.x - left) / SliderStop.travel)
            self.listen()
        }
        thumb.onEnd = { [unowned self] _, _, hasMoved in
            if self.isHard { if hasMoved { self.fall() }; return }
            // A finger is not that precise: almost full is full, were it just before it was lifted
            let best = self.lately.filter { self.time - $0.at < SliderStop.lifting }.map(\.value).max() ?? 0
            self.filled = max(best, self.value) >= SliderStop.almostFull ? 100 : self.value
        }
    }

    private func listen() {
        value = (position > peak ? 100 - 100 * (position - peak) : 100 * position / peak).clamped(0, 100)
        bar.set(value)
    }

    override func tick(_ dt: Double) {
        if thumb.isHeld { lately = lately.suffix(30) + [(time, value)] }
        if isHard && thumb.isHeld {
            listen()
            held = value >= SliderStop.good ? held + dt : max(0, held - dt)
            if held > SliderStop.holding { filled = 100 }
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        shown = shown.towards(CGFloat(position), 26, dt)
        blow = blow.towards(thumb.isHeld || isWon ? 1 : 0, 12, dt)
        right = right.towards(value >= SliderStop.almostFull ? 1 : CGFloat(value) / 160, 14, dt)
        horn.redraw()
        air.redraw()
        // The longer its slide, the lower it goes
        Sounds.shared.loop(.trombone, share: thumb.isHeld && !isEnded ? Float(blow * (0.6 + 0.4 * right)) : 0, semitones: -7 * Float(shown))
    }

    private func paint(_ crayon: Crayon) {
        let idle = thumb.isHeld || position > 0 ? 0 : 3 * sin(age * 3), x = SliderStop.first + SliderStop.travel * shown
        crayon.trombone(x + idle, blow, right, thumb.isHeld ? 1 : 0)
        // How long it has been held
        if isHard && held > 0 { crayon.arc(x, SliderStop.slide, 27, -90, 360 * CGFloat(min(1, held / SliderStop.holding)), paint.ink, 4) }
    }
}
