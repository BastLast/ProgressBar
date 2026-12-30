import simd
import UIKit

/// The bar is full, but thin. A full bar usually floods the screen: this time, the player does it.
final class OverflowingBar: Level {
    /// How much of the screen it covers, from 0 to 1, and how swollen it is by the last touch.
    private var open = 0.0, swollen = 0.0
    private var from: (point: CGPoint, open: Double)?, isStuck = false

    override func build() {
        bar.set(100, animated: false)
        bar.layer.zPosition = 4
        tick(0)
    }

    override func touched(_ p: CGPoint) { swollen = 1 }

    override func down(_ p: CGPoint) {
        isStuck = false
        if abs(p.y - barY) < bar.bounds.height / 2 + 50 { from = (p, open) }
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
        lay()
        if open >= 1 { filled = 100 }
    }

    override func up(_ p: CGPoint) {
        guard from != nil else { return }
        from = nil
        if open > 0.72 { filled = 100 }
    }

    override func tick(_ dt: Double) {
        if from == nil {
            open *= exp(-dt * 1.6)
            if open < 0.004 { open = 0 }
            swollen *= exp(-dt * 0.9)
        }
        lay()
    }

    private func lay() {
        // Out of the canvas too, where the window is larger
        if open > 0 { clipsToBounds = false }
        let high = 16 + CGFloat(max(max(0, sin(time * 2.2)) * 14, swollen * 48)), share = CGFloat(open)
        let thin = CGRect(x: barLeft, y: barY - high / 2, width: barWidth, height: high)
        func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * share }
        let left = between(thin.minX, whole.minX), top = between(thin.minY, whole.minY)
        bar.frame = CGRect(x: left, y: top, width: between(thin.maxX, whole.maxX) - left, height: between(thin.maxY, whole.maxY) - top)
    }
}
