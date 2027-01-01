import UIKit

/// Catch the button, which runs away at each press while the bar leaks: it has legs, jumps from ledge to ledge, and sweats
/// more and more.
///
/// HARDCORE: it is smaller, and does not wait to be touched any more. It looks where it goes first.
final class RunawayButton: Level {
    /// In parts of half of the bar, and how high: none is under the number, nor over another.
    private static let ledges: [(x: CGFloat, y: CGFloat)] = [(-1, 122), (-0.5, 174), (0, 126), (0.5, 176), (1, 120)]
    private static let escape: CGFloat = 0.18, jump: CGFloat = 26
    /// How long it stays in the HARDCORE mode, and how long before it leaves it looks away.
    private static let stays: CGFloat = 0.95, looks: CGFloat = 0.35
    override var fuse: Double { 25 }

    private lazy var button = key("+", "key") { [unowned self] in self.press() }
    private var picture: Picture!
    private var age: CGFloat = 0
    /// The ledge it is on, the one before, the one it will go to, and how far on its way it is.
    private var ledge = 2, origin = 2, goal = 0, way: CGFloat = 1
    /// Seconds it has been there, and since it landed.
    private var stayed: CGFloat = 0, landed: CGFloat = 0, run: CGFloat = 0
    private lazy var size: CGFloat = hard(1, 0.8)
    private lazy var leak = hard(6.7, 9.0)

    override func build() {
        picture = Picture(self, CGRect(x: -barWidth / 2 - 40, y: -10, width: barWidth + 80, height: 210), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        add(button.sized(104 * size, 64 * size), W / 2, below)
        place()
    }

    private func x(_ one: Int) -> CGFloat { RunawayButton.ledges[one].x * (barWidth / 2 - 54) }
    private func y(_ one: Int) -> CGFloat { RunawayButton.ledges[one].y - 49 * size }

    private var at: CGPoint {
        let eased = way * way * (3 - 2 * way)
        return CGPoint(x: x(origin) + (x(ledge) - x(origin)) * eased, y: y(origin) + (y(ledge) - y(origin)) * eased - RunawayButton.jump * sin(way * .pi))
    }

    private func place() { button.center = CGPoint(x: W / 2 + at.x, y: barY + at.y) }

    private func press() {
        filled += hard(12, 11)
        if !isWon { escape() }
    }

    private func escape() {
        origin = ledge
        ledge = goal
        goal = (ledge + .random(in: 1..<RunawayButton.ledges.count)) % RunawayButton.ledges.count
        way = 0
        stayed = 0
    }

    override func tick(_ dt: Double) {
        filled -= dt * leak
        if isHard && stayed > RunawayButton.stays { escape() }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        way = min(1, way + dt / RunawayButton.escape)
        landed = way < 1 ? 0 : landed + dt
        stayed += dt
        run = way < 1 || isWon ? 0 : run + dt * 16
        place()
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let isOff = isHard && stayed > RunawayButton.stays - RunawayButton.looks && !isWon
        for (one, place) in RunawayButton.ledges.enumerated() {
            crayon.ledge(x(one), place.y, 62, one == ledge && landed > 0 ? 1 - min(0.25, landed) * 4 : 0, isOff && one == goal ? 1 : 0)
        }
        if origin != ledge { crayon.dust(x(origin), RunawayButton.ledges[origin].y, stayed) }
        // It looks at the finger that comes, or where it is about to go
        let far: CGFloat = way < 1 ? x(ledge) - x(origin) : isOff ? x(goal) - x(ledge) : 0
        crayon.buddy(at.x, at.y, size, (far / 90).clamped(-1, 1), far == 0 ? 0.5 : -0.2, isWon ? 1 : 0, isWon ? 0 : run, way < 1 ? 1 : 0, CGFloat(filled) / 100)
    }
}
