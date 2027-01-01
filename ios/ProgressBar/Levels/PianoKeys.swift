import UIKit

/// Seven keys to be lit together, that go out too fast to be tapped: slide over them all. Each lights a candle: see
/// `CandlePiano`.
///
/// In the hard version the finger goes there, back and there again, without leaving the keys.
final class PianoKeys: Level {
    private var glow: Double { hard(0.75, 0.55) }
    private lazy var piano = CandlePiano(self, behind: true)
    private var left = [Double](repeating: 0, count: 7)
    private var finger: CGPoint?
    private var gap: CGFloat { W / 10 }
    private var high: CGFloat { (H - barY) * 0.57 }
    override var fuse: Double { 15 }
    /// In the hard version, how many times they were all lit.
    private var times = 0
    private static let hardTimes = 3

    override func build() {
        piano.pitch = gap
        piano.keyTop = below - barY + 4 - high / 2
        piano.keyLow = piano.keyTop + high
        for index in 0..<7 {
            let note = UIView().sized(gap - 6, high).named("note\(index)")
            note.isUserInteractionEnabled = false
            add(note, W / 2 + CGFloat(index - 3) * gap, below + 4)
        }
        piano.step(0)
    }

    // Several fingers light several keys, but only the first one slides
    override func down(_ p: CGPoint) { finger = p; light(p) }
    override func up(_ p: CGPoint) { finger = nil }

    override func move(_ p: CGPoint) {
        guard let from = finger else { return }
        // A fast finger jumps over keys between two frames
        let steps = max(1, Int(from.distance(to: p) / 20))
        for step in 1...steps {
            let share = CGFloat(step) / CGFloat(steps)
            light(CGPoint(x: from.x + (p.x - from.x) * share, y: from.y + (p.y - from.y) * share))
        }
        finger = p
    }

    private func light(_ p: CGPoint) {
        let index = Int(((p.x - W / 2) / gap + 3.5).rounded(.down))
        guard (0..<7).contains(index), abs(p.y - below - 4) < high / 2 + 12 else { return }
        if left[index] <= 0 { tap() }
        left[index] = glow
    }

    override func tick(_ dt: Double) {
        left = left.map { max(0, $0 - dt) }
        if let finger { light(finger) }
        let lit = left.filter { $0 > 0 }.count
        if isHard { count(lit) } else { filled = Double(lit) / 7 * 100 }
        live(dt)
    }

    /// All blown out at once each time, and back to nothing for who lifts the finger.
    private func count(_ lit: Int) {
        if lit == 7 {
            times += 1
            if times < PianoKeys.hardTimes { left = left.map { _ in 0 } }
        }
        // After the last key was counted: the finger may leave with it
        if finger == nil && times < PianoKeys.hardTimes { times = 0 }
        filled = times == PianoKeys.hardTimes ? 100 : Double(times * 7 + lit % 7) * 100 / Double(7 * PianoKeys.hardTimes)
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { live(dt) } }

    private func live(_ dt: Double) {
        for index in 0..<7 { piano.flames[index] = CGFloat(left[index] / glow) }
        piano.isPlayed = finger != nil
        piano.step(dt)
    }
}
