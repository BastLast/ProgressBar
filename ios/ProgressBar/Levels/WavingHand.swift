import UIKit

/// Pass a hand over the screen, several times. The proximity sensor counts them on an iPhone that has it awake;
/// everywhere else, and on iPads that have none, the hand wipes the screen and is felt by it.
final class WavingHand: Level {
    private var covered = false
    private var from: CGPoint?
    private var last = -1.0

    override func build() {
        idle(add(symbol("hand.raised.fill", 54, paint.fill), W / 2, below)) { .init(translationX: CGFloat(sin($0 * .pi / 1.1)) * 60, y: 0) }
        game.sensors.watchProximity(true)
    }

    override func closed() { super.closed(); game.sensors.watchProximity(false) }

    override func tick(_ dt: Double) {
        let now = game.sensors.isNear
        if now && !covered { pass() }
        covered = now
    }

    private func pass() {
        guard time - last > 0.25 else { return }
        last = time
        filled += 20
        tap()
    }

    override func down(_ p: CGPoint) { from = p }

    override func move(_ p: CGPoint) {
        guard let from, abs(p.x - from.x) > W * 0.3 else { return }
        self.from = nil
        pass()
    }
}
