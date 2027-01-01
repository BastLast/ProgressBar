import UIKit

/// The bar jams at 99 %, as all bars do, and only starting it again helps: leave the level, or the game.
///
/// HARDCORE: it jams twice. Back once, it starts again and jams once more.
final class NinetyNine: Level {
    override var whenLeft: WhenLeft { .burns }
    override var fuse: Double { 60 }
    /// How many times it has jammed in the HARDCORE mode, kept from one level to the next one, and forgotten by a fall.
    private static var jams = 0
    private var isAgain = false
    private var hiccup = 0.0
    private var reached = 0.0
    private let wheel = Shape(), trace = Shape()
    private var angle = 0.0
    private lazy var reading = Text("0 %", Fonts.heavy(26), paint.ink)

    override func build() {
        isAgain = hard(progress.isJammed, NinetyNine.jams > 1)
        reached = isAgain ? 99 : isHard && NinetyNine.jams == 1 ? 50 : 0
        filled = reached
        reading.fit(120)
        add(reading.sized(120, 34), W / 2, below - 44).named("reading")
        for (shape, color, end) in [(trace, paint.track, 2.0), (wheel, paint.fill, 0.6)] {
            shape.shape.strokeColor = color.cgColor
            shape.shape.fillColor = nil
            shape.shape.lineWidth = 7
            shape.draw { $0.addArc(withCenter: .zero, radius: 25, startAngle: 0, endAngle: CGFloat(end) * .pi, clockwise: true) }
            add(shape, W / 2, below + 22)
        }
    }

    override func tick(_ dt: Double) {
        hiccup = max(0, hiccup - dt)
        if isAgain && time > 0.7 {
            reached += dt * 1.6
            if reached >= 99.95 {
                if isHard { NinetyNine.jams = 0 } else { progress.isJammed = false }
                reached = 100
            }
        } else if !isAgain && reached < 99 {
            // Fast, then slower and slower, as they all are
            reached = min(99, reached + dt * max(4, (103 - reached) * 1.5))
            if reached == 99 { if isHard { NinetyNine.jams += 1 } else { progress.isJammed = true } }
        }
        angle += dt * (hiccup > 0 ? -2 : 6)
        wheel.transform = .init(rotationAngle: CGFloat(angle))
        filled = hiccup > 0 && reached >= 99 ? 98 : reached
        reading.set("\(Int(filled)) %")
    }

    /// It lives, but it is stuck.
    override func touched(_ p: CGPoint) {
        guard !isAgain, reached >= 99, hiccup == 0 else { return }
        hiccup = 0.5
        wheel.beat(1.3)
        tap()
    }

    /// Only after a real departure: a call or a glance at the notifications does not send it to sleep.
    override func woke(after nap: TimeInterval) {
        guard isHard else { isAgain = isAgain || progress.isJammed; return }
        guard reached >= 99, !isAgain else { return }
        if NinetyNine.jams > 1 { isAgain = true } else { reached = 50 }
    }

    /// After a fall, all is forgotten.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isFallen { NinetyNine.jams = 0 }
    }
}
