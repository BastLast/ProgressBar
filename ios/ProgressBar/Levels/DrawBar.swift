import UIKit

/// Somebody wiped the bar off the board: only the ink of its two ends is left, and an old felt pen, empty. It drinks at
/// either of them, and only there; but what it drinks never takes it to the other end: it goes pale, squeaks and stops on
/// the way. What is drawn stays, and there is as much ink at the other end: the two halves are to meet.
///
/// The ink is for a length: a doodle goes nowhere. Starting again from an end draws its half again, and a tap on the
/// eraser wipes both.
///
/// HARDCORE: magnets stick out from above and from below, and the stroke must not touch them. It has to wind between
/// them, and close by: who goes too wide runs dry before the halves can meet. See DrawBarHard.
final class DrawBar: Level {
    /// A point of a stroke, and how much ink it took to get there.
    private struct Mark { let x: CGFloat, y: CGFloat, used: CGFloat }

    /// The share of the way that the pen can draw at once: always less than the way, always more than its half.
    private static let ink: CGFloat = 0.6
    /// From where on a stroke goes pale.
    private static let drying: CGFloat = 0.6
    /// The step of the pen, how near the other half it has to come, and how far it goes dry without a squeak.
    private static let stride: CGFloat = 4, meeting: CGFloat = 22, squeak: CGFloat = 110
    private static let wiping = 0.35

    private lazy var stage = Scenery(self)
    private lazy var front = Scenery(self, over: true)
    private lazy var board = Board(stage, paint, end, isBare: isHard)
    private lazy var pen = FeltPen(paint)
    private lazy var magnets: Magnets? = isHard ? Magnets(stage, paint, end) : nil
    override var fuse: Double { 30 }
    private var halves: [[Mark]] = [[], []], strokes: [[Shape]] = [[], []]
    /// How much ink each end shows: it takes some time to gather again.
    private var blots: [CGFloat] = [1, 1]
    /// The half being drawn, and where the finger is as long as it is down.
    private var half: Int?, finger: CGPoint?
    /// What a dry pen leaves, which does not last, and how far it went since it last squeaked.
    private let scratch = Shape()
    private var scratches: [CGPoint] = [], scratched = 0.0, sinceSqueak: CGFloat = 0
    /// Seconds since the eraser was touched, and since the two halves met.
    private var wiped: Double?, joined: Double?
    private var end: CGFloat { barWidth / 2 - 8 }
    private var length: CGFloat { DrawBar.ink * 2 * end }

    override func build() {
        bar.isHidden = true
        _ = board
        for side in 0...1 { strokes[side] = (0..<9).map { _ in stroke(16) } }
        _ = magnets
        scratch.shape.fillColor = nil
        scratch.shape.strokeColor = stage.shade(0.3).cgColor
        scratch.shape.lineWidth = 3
        stage.addSubview(scratch)
        // Before all the rest, the number too
        front.addSubview(pen)
        pen.end = end
        lay(0)
    }

    private func stroke(_ width: CGFloat) -> Shape {
        let shape = Shape(stroke: paint.fill, width: width)
        shape.shape.fillColor = nil
        stage.addSubview(shape)
        return shape
    }

    // MARK: The finger

    override func down(_ p: CGPoint) {
        guard joined == nil else { return }
        let p = stage.toStage(p)
        if p.y > Board.tray - 50 && abs(p.x - Board.eraser) < 46 {
            wiped = 0
            return
        }
        finger = p
        scratches = []
        guard let side = (0...1).first(where: { p.distance(to: CGPoint(x: CGFloat($0 * 2 - 1) * end, y: 0)) < 50 }) else {
            sinceSqueak = DrawBar.squeak
            return
        }
        half = side
        halves[side] = [Mark(x: CGFloat(side * 2 - 1) * end, y: 0, used: 0)]
        blots[side] = 0.25
        pen.ink = 1
        tap()
        count()
        trace(side)
    }

    override func move(_ p: CGPoint) {
        guard joined == nil, finger != nil else { return }
        let p = stage.toStage(p)
        half == nil ? scrape(p) : draw(p)
        finger = p
    }

    override func up(_ p: CGPoint) {
        half = nil
        finger = nil
        pen.ink = 0
    }

    /// Towards the finger, by small steps: the ink may run out between two of its places, or the halves meet.
    private func draw(_ p: CGPoint) {
        guard let side = half else { return }
        while let last = halves[side].last {
            let far = hypot(p.x - last.x, p.y - last.y)
            if far < DrawBar.stride { break }
            let mark = Mark(x: last.x + (p.x - last.x) / far * DrawBar.stride, y: last.y + (p.y - last.y) / far * DrawBar.stride, used: last.used + DrawBar.stride)
            halves[side].append(mark)
            pen.ink = 1 - mark.used / length
            if magnets?.stops(mark.x, mark.y) == true {
                half = nil
                fall()
                break
            }
            if halves[1 - side].count > 1 && halves[1 - side].contains(where: { hypot($0.x - mark.x, $0.y - mark.y) < DrawBar.meeting }) {
                half = nil
                joined = 0
                pen.isGlad = true
                tap(.medium)
                break
            }
            if pen.ink <= 0 {
                half = nil
                sinceSqueak = DrawBar.squeak
                scrape(p)
                break
            }
        }
        count()
        trace(side)
    }

    /// How much of the way is covered, from both ends; the rest is for when they meet.
    private func count() {
        let covered = halves.reduce(0) { sum, half in sum + (half.first.map { first in half.map { abs($0.x - first.x) }.max() ?? 0 } ?? 0) }
        filled = Double(min(0.95, covered / (2 * end))) * 100
    }

    private func scrape(_ p: CGPoint) {
        sinceSqueak += p.distance(to: scratches.last ?? p)
        scratches.append(p)
        scratched = 0
        guard scratches.count > 1 else { return }
        if sinceSqueak > DrawBar.squeak {
            sinceSqueak = 0
            Sounds.shared.play(.peel, share: 0.5, degree: 6)
            pen.squeak()
            tap()
        }
        scratch.draw { $0.chain(self.scratches.map { ($0.x, $0.y) }) }
    }

    // MARK: What is seen

    override func tick(_ dt: Double) {
        for side in 0...1 where half != side { blots[side] = min(1, blots[side] + CGFloat(dt) * 1.2) }
        scratched += dt
        if let wiped {
            self.wiped = wiped + dt < DrawBar.wiping ? wiped + dt : nil
            if self.wiped == nil {
                halves = [[], []]
                count()
            }
            for side in 0...1 { trace(side) }
        }
        if let joined {
            self.joined = joined + dt
            for side in 0...1 { trace(side) }
            if straight == 1 {
                bar.isHidden = false
                filled = 100
            }
        }
        lay(CGFloat(dt))
    }

    /// The pen is still glad while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { lay(CGFloat(dt)) }
    }

    private var straight: CGFloat {
        let way = CGFloat((joined ?? 0) / 0.3).clamped(0, 1)
        return way * way * (3 - 2 * way)
    }

    private func lay(_ dt: CGFloat) {
        for side in 0...1 { board.lay(blot: side, full: blots[side], wet: 1 - straight, CGFloat(time)) }
        board.wipe(CGFloat((wiped ?? 0) / DrawBar.wiping))
        scratch.alpha = CGFloat(1 - scratched / 0.7).clamped(0, 1)
        pen.live(dt, finger, half)
    }

    /// Thick and bright, then thinner and paler as the pen runs dry; straight and whole once it is the bar.
    private func trace(_ side: Int) {
        let marks = halves[side], left = 1 - CGFloat((wiped ?? 0) / DrawBar.wiping), straight = self.straight, parts = strokes[side], pale = parts.count - 1
        guard marks.count > 1 else { parts.forEach { $0.shape.path = nil }; return }
        func place(_ mark: Mark) -> (CGFloat, CGFloat) { (mark.x + (mark.x.clamped(-end, end) - mark.x) * straight, mark.y * (1 - straight)) }
        for (index, part) in parts.enumerated() {
            part.alpha = left
            // The pale end is the first, so that the rest is over it
            let share = CGFloat(pale - index) / CGFloat(pale), isWhole = index == pale
            let from = isWhole ? 0 : DrawBar.drying + (share - 1 / CGFloat(pale)) * (1 - DrawBar.drying), to = isWhole ? DrawBar.drying : DrawBar.drying + share * (1 - DrawBar.drying)
            let some = marks.filter { $0.used >= from * length - DrawBar.stride && $0.used <= to * length }
            part.draw { path in if some.count > 1 { path.chain(some.map(place)) } }
            let dry = isWhole ? 0 : share * (1 - straight)
            part.shape.lineWidth = 16 * (1 - 0.6 * dry)
            part.shape.strokeColor = paint.fill.over(stage.shade(0.06), 1 - 0.72 * dry).cgColor
        }
    }
}
