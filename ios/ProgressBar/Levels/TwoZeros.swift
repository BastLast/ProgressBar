import UIKit

/// A sign at night, whose tube is the bar: it shines as much as it says, 1 %. Its two zeros have fallen on the pavement,
/// and only count, and light up, on the right of the 1.
///
/// HARDCORE: the sign goes to and fro on its tube. A zero put back on the left of the 1 is a fall.
final class TwoZeros: Level {
    private struct Zero { let grip: Grip, side: CGFloat; var trembling: CGFloat = 0, lit: CGFloat = 0, turn: CGFloat }

    private static let cell: CGFloat = 58, row: CGFloat = 90
    private var zeros: [Zero] = [], before: [Int] = [], behind: [Int] = []
    private var picture: Picture!
    /// Where the 1 is, the middle of the board, how wide it is, and since when it says a hundred.
    private(set) var one: CGFloat = -28
    private var middle: CGFloat = 0, wide: CGFloat = 180, all: CGFloat = 0, age: CGFloat = 0, moth = CGPoint(x: -60, y: 60)
    override var fuse: Double { 30 }
    private var low: CGFloat { H - barY }

    override func build() {
        let edge = W / 2 + 4, low = low
        let back = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { [unowned self] in Crayon(on: $0, time: self.age).nightWall(edge, low) }
        sendSubviewToBack(back)
        picture = Picture(self, CGRect(x: -W / 2, y: -18, width: W, height: low + 18), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        for (index, side) in ([-1, 1] as [CGFloat]).enumerated() {
            let zero = Grip().sized(92, 104).named("zero\(index)")
            zero.isAccessibilityElement = true
            zero.accessibilityLabel = "0"
            add(zero, home(side).x, home(side).y)
            zeros.append(Zero(grip: zero, side: side, turn: side * 9))
            zero.onStart = { [unowned self] _ in
                guard self.all == 0 else { return }
                self.before.removeAll { $0 == index }
                self.behind.removeAll { $0 == index }
                self.obey()
            }
            zero.onEnd = { [unowned self] centre, _, _ in self.drop(index, centre) }
        }
        obey()
        live(0)
    }

    private func home(_ side: CGFloat) -> CGPoint { CGPoint(x: W / 2 + side * barWidth * 0.38, y: H - 53) }
    /// Where a zero is, from the middle of the bar.
    private func place(_ zero: Zero) -> CGPoint { zero.grip.center - CGPoint(x: W / 2, y: barY) }

    private func drop(_ index: Int, _ centre: CGPoint) {
        let at = centre - CGPoint(x: W / 2, y: barY)
        guard all == 0, abs(at.y - TwoZeros.row) < 70, abs(at.x - one) < 205 else { return }
        if at.x < one {
            before.insert(index, at: before.filter { place(zeros[$0]).x < at.x }.count)
            zeros[index].trembling = 1
            if isHard { fall() } else { shake(zeros[index].grip) }
        } else {
            behind.insert(index, at: behind.filter { place(zeros[$0]).x < at.x }.count)
            tap()
        }
        obey()
    }

    /// All of it lights up first, when it is a hundred.
    private func obey() { if behind.count < 2 { filled = behind.isEmpty ? 1 : 10 } else { all = 0.01 } }

    override func tick(_ dt: Double) {
        live(CGFloat(dt))
        if all > 0.25 { filled = 100 }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        if all > 0 { all += dt }
        // It starts on the right, and takes its time
        middle = isHard ? 190 * cos(age * 2 * .pi / 7.5) : 0
        let cells = CGFloat(2 + before.count + behind.count), cell = TwoZeros.cell, left = -(cells - 1) * cell / 2
        wide = wide.towards(cells * cell + 64, 12, dt)
        let first = left + CGFloat(before.count) * cell
        one = isHard ? middle + first : one.towards(first, 14, dt)
        for index in zeros.indices {
            let zero = zeros[index], isHeld = zero.grip.isHeld && all == 0
            var spot: CGFloat?
            if let rank = before.firstIndex(of: index) { spot = left + CGFloat(rank) * cell } else if let rank = behind.firstIndex(of: index) { spot = first + CGFloat(rank + 1) * cell }
            zeros[index].trembling = max(0, zero.trembling - dt * 1.4)
            // On the wrong side the current hardly gets through, and not for long
            zeros[index].lit = zero.lit.towards(behind.contains(index) ? 1 : zero.trembling > 0.6 ? 0.5 : 0, 7, dt)
            zeros[index].turn = zero.turn.towards(spot == nil && !isHeld ? zero.side * (9 + 3 * sin(age * 1.6 + zero.side)) : 0, 9, dt)
            guard !isHeld else { continue }
            let to = spot.map { CGPoint(x: W / 2 + middle + $0, y: barY + TwoZeros.row) } ?? home(zero.side), at = zero.grip.center, speed: CGFloat = spot == nil ? 9 : 16
            zero.grip.center = CGPoint(x: at.x.towards(to.x, speed, dt), y: at.y.towards(to.y, speed, dt))
        }
        // From one light to the other
        let light = zeros.last { $0.lit > 0.3 }.map { place($0).x } ?? one
        moth.x = moth.x.towards(light + 54 * sin(age * 1.9) + 9 * sin(age * 7), 3, dt)
        moth.y = moth.y.towards(TwoZeros.row - 62 + 16 * sin(age * 3.8), 3, dt)
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let row = TwoZeros.row
        crayon.signBoard(barWidth / 2, middle, wide, all > 0 ? crayon.flickering(min(1, all * 4)) : CGFloat(filled / 100), isHard)
        crayon.neon("1", one, row, 1, paint.ink)
        crayon.neon("%", middle + CGFloat(1 + before.count + behind.count) * TwoZeros.cell / 2 + 8, row, 0.55, paint.ink)
        for (index, zero) in zeros.enumerated() {
            let at = place(zero)
            if !before.contains(index) && !behind.contains(index) { crayon.looseCable(at.x, at.y, low, -zero.side) }
            crayon.at(at.x + sin(zero.trembling * 8 * .pi) * zero.trembling * 8, at.y, turn: zero.turn) { crayon.neon("0", 0, 0, crayon.flickering(zero.lit), paint.fill) }
            if zero.trembling > 0 { crayon.fizz(at.x, at.y, zero.trembling) }
        }
        crayon.moth(moth.x, moth.y, 24 * sin(age * 1.9 + 1.2))
    }
}
