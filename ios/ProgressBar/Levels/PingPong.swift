import UIKit

/// Send the ball from one end to the other: right, then left, and so on. The skittles of RollingBall have learnt: they play
/// table tennis on the bar, and the ball bounces on the bat of the one who has it until it is sent back.
///
/// HARDCORE: it does not wait any more: it is sent back as it gets there, a little faster each time. Missed, it is a fall.
final class PingPong: SwipeLevel {
    /// How far under its usual place the bar is, then the floor; and where the bats are.
    private static let table: CGFloat = 62, floor: CGFloat = 166, high: CGFloat = 22
    /// From when to when a ball is sent back in the HARDCORE mode, in parts of its way.
    private static let flight: CGFloat = 0.34, soon: CGFloat = 0.68, late: CGFloat = 1.14
    override var fuse: Double { 30 }

    private var picture: Picture!
    private var onTheLeft = true, age: CGFloat = 0
    /// How far the ball is on its way, from 0 to 1, and a little more when it is late.
    private(set) var way: CGFloat = 1
    private var returns = 0
    /// The swing of each bat, and how long before one can be swung again after too early a one.
    private var swing: [CGFloat] = [0, 0], tired: CGFloat = 0
    /// Seconds the ball has been bouncing on a bat.
    private var held: CGFloat = 0
    private var isRally: Bool { isHard && returns > 0 }
    private var isThere: Bool { !isRally || way >= PingPong.soon }
    /// Where the players stand, clear of a camera in the screen, and the half of the table between them.
    private var end: CGFloat { min(barWidth / 2 + 50, W / 2 - max(37, margin + 26)) }
    private var half: CGFloat { min(barWidth / 2, end - 37) }

    override func build() {
        bar.sized(2 * half, bar.bounds.height).at(W / 2, barY + PingPong.table)
        picture = Picture(self, CGRect(x: -W / 2, y: -60, width: W, height: 236), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
    }

    override func swiped(_ toTheRight: Bool) {
        if isHard && (tired > 0 || toTheRight != onTheLeft || !isThere) { tired = 0.4; return }
        guard toTheRight == onTheLeft else { fail(); return }
        swing[onTheLeft ? 0 : 1] = 1
        onTheLeft.toggle()
        way = 0
        held = 0
        returns += 1
        Sounds.shared.play(.click)
        tap()
        if !(isHard && returns == 1) { filled += hard(17, 13) }
    }

    override func tick(_ dt: Double) {
        if isRally {
            way += CGFloat(dt) / (1.35 - 0.04 * CGFloat(returns))
            if way > PingPong.late { fall() }
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        tired -= dt
        swing = swing.map { max(0, $0 - dt * 5) }
        if !isRally || isWon {
            way = min(1, way + dt / PingPong.flight)
            if way == 1 { held += dt }
        }
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let high = PingPong.high, table = PingPong.table, bat = end - 44
        crayon.tennisTable(half, table, PingPong.floor)
        // It rises and falls on the bat of who has it
        let hop = way >= 1 && !isRally ? abs(sin(held * .pi / 0.5)) * 24 : 0
        let from = onTheLeft ? bat : -bat, ballX = from - 2 * from * way
        for side in [-1, 1] as [CGFloat] {
            let has = (side < 0) == onTheLeft, waits: CGFloat = isRally && has && isThere ? 1 : 0
            crayon.player(side, side * end, PingPong.floor, side * bat, high + 14 + (has ? hop * 0.15 : 0), swing[side < 0 ? 0 : 1], ballX > side * end ? 1 : -1, waits, isWon ? 1 : 0)
        }
        if way < 1 {
            crayon.tennisBall(from, -from, high - 10, table, way)
        } else {
            // Late, it goes by
            crayon.disc(ballX, high - 10 - hop + (way - 1) * 120, 8.5, paint.ink)
        }
    }
}
