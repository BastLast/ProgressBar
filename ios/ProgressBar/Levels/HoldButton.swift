import UIKit

/// Hold the button down: letting it go empties the bar. It is the nozzle of a petrol pump, in the tank of a pick-up that
/// waits; full, off it goes.
///
/// HARDCORE: its brake is off, and the nozzle goes with it, for longer. Losing it is a fall.
final class HoldButton: Level {
    private static let place: CGFloat = 108, field: CGFloat = 152
    /// How far it slides, and how far from its middle a finger still has it.
    private static let slide: CGFloat = 120, halfWidth: CGFloat = 62, halfHeight: CGFloat = 58
    override var fuse: Double { 25 }

    private lazy var button = key("+", "key") {}
    private var station: Picture!
    private var age: CGFloat = 0, tank: CGFloat = 0
    /// Seconds since the pick-up drove off.
    private var leaving: CGFloat = 0
    /// In the HARDCORE mode: where the finger is, for how long, and where the button has slid to.
    private var finger: CGPoint?, held: CGFloat = 0
    private(set) var x: CGFloat = 0
    private var isHeld: Bool { isHard ? finger != nil : button.isHighlighted }

    override func build() {
        let low = H - barY
        station = Picture(self, CGRect(x: -W / 2, y: 0, width: W, height: low), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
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
                x = HoldButton.slide * sin(held * 0.28) * min(1, held)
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
        if isWon { leaving += dt }
        tank = tank.towards(CGFloat(filled) / 100, filled == 0 ? 5 : 12, dt)
        button.center.x = W / 2 + x
        station.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let reach = barWidth / 2, field = HoldButton.field
        crayon.forecourt(reach, -W / 2, W / 2, field, H - barY)
        crayon.refuel(x, HoldButton.place, reach - 36, tank, isHeld && !isWon ? 1 : 0, 520 * leaving * leaving)
    }
}
