import simd
import UIKit

/// The bar is full, but thin. A full bar usually floods the screen: this time, the player does it. It is the closed mouth of
/// a huge sleepy face, which yawns as it is pulled.
///
/// HARDCORE: it only gives on the side it is pulled to, and shrinks back at once: up, then down, or the reverse. These are
/// two jaws, which close again.
final class OverflowingBar: Level {
    /// How much of the screen it covers, from 0 to 1, and how swollen it is by the last touch.
    private var open = 0.0, swollen = 0.0
    /// In the HARDCORE mode, how far each side reaches, from 0 to 1: above, then below; which one is pulled, how long a side
    /// takes to shrink back, and how far it must still be.
    private var sides = [0.0, 0.0], pulled: Int?
    private static let shrinks = 2.6, left = 0.15
    override var fuse: Double { 20 }
    override var edges: UIRectEdge { .all }
    private var from: (point: CGPoint, open: Double)?, isStuck = false
    private var face: Picture!, mouth: Picture!
    /// What is left of the look of its eye and of the burst of its bubble, and when the next one may come.
    private var peek: CGFloat = 0, burst: CGFloat = 0, bubbleAt = 0.0
    /// How far it is open, above and below.
    private var up: CGFloat { CGFloat(isHard ? sides[0] : open) }
    private var low: CGFloat { CGFloat(isHard ? sides[1] : open) }

    override func build() {
        bar.set(100, animated: false)
        let all = CGRect(x: whole.minX - W / 2, y: whole.minY - barY, width: whole.width, height: whole.height)
        face = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { [unowned self] in
            let wide = max(self.up, self.low)
            Crayon(on: $0, time: CGFloat(self.time)).sleepyFace(self.W / 2, -self.barY, self.H - self.barY, self.up, self.low, self.peek, ((wide - 0.1) * 2.5).clamped(0, 1))
        }
        mouth = Picture(self, all) { [unowned self] in self.paintMouth(Crayon(on: $0, time: CGFloat(self.time))) }
        mouth.layer.zPosition = 5
        bar.layer.zPosition = 4
        tick(0)
    }

    override func touched(_ p: CGPoint) {
        swollen = 1
        peek = 1
        if time > bubbleAt { Sounds.shared.play(.click) }
        pop()
    }

    private func pop() {
        if time > bubbleAt { burst = 1 }
        bubbleAt = time + 3
    }

    private func paintMouth(_ crayon: Crayon) {
        let top = bar.frame.minY - barY, end = bar.frame.maxY - barY, half = bar.frame.width / 2
        crayon.lips(half, top, end, isHard)
        crayon.mouth(half, top, end, isHard)
        // It grows with the mouth, as it breathes
        if burst > 0 || time > bubbleAt { crayon.snoreBubble(32, -33, CGFloat(max(0, sin(time * 2.2))), burst) }
    }

    override func down(_ p: CGPoint) {
        isStuck = false
        if abs(p.y - bar.frame.midY) < bar.bounds.height / 2 + 50 { from = (p, open) }
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        let x = p.x - from.point.x, y = p.y - from.point.y
        // Its length is right already: pushed or pulled that way, it does not give
        if !isStuck && abs(x) > 60 && abs(y) < 24 { isStuck = true; shake() }
        // Won once the finger is 48 from the edge it goes to
        let end = y > 0 ? whole.maxY - 48 : whole.minY + 48, room = max(40, abs(end - from.point.y))
        open = (from.open + Double(abs(y) / room) * (1 - from.open)).clamped(0, 1)
        swollen = 1
        if isHard { pullSide(y > 0 ? 1 : 0, Double(abs(y) / room)); return }
        lay()
        if open >= 1 { filled = 100 }
    }

    override func up(_ p: CGPoint) {
        guard from != nil else { return }
        from = nil
        pulled = nil
        if open > 0.72 && !isHard { filled = 100 }
    }

    /// One side reaches its edge, and lets go of the finger; with the other one still far enough, it overflows.
    private func pullSide(_ side: Int, _ share: Double) {
        open = 0
        pulled = side
        sides[side] = max(sides[side], min(1, share))
        lay()
        guard share >= 1 else { return }
        from = nil
        pulled = nil
        tap(.medium)
        if sides[1 - side] > OverflowingBar.left { filled = 100 }
    }

    override func tick(_ dt: Double) {
        for side in 0...1 where isHard && side != pulled { sides[side] = max(0, sides[side] - dt / OverflowingBar.shrinks) }
        if from == nil {
            open *= exp(-dt * 1.6)
            if open < 0.004 { open = 0 }
            swollen *= exp(-dt * 0.9)
        }
        peek = max(0, peek - CGFloat(dt) * 0.5)
        burst = max(0, burst - CGFloat(dt) * 3)
        let wide = Float(max(up, low))
        if wide > 0.05 { pop() }
        Sounds.shared.loop(.trombone, share: wide > 0.05 ? min(1, wide * 1.5) : 0, semitones: -12 + 5 * wide)
        lay()
        face.redraw()
        mouth.redraw()
    }

    private func lay() {
        // Out of the canvas too, where the window is larger
        if open > 0 || sides.max()! > 0 { clipsToBounds = false }
        let high = 16 + CGFloat(max(max(0, sin(time * 2.2)) * 14, swollen * 48)), share = CGFloat(open)
        let thin = CGRect(x: barLeft, y: barY - high / 2, width: barWidth, height: high)
        func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * share }
        let left = between(thin.minX, whole.minX), top = between(thin.minY, whole.minY)
        if isHard {
            let up = thin.minY - (thin.minY - whole.minY) * CGFloat(sides[0]), low = thin.maxY + (whole.maxY - thin.maxY) * CGFloat(sides[1])
            bar.frame = CGRect(x: thin.minX, y: up, width: thin.width, height: low - up)
            return
        }
        bar.frame = CGRect(x: left, y: top, width: between(thin.maxX, whole.maxX) - left, height: between(thin.maxY, whole.maxY) - top)
    }
}
