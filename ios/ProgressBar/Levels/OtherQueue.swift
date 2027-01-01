import UIKit

/// Two queues at the tills of a shop, and it is always the other one that moves: call the next one at the till that is
/// not yours. Past halfway yours changes queue, as one does, and so does the right button.
///
/// HARDCORE: they change their mind three times, each time after having looked at the other queue with envy. If the other
/// one gets there first, it is a fall.
final class OtherQueue: Level {
    /// Where the first belt is, lower than a bar usually is for the heads not to touch the number, and the other one.
    private static let rows: [CGFloat] = [26, 138], apart: CGFloat = 76, ahead = 7
    private var picture: Picture!, keys: [Key] = []
    private var share = [20.0, 20.0], shown: [CGFloat] = [20, 20], pushed: [CGFloat] = [0, 0], isOver = false
    /// Which row is yours: the first, then the other one; and how many times that has changed.
    private(set) var mine = 0
    private var changes = 0
    private var halfways: [Double] { hard([60], [40, 60, 80]) }
    /// How much they want to change, before they do; and how far on their way, from 0 to 1.
    private var itch: CGFloat = 0, change: CGFloat = 1, age: CGFloat = 0
    var isChanging: Bool { itch > 0 || change < 1 || isOver }
    override var fuse: Double { 40 }

    private var left: CGFloat { -barWidth / 2 }
    private var right: CGFloat { barWidth / 2 - 116 }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + OtherQueue.rows[0]
        picture = Picture(self, CGRect(x: left - 14, y: -66, width: right - left + 40, height: 245), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        for index in 0..<2 {
            let push = key("+", index == 0 ? "top" : "bottom") { [unowned self] in self.push(index) }
            keys.append(push)
            add(push.sized(92, 64), barLeft + barWidth - 46, barY + OtherQueue.rows[index])
        }
        paintKeys()
        show()
        live(0)
    }

    private func paintKeys() { for index in 0..<2 { keys[index].backgroundColor = index == mine ? paint.fill : paint.mid } }

    private func push(_ index: Int) {
        guard !isChanging else { return }
        let other = 1 - index
        pushed[index] = 1
        share[other] = min(100, share[other] + 14)
        share[index] = max(8, share[index] - 14)
        show()
        guard !isWon, share[1 - mine] >= 100 else { return }
        isOver = true
        if isHard { fall(); return }
        shake(keys[1 - mine])
        after(0.5) { [unowned self] in
            self.share = [20, 20]
            self.show()
            self.isOver = false
        }
    }

    /// The one who waits jumps into the other queue, and takes along its colour and how far it had come.
    private func changeQueue() {
        changes += 1
        itch = 0
        change = 0
        mine = 1 - mine
        share.swapAt(0, 1)
        tap(.medium)
        UIView.animate(withDuration: 0.3) { self.paintKeys() }
        show()
    }

    /// Starting again is no step forward.
    override func step(_ degree: Int, _ share: Float) { if !isOver { super.step(degree, share) } }

    private func show() { filled = share[mine] }

    override func tick(_ dt: Double) {
        if change == 1, changes < halfways.count, share[mine] >= halfways[changes], !isOver {
            itch += CGFloat(dt) / hard(0.25, 0.5)
            if itch >= 1 { changeQueue() }
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        change = min(1, change + dt / 0.45)
        for index in 0..<2 {
            shown[index] = shown[index].towards(CGFloat(share[index]), 14, dt)
            pushed[index] = max(0, pushed[index] - dt * 6)
        }
        picture.redraw()
    }

    private func place(_ shown: CGFloat) -> CGFloat { left + (right - left) * shown / 100 - 15 }

    private func paint(_ crayon: Crayon) {
        for row in 0..<2 {
            let moving = max(pushed[row], abs(shown[row] - CGFloat(share[row])) / 25)
            crayon.checkout(left, right, OtherQueue.rows[row], shown[row] / 100, row == mine ? paint.fill : crayon.shade(0.5), moving, row)
            // Those before them, who go one after the other
            for one in 0..<OtherQueue.ahead {
                let x = place(shown[row]) + OtherQueue.apart * CGFloat(one + 1), served = ((right - 34 - x) / 24).clamped(0, 1)
                guard served > 0 else { continue }
                crayon.at(x, OtherQueue.rows[row] - 12, wide: served, high: served) {
                    crayon.customer(0, 0, CGFloat((one * (row + 1) + row) % 4), crayon.shade(0.3 + 0.05 * CGFloat((one + row) % 3)), paint.ground, 0.8, 0, 0)
                    crayon.basket(22, 0, crayon.shade(0.5), CGFloat(one + row))
                }
            }
        }
        waiting(crayon, 1 - mine)
        waiting(crayon, mine)
    }

    /// Who waits at the end of a queue, on its way from the other one while they change.
    private func waiting(_ crayon: Crayon, _ row: Int) {
        let isMine = row == mine, other = 1 - row, way = change * change * (3 - 2 * change), rows = OtherQueue.rows
        let x = place(shown[row]), late = abs(CGFloat(share[row]) - shown[row]) / 100
        let jump = change < 1 ? sin(change * .pi) * (isMine ? 40 : 14) : abs(sin(age * 12)) * 5 * min(1, late * 8)
        let y = rows[other] + (rows[row] - rows[other]) * way - 12 - jump, envy = isMine ? min(1, itch * 2) : 0
        let look: CGFloat = envy > 0 ? (rows[other] > rows[row] ? 1 : -1) : 0.6
        crayon.customer(x, y, isMine ? 0 : 1, isMine ? paint.fill : crayon.shade(0.5), isMine ? paint.onFill : paint.ground, look, envy, isMine && isWon ? 1 : 0)
        crayon.basket(x + 24, y, isMine ? paint.fill : crayon.shade(0.5), isMine ? 0 : 1)
        if envy > 0 { crayon.hadEnough(x, y - 54, envy) }
    }
}
