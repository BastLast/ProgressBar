import UIKit

/// The bar is a window box in five pieces, with a flower in each: open, its piece is full. But their roots are linked,
/// and each one touched opens or shuts its neighbours along.
///
/// HARDCORE: seven flowers, never the same way; and each touch takes a drop of water, of which there are few.
final class LinkedPieces: Level {
    /// In the HARDCORE mode: one touch too many can be undone, no more.
    private static let drops = 6
    private lazy var stage = Scenery(self)
    private lazy var bed = Flowerbed(stage, paint, count: on.count)
    private var pieces: [Key] = [], isDone = false
    private(set) lazy var on: [Bool] = isHard ? mixed() : [false, true, true, true, false]
    private var drops = LinkedPieces.drops
    /// The last piece touched, and for how long: its neighbours follow it a little later.
    private var touched: Int?, since = 9.0
    override var fuse: Double { 60 }
    override var overflow: CGRect { CGRect(x: barLeft, y: barY + Flowerbed.top, width: barWidth, height: Flowerbed.low - Flowerbed.top) }

    override func build() {
        bar.isHidden = true
        let gap = barWidth / CGFloat(on.count)
        for index in on.indices {
            // The whole of its column: the flower, its piece of the box and its roots
            let piece = Key("", paint).named("piece\(index)").sized(gap, 224)
            piece.backgroundColor = .clear
            piece.accessibilityLabel = String(index + 1)
            piece.onPress = { [unowned self] in self.press(index) }
            pieces.append(add(piece, barLeft + gap * (CGFloat(index) + 0.5), barY + 96))
            tell(index)
        }
        bed.open = on.map { $0 ? 1 : 0 }
        if isHard { bed.buildCan(LinkedPieces.drops) }
        bed.live(0, 0, touched: nil, since: 9, beating: nil)
        count()
    }

    /// Seven flowers can be opened from anywhere, in one way only: here, in four touches.
    private func mixed() -> [Bool] {
        var all = [Bool](repeating: true, count: 7)
        for piece in all.indices.shuffled().prefix(4) { for near in piece - 1...piece + 1 where all.indices.contains(near) { all[near].toggle() } }
        return all
    }

    private func press(_ index: Int) {
        guard !isDone, drops > 0 else { return }
        for near in index - 1...index + 1 where on.indices.contains(near) { on[near].toggle(); tell(near) }
        touched = index
        since = 0
        if isHard {
            drops -= 1
            bed.show(drops: drops)
        }
        count()
        if drops == 0 && !isDone { after(0.7) { [unowned self] in self.fall() } }
    }

    private func tell(_ index: Int) { pieces[index].accessibilityValue = on[index] ? "100 %" : "0 %" }

    private func count() {
        isDone = on.allSatisfy { $0 }
        if isDone { after(0.5) { [unowned self] in self.filled = 100 } } else { filled = Double(on.filter { $0 }.count) / Double(on.count) * 100 }
    }

    /// The first press of the shortest way to a full bar.
    var wanted: Int? {
        var best: Int?
        for way in 1..<(1 << on.count) {
            var after = on
            for index in on.indices where way >> index & 1 == 1 {
                for near in index - 1...index + 1 where after.indices.contains(near) { after[near].toggle() }
            }
            if after.allSatisfy({ $0 }), way.nonzeroBitCount < (best.map(\.nonzeroBitCount) ?? 99) { best = way }
        }
        return best?.trailingZeroBitCount
    }

    override func tick(_ dt: Double) { lay(dt) }

    /// The bee goes on while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { lay(dt) }
    }

    private func lay(_ dt: Double) {
        since += dt
        for index in on.indices where index == touched || since > 0.09 || abs(index - (touched ?? 99)) > 1 { bed.open[index] = bed.open[index].towards(on[index] ? 1 : 0, 16, CGFloat(dt)) }
        bed.live(CGFloat(dt), CGFloat(time), touched: touched, since: CGFloat(since), beating: rank >= 2 && !isDone ? beating : nil)
    }

    /// The second clue: the flower to touch now beats. Looked for again only once something has changed.
    private var known: (on: [Bool], next: Int?)?
    private var beating: Int? {
        if known?.on != on { known = (on, wanted) }
        return known?.next
    }
}
