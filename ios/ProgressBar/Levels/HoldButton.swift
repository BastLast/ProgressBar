import UIKit

/// Hold the button down: letting it go empties the bar. It is the one that ran away, found in the snow, and it is cold: a
/// finger that stays on it warms it up, until spring comes.
///
/// HARDCORE: it slides on the ice, and it takes longer. Losing it is a fall.
final class HoldButton: Level {
    private static let place: CGFloat = 108, field: CGFloat = 152
    /// How far it slides, and how far from its middle a finger still has it.
    private static let slide: CGFloat = 150, halfWidth: CGFloat = 62, halfHeight: CGFloat = 58
    override var fuse: Double { 25 }

    private lazy var button = key("+", "key") {}
    private var land: Picture!, snow: Picture!
    private var age: CGFloat = 0, warm: CGFloat = 0
    /// In the HARDCORE mode: where the finger is, for how long, and where the button has slid to.
    private var finger: CGPoint?, held: CGFloat = 0
    private(set) var x: CGFloat = 0
    private var isHeld: Bool { isHard ? finger != nil : button.isHighlighted }

    override func build() {
        let low = H - barY
        land = Picture(self, CGRect(x: -W / 2, y: -24, width: W, height: low + 24), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        snow = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: barY + HoldButton.field), behind: true) { [unowned self] in
            Crayon(on: $0, time: self.age).snowfall(-self.W / 2, self.W / 2, -self.barY, HoldButton.field, self.warm)
        }
        add(button, W / 2, barY + HoldButton.place)
        // The finger is followed by the level: a button forgets one that slides out of it
        button.isUserInteractionEnabled = !isHard
    }

    private func isOn(_ p: CGPoint) -> Bool { abs(p.x - W / 2 - x) < HoldButton.halfWidth && abs(p.y - barY - HoldButton.place) < HoldButton.halfHeight }

    override func down(_ p: CGPoint) { if isHard && isOn(p) { finger = p } }
    override func move(_ p: CGPoint) { if finger != nil { finger = p } }
    override func up(_ p: CGPoint) { if finger != nil { lose() } }

    private func lose() {
        finger = nil
        if !isWon { fall() }
    }

    override func tick(_ dt: Double) {
        if isHard {
            if let finger {
                held += CGFloat(dt)
                // Slowly at first, to one side then the other
                x = HoldButton.slide * sin(held * 0.42) * min(1, held)
                if !isOn(finger) { lose() } else { filled += dt * 14 }
            }
        } else if button.isHighlighted {
            filled += dt * 33
        } else if filled > 0 {
            fail()
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        warm = warm.towards(CGFloat(filled) / 100, filled == 0 ? 5 : 12, dt)
        button.center.x = W / 2 + x + (isHeld || isWon ? 0 : sin(age * 50) * 1.6)
        land.redraw()
        snow.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let reach = barWidth / 2, field = HoldButton.field, place = HoldButton.place, isWarm = isHeld || isWon
        crayon.icicles(reach, warm)
        crayon.fir(-reach + 44, field + 6, 1.1, warm)
        crayon.fir(-reach + 104, field + 10, 0.8, warm)
        crayon.fir(reach - 56, field + 6, 1.2, warm)
        crayon.snowfield(x, -W / 2, W / 2, field, H - barY, warm)
        // The track it leaves on the ice
        if isHard && held > 0 { crayon.line(0, field + 4, x, field + 4, crayon.shade(0.5), 4) }
        crayon.coldOrWarm(x, place, warm, isWarm ? 1 : 0)
        crayon.buddy(x, place, 1, 0, isWarm ? 0 : 0.4 + 0.3 * sin(age * 2), isWarm ? 1 : 0, 0, 0, 0)
    }
}
