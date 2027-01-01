import UIKit

/// It is always the other queue that moves: push the one that is not yours. Past halfway yours changes queue, as one
/// does, and so does the right button.
final class OtherQueue: Level {
    private var low: Bar!
    private var people: [Shape] = [], share = [20.0, 20.0], isOver = false
    /// Which row is yours: the first, then the other one.
    private var mine = 0, hasChanged = false, keys: [Key] = []
    private var lane: CGFloat { barWidth - 122 }
    private var rows: [CGFloat] { [barY, below] }

    override func build() {
        bar.sized(lane, 16).at(barLeft + lane / 2, barY)
        low = Bar(Paint(ground: paint.ground, ink: paint.ink, fill: paint.mid, onFill: paint.onFill, track: paint.track, line: paint.line))
        add(low.sized(lane, 16), barLeft + lane / 2, below)
        for index in 0..<2 {
            // Someone waits at the end of each queue
            let one = Shape(fill: index == 0 ? paint.fill : paint.mid), eyes = Shape(fill: paint.onFill)
            one.draw { path in
                path.append(UIBezierPath(roundedRect: CGRect(x: -13, y: -30, width: 26, height: 30), byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: 13, height: 13)))
            }
            eyes.draw { path in for x in [1, 8] as [CGFloat] { path.append(UIBezierPath(ovalIn: CGRect(x: x - 2, y: -21, width: 4, height: 7))) } }
            one.addSubview(eyes)
            people.append(add(one, 0, rows[index] - 10))

            let push = key("+", index == 0 ? "top" : "bottom") { [unowned self] in self.push(index) }
            if index == 1 { push.backgroundColor = paint.mid }
            keys.append(push)
            add(push.sized(92, 64), barLeft + barWidth - 46, rows[index])
        }
        show(animated: false)
    }

    private func push(_ index: Int) {
        guard !isOver else { return }
        let other = 1 - index
        share[other] = min(100, share[other] + 14)
        share[index] = max(8, share[index] - 14)
        show(animated: true)
        guard !isWon else { return }
        people[other].hop(14, 0.3)
        people[index].shakeSideways(4)
        if !hasChanged && share[mine] >= 60 { change() }
        guard share[1 - mine] >= 100 else { return }
        isOver = true
        shake(low)
        after(0.5) { [unowned self] in
            self.share = [20, 20]
            self.show(animated: true)
            self.isOver = false
        }
    }

    /// The one who waits jumps into the other queue, and takes along its colour and how far it had come.
    private func change() {
        hasChanged = true
        isOver = true
        after(0.25) { [unowned self] in
            self.mine = 1 - self.mine
            self.share.swapAt(0, 1)
            self.people.swapAt(0, 1)
            self.tap(.medium)
            (self.bar.center, self.low.center) = (self.low.center, self.bar.center)
            for index in 0..<2 {
                let isMine = index == self.mine
                UIView.animate(withDuration: 0.3) { self.keys[index].backgroundColor = isMine ? self.paint.fill : self.paint.mid }
                self.people[index].hop(isMine ? 44 : 20, 0.4)
            }
            UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseInOut) { for index in 0..<2 { self.people[index].center.y = self.rows[index] - 10 } }
            self.show(animated: true)
        }
        after(0.7) { [unowned self] in self.isOver = false }
    }

    /// Starting again is no step forward.
    override func step(_ degree: Int, _ share: Float) { if !isOver { super.step(degree, share) } }

    private func show(animated: Bool) {
        filled = share[mine]
        low.set(share[1 - mine], animated: animated)
        UIView.animate(withDuration: animated ? 0.18 : 0, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
            for (index, one) in self.people.enumerated() { one.center.x = self.barLeft + self.lane * CGFloat(self.share[index]) / 100 - 13 }
        }
    }
}
