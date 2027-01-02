import UIKit

/// The bar is not too empty, it is too long: slice off what is empty. See `CrabCut`. In the hard version there is only
/// one cut, as near again, and what fills the bar comes and goes.
final class SliceBar: Level {
    private lazy var crab = CrabCut(self)
    private static let filled: CGFloat = 0.61
    /// Where the bar ends, and where it is growing back to, as parts of its first length.
    private var end: CGFloat = 1, longest: CGFloat = 1
    private var from: CGPoint?
    private var rest = 0.0, clock = 0.0, cuts = 0, isSolved = false
    override var fuse: Double { 15 }
    override var overflow: CGRect { CGRect(x: barLeft, y: barY - 17, width: barWidth, height: 34) }

    /// What fills the bar pushes against the void in jolts; in the hard version it goes and comes back.
    var content: CGFloat {
        min(end, SliceBar.filled + (isHard ? 0.09 * CGFloat(1 + cos(clock * 1.7)) / 2 : CGFloat(max(0, sin(clock * 4))) * 0.012))
    }

    override func build() {
        bar.isHidden = true
        crab.full = content
        crab.step(0)
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { crab.step(dt) } }

    override func tick(_ dt: Double) {
        clock += isSolved ? 0 : dt
        rest -= dt
        if isSolved && rest < 0 {
            // Once what was cut off is out of the way, it takes the longest place
            end += CGFloat(dt) * 2
        } else if !isSolved && end < longest && rest < 0 {
            end = min(longest, end + CGFloat(dt))
        }
        crab.end = min(1, end)
        crab.full = isSolved ? crab.end : content
        crab.isDone = isSolved
        crab.step(dt)
        if isSolved && end >= 1 { filled = 100 }
    }

    override func down(_ p: CGPoint) { from = p }

    override func move(_ p: CGPoint) {
        guard isReady, let a = from, min(a.y, p.y) < barY - 17, max(a.y, p.y) > barY + 17 else { return }
        from = nil
        cut(a.x + (p.x - a.x) * (barY - a.y) / (p.y - a.y))
    }

    /// A stroke that began or ended in the bar cuts it all the same, and so does a mere touch, for who does not slice well.
    override func up(_ p: CGPoint) {
        defer { from = nil }
        guard let a = from else { return }
        if abs(p.y - a.y) > 20, min(a.y, p.y) < barY + 17, max(a.y, p.y) > barY - 17 {
            cut(a.x + (p.x - a.x) * ((barY - a.y) / (p.y - a.y)).clamped(0, 1))
        } else if abs(p.y - barY) < 30, p.distance(to: a) < 24 {
            cut(p.x)
        }
    }

    /// Not while it grows back.
    private var isReady: Bool { !isSolved && end >= longest }

    private func cut(_ x: CGFloat) {
        let place = (x - barLeft) / barWidth, full = content
        guard isReady, place > 0.03, place < end - 0.01 else { return }
        cuts += 1
        Sounds.shared.play(.slice)
        tap(.medium)
        guard place >= full - 0.03 else {
            // What is cut off the full part falls with the rest, then grows again
            if isHard { fall(); return }
            crab.drop(place, end, false)
            crab.drop(place, full, true)
            end = place
            rest = 0.6
            shake()
            return
        }
        crab.drop(place, end, false)
        end = place
        longest = place
        isSolved = place - full < hard(0.06, 0.05)
        rest = 0.25
        if isHard && !isSolved { fall(); return }
        if isSolved && cuts == 1 { earn(.steadyHand) }
    }
}
