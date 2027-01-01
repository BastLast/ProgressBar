import UIKit

/// The bar is the zip of a suitcase much too full, to be closed. It bites what hangs out on the way, twice: pulling harder
/// does nothing, it has to go back a little first, as on a coat.
///
/// HARDCORE: twice as many clothes, no forcing at all, and the suitcase opens again as soon as it is let go.
final class ZipFastener: Level {
    /// Where what hangs out is.
    var threads: [CGFloat] { hard([0.47, 0.8], [0.25, 0.45, 0.65, 0.85]) }
    /// How far to go back for the thread to come out.
    static let back: CGFloat = 0.08
    private static let start: CGFloat = 0.03

    private(set) lazy var zip = Zip(paint, reach: barWidth / 2)
    /// Where the slider is, from 0 on the left to 1.
    private(set) var spot = ZipFastener.start
    /// How many threads are behind, and whether the next one is bitten.
    private(set) var freed = 0
    private(set) var isStuck = false
    /// Where the finger took it.
    private var held: CGFloat?
    private(set) var strain: CGFloat = 0
    private var isHurt = false
    private var last = ZipFastener.start, tooth = 0

    private var luggage: Picture!
    override var fuse: Double { 30 }

    /// Where the slider is on the screen.
    var slider: CGPoint { CGPoint(x: barLeft + spot * barWidth, y: line) }

    /// Lower than usual, for the open zip not to touch the number.
    var line: CGFloat { barY + 42 }

    override func build() {
        bar.isHidden = true
        bar.center.y = line
        luggage = Picture(self, CGRect(x: -barWidth / 2 - 24, y: -60, width: barWidth + 48, height: 268)) { [unowned self] on in on.at(0, 42) { self.luggage(on) } }
        add(zip, W / 2, line)
        zip.named("zip")
        lay()
    }

    /// The zip has a noise of its own.
    override func step(_ degree: Int, _ share: Float) {}

    override func down(_ p: CGPoint) {
        let far = p.x - slider.x
        held = abs(far) < 48 && p.y > line - 48 && p.y < line + 106 ? far : nil
    }

    override func up(_ p: CGPoint) {
        held = nil
        strain = 0
        isHurt = false
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        let goal = (p.x - held - barLeft) / barWidth
        if isStuck && goal < threads[freed] - ZipFastener.back {
            // Far enough: the thread springs out
            isStuck = false
            freed += 1
            zip.sprung = 0
            strain = 0
            isHurt = false
            Sounds.shared.play(.peel)
            tap()
        }
        let limit = freed < threads.count ? threads[freed] : 1
        if goal > limit && freed < threads.count {
            if !isStuck {
                isStuck = true
                Sounds.shared.play(.knock)
                tap(.medium)
            }
            strain = ((goal - limit) / hard(0.12, 0.06)).clamped(0, 1)
            if strain == 1 && !isHurt {
                isHurt = true
                shake(zip)
                fall()
            }
        } else {
            strain = 0
            if goal < limit - 0.02 { isHurt = false }
        }
        spot = goal.clamped(ZipFastener.start, limit)
        let teeth = Int(spot * barWidth / Zip.tooth)
        if teeth / 3 != tooth / 3 { Sounds.shared.play(.click) }
        tooth = teeth
        filled = spot > 0.985 ? 100 : Double(spot) * 100
        if isWon { bar.isHidden = false; zip.isHidden = true; luggage.redraw() }
    }

    override func tick(_ dt: Double) {
        // Pushed back by all there is inside
        if isHard && held == nil { spot = max(freed == 0 ? ZipFastener.start : min(spot, threads[freed - 1] - ZipFastener.back), spot - 0.12 * CGFloat(dt)) }
        let speed = (spot - last) / CGFloat(max(dt, 0.001))
        last = spot
        zip.lean += ((speed * 1.05).clamped(-0.9, 0.9) - strain * 0.42 - zip.lean) * CGFloat(min(1, dt * 10))
        zip.sprung += CGFloat(dt)
        lay()
    }

    private func lay() {
        zip.time = CGFloat(time)
        zip.place = spot
        zip.strain = strain
        zip.setNeedsDisplay()
        luggage.redraw()
    }
}
