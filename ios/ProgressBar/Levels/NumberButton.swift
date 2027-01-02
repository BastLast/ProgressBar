import UIKit

/// There is no button: the number of the level is the button. It beats now and then to draw the eye.
///
/// HARDCORE: two other numbers stand beside it, and they change places at each press. Another one is a fall.
final class NumberButton: Level {
    private var nextBeat = 2.0
    private var others: [Text] = []
    override var fuse: Double { 20 }

    override func build() {
        guard isHard else { return }
        for _ in 0..<2 {
            let other = Text("", number.font, paint.ink)
            others.append(other)
            add(other, W / 2, number.center.y)
        }
        deal()
    }

    private func deal() {
        let own = Int(number.text ?? "") ?? 5, values = (own - 3...own + 4).filter { $0 != own && $0 > 0 }.shuffled()
        for (index, (one, place)) in zip([number] + others, [-1, 0, 1].shuffled()).enumerated() {
            if index > 0 { one.set(String(values[index - 1])); one.fit() }
            one.center.x = W / 2 + CGFloat(place) * 190
        }
    }

    override func down(_ p: CGPoint) {
        if others.contains(where: { $0.frame.insetBy(dx: -20, dy: -6).contains(p) }) { fall(); return }
        guard number.frame.insetBy(dx: -20, dy: -6).contains(p) else { return }
        filled += 20
        beat()
        if isHard { deal() }
    }

    private func beat() { for one in [number] + others { one.beat() } }

    override func tick(_ dt: Double) {
        if time > nextBeat { nextBeat = time + 3; beat() }
    }
}
