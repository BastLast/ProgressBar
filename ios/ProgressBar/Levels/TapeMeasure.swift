import UIKit

/// The bar is the tape of a tape measure, which winds itself back: push the brake, then pull it to the mark. See
/// `TapeSnake` for what is measured.
///
/// In the hard version there are three lengths to read, one after the other, and a tape that winds back is a fall.
final class TapeMeasure: Level {
    private lazy var snake = TapeSnake(self)
    private let grip = Grip()
    private var out: CGFloat = 0, isLocked = false, isDone = false, pulled: CGFloat = 0
    private var start: CGFloat { barLeft + 100 }
    private(set) lazy var most = barWidth - 100
    /// Where the tape has to stop, as parts of the whole; the last one alone in the game itself.
    private(set) lazy var marks: [CGFloat] = hard([1], [.random(in: 0.26...0.42), .random(in: 0.56...0.74), 1])
    override var fuse: Double { 30 }
    override var overflow: CGRect { CGRect(x: start - 6, y: barY - 15, width: barWidth - 100, height: 30) }

    override func build() {
        bar.isHidden = true
        if isHard { snake.marks = marks }
        snake.step(0)
        let zone = Key("", paint).named("brake")
        zone.backgroundColor = .clear
        zone.accessibilityLabel = "+"
        zone.sized(96, 74)
        zone.onPress = { [unowned self] in self.pushBrake() }
        add(zone, barLeft + 51, barY - 83)
        grip.sized(90, 90).named("hook")
        grip.onStart = { [unowned self] _ in self.pulled = self.out }
        grip.onMove = { [unowned self] centre, _ in
            guard !self.isDone else { return }
            self.out = (centre.x - self.start).clamped(0, self.most)
            self.pulled = max(self.pulled, self.out)
        }
        grip.onEnd = { [unowned self] _, _, _ in self.settle() }
        add(grip, start, barY + 5)
    }

    private func pushBrake() {
        guard !isDone, !isEnded else { return }
        isLocked.toggle()
        tap()
        Sounds.shared.play(.click)
        if !isLocked { pulled = out }
        settle()
    }

    /// Let go on the mark that is asked for, the brake on: it is read, and the next one is lit.
    private func settle() {
        guard isLocked, !isDone, snake.stopped < marks.count, abs(out - marks[snake.stopped] * most) < 16 else { return }
        out = marks[snake.stopped] * most
        snake.stopped += 1
        Sounds.shared.play(.click)
        guard snake.stopped == marks.count else {
            filled = Double(snake.stopped * 100 / marks.count)
            return
        }
        isDone = true
        snake.isDone = true
        after(0.35) { [unowned self] in self.filled = 100 }
    }

    /// A finger on the box itself: what gives way on it is above.
    override func down(_ p: CGPoint) {
        if p.distance(to: CGPoint(x: barLeft + 51, y: barY - 11)) < 70 && out == 0 { snake.slap(0.3) }
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { snake.step(dt) } }

    override func tick(_ dt: Double) {
        if !isDone && !grip.isHeld && !isLocked && out > 0 {
            if isHard && pulled > most * 0.06 { fall() }
            out = max(0, out - CGFloat(dt) * 1500)
            if out == 0 {
                // It snaps back into its box
                Sounds.shared.play(.click)
                snake.slap(max(0.2, min(1, pulled / most)))
                if pulled > 60 { shake() }
                pulled = 0
            }
        }
        snake.out = out / most
        snake.pushed = snake.pushed.towards(isLocked ? 1 : 0, 22, dt)
        snake.step(dt)
        if !grip.isHeld { grip.center.x = start + out }
    }
}
