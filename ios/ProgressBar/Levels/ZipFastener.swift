import UIKit

/// The bar is a zip, to be closed. It bites a thread on the way, twice: pulling harder does nothing, it has to go
/// back a little first, as on a coat.
final class ZipFastener: Level {
    static let threads: [CGFloat] = [0.47, 0.8]
    /// How far to go back for the thread to come out.
    static let back: CGFloat = 0.08
    private static let start: CGFloat = 0.03

    private lazy var zip = Zip(paint, reach: barWidth / 2)
    /// Where the slider is, from 0 on the left to 1.
    private(set) var spot = ZipFastener.start
    /// How many threads are behind, and whether the next one is bitten.
    private var freed = 0
    private(set) var isStuck = false
    /// Where the finger took it.
    private var held: CGFloat?
    private var strain: CGFloat = 0, isHurt = false
    private var last = ZipFastener.start, tooth = 0

    /// Where the slider is on the screen.
    var slider: CGPoint { CGPoint(x: barLeft + spot * barWidth, y: line) }

    /// Lower than usual, for the open zip not to touch the number.
    private var line: CGFloat { barY + 42 }

    override func build() {
        bar.isHidden = true
        bar.center.y = line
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
        if isStuck && goal < ZipFastener.threads[freed] - ZipFastener.back {
            // Far enough: the thread springs out
            isStuck = false
            freed += 1
            zip.sprung = 0
            strain = 0
            isHurt = false
            Sounds.shared.play(.peel)
            tap()
        }
        let limit = freed < ZipFastener.threads.count ? ZipFastener.threads[freed] : 1
        if goal > limit && freed < ZipFastener.threads.count {
            if !isStuck {
                isStuck = true
                Sounds.shared.play(.knock)
                tap(.medium)
            }
            strain = ((goal - limit) / 0.12).clamped(0, 1)
            if strain == 1 && !isHurt {
                isHurt = true
                shake(zip)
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
        if isWon { bar.isHidden = false; zip.isHidden = true }
    }

    override func tick(_ dt: Double) {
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
        // Where the thread is: the one bitten, or the last one that flew off
        zip.thread = isStuck ? ZipFastener.threads[freed] : freed > 0 ? ZipFastener.threads[freed - 1] : nil
        zip.isStuck = isStuck
        zip.setNeedsDisplay()
    }
}
