import UIKit

/// The bar is not small, it is far away, and it will not come: it gives a little and springs back. The player goes to
/// it, by pulling the road towards oneself, stroke after stroke, until the bar is as wide as the dashes.
///
/// HARDCORE: hedgehogs cross. One waits at the side first; as long as it is on the road, whoever goes on is a danger, and
/// that is a fall. And the road rolls back sooner.
final class FarAwayBar: Level {
    /// How far the bar is at first, the unit being the distance from the eye to the dashed outline: what lies twice as
    /// far is seen twice as small.
    private static let far: CGFloat = 18
    /// Above this size, the road stays under the finger.
    private static let steady: CGFloat = 0.35
    private static let fastest: CGFloat = 4
    private static let sight: CGFloat = 26, trees = 38

    private let far = UIView(), grip = Grip(), slot = Shape()
    private(set) lazy var hedgehog: Hedgehog? = isHard ? Hedgehog(paint) : nil
    private lazy var waits: CGFloat = hard(5, 1.5)
    override var fuse: Double { 45 }
    private lazy var marks = Shape(fill: paint.mid)
    private lazy var woods = Shape(fill: paint.mid)
    /// How far the player went along the road, and how fast.
    private var way: CGFloat = 0, speed: CGFloat = 0, last: CGFloat = 0
    /// Where the finger last was on the road, and for how long it left it alone.
    private var held: CGFloat?, alone: CGFloat = 0
    /// Where the finger took the bar, and how much the bar gives.
    private var taken = CGPoint.zero, pull = CGPoint.zero
    private var isHere = false
    private var horizon: CGFloat { (H * 0.325).rounded() }
    private var near: CGFloat { H - 50 }
    private var half: CGFloat { barWidth / 2 + 16 }
    /// The size of what is cut by the bottom of the screen.
    private var nearest: CGFloat { (H - horizon) / (near - horizon) }
    /// The size of the bar, 1 being its real one.
    private var size: CGFloat { 1 / (FarAwayBar.far - way) }
    override var overflow: CGRect { far.frame }

    /// Where is what lies on the ground, by its size and how far aside it is.
    private func spot(_ size: CGFloat, _ side: CGFloat) -> CGPoint { CGPoint(x: W / 2 + side * size, y: horizon + (near - horizon) * size) }

    override func build() {
        bar.isHidden = true
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        let road = Shape(fill: paint.track), sky = Shape(stroke: paint.mid, width: 3)
        road.draw { path in
            path.move(to: CGPoint(x: self.W / 2 - 4, y: self.horizon))
            path.addLine(to: CGPoint(x: self.W / 2 + 4, y: self.horizon))
            path.addLine(to: self.spot(1.5, self.half))
            path.addLine(to: self.spot(1.5, -self.half))
            path.close()
        }
        sky.draw { path in
            path.move(to: CGPoint(x: -10, y: self.horizon))
            path.addLine(to: CGPoint(x: self.W + 10, y: self.horizon))
        }
        for part in [road, marks, sky, woods] { add(part, 0, 0) }
        slot.shape.fillColor = nil
        slot.shape.strokeColor = paint.ink.cgColor
        slot.shape.lineWidth = 3
        slot.shape.lineDashPattern = [5, 9]
        slot.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -self.barWidth / 2, y: -13.5, width: self.barWidth, height: 27), cornerRadius: 13.5)) }
        add(slot, W / 2, near)
        far.backgroundColor = paint.fill
        far.isUserInteractionEnabled = false
        // A thin blank all around, against the marks of the road
        far.layer.borderColor = paint.track.cgColor
        addSubview(far)
        if let hedgehog { addSubview(hedgehog) }
        grip.named("far")
        grip.isAccessibilityElement = true
        lay()
        addSubview(grip)
        grip.onStart = { [unowned self] in self.taken = $0 }
        grip.onMove = { [unowned self] _, finger in self.pull = CGPoint(x: self.give(finger.x - self.taken.x), y: self.give(finger.y - self.taken.y)) }
        grip.onEnd = { [unowned self] _, _, moved in if moved && !self.isHere { self.shake(self.far) } }
    }

    /// However hard it is pulled, the bar only gives so much.
    private func give(_ pulled: CGFloat) -> CGFloat { 16 * (1 - exp(-abs(pulled) / 50)) * (pulled < 0 ? -1 : 1) }

    /// How far is the road under the finger, for it to stay there while it is pulled. By the horizon, where a hair is a
    /// mile, it does not follow as fast.
    private func distance(_ finger: CGFloat) -> CGFloat {
        let size = (finger - horizon) / (near - horizon), steady = FarAwayBar.steady
        return size > steady ? 1 / size : (2 - size / steady) / steady
    }

    override func down(_ p: CGPoint) { if p.y > horizon { held = p.y } }

    override func move(_ p: CGPoint) {
        guard let from = held, !isHere else { return }
        way = (way + distance(from) - distance(p.y)).clamped(0, FarAwayBar.far - 1)
        held = p.y
    }

    override func up(_ p: CGPoint) { held = nil }

    override func tick(_ dt: Double) {
        let dt = CGFloat(dt)
        if isHere {
            way += (FarAwayBar.far - 1 - way) * min(1, dt * 18)
        } else if held != nil {
            alone = 0
            speed += (((way - last) / max(dt, 0.001)).clamped(-FarAwayBar.fastest, FarAwayBar.fastest) - speed) * min(1, dt * 18)
        } else {
            // It keeps rolling a little; left alone for long, it slowly rolls back
            alone += dt
            speed += ((alone > waits ? -0.4 : 0) - speed) * min(1, dt * 3.5)
            way = (way + speed * dt).clamped(0, FarAwayBar.far - 1)
        }
        if let hedgehog, !isHere, hedgehog.live(dt, way, left: FarAwayBar.far - 1 - way) { fall(); return }
        last = way
        if !grip.isHeld || isHere {
            pull.x -= pull.x * min(1, dt * 14)
            pull.y -= pull.y * min(1, dt * 14)
        }
        lay()
        filled = min(0.99, Double(way / (FarAwayBar.far - 1))) * 100
        if size > 0.96 && !isHere {
            isHere = true
            tap(.medium)
            after(0.3) { [unowned self] in self.filled = 100 }
        }
    }

    private func lay() {
        let high = 5 + 22 * size, middle = spot(size, 0), wide = max(40, barWidth * size)
        far.layer.borderWidth = 3
        far.sized(wide + 6, high + 6).at(middle.x + pull.x, middle.y + pull.y)
        far.layer.cornerRadius = high / 2 + 3
        grip.sized(wide + 56, 60).at(middle.x, middle.y)
        marks.draw(drawMarks)
        if let hedgehog {
            let size = 1 / max(0.5, hedgehog.away - way), foot = spot(size, hedgehog.across * (half + 26))
            hedgehog.at(foot.x, foot.y).transform = .init(scaleX: size * 1.5, y: size * 1.5)
        }
        woods.draw { path in for tree in 0...FarAwayBar.trees { self.draw(tree, path) } }
    }

    /// Marks as long as one another, that slide by.
    private func drawMarks(_ path: UIBezierPath) {
        var away = 0.3 - way.truncatingRemainder(dividingBy: 1)
        while away < FarAwayBar.sight {
            defer { away += 1 }
            let end = away + 0.4
            guard end > 0, 1 / end < nearest else { continue }
            let close = away > 1 / nearest ? 1 / away : nearest
            path.move(to: spot(1 / end, -8))
            path.addLine(to: spot(1 / end, 8))
            path.addLine(to: spot(close, 8))
            path.addLine(to: spot(close, -8))
            path.close()
        }
    }

    /// Trees on both sides, no two at the same distance.
    private func draw(_ tree: Int, _ path: UIBezierPath) {
        let away = CGFloat(FarAwayBar.trees - tree) * 1.1 + 0.75 - way
        guard away > 0.45, away < FarAwayBar.sight else { return }
        let foot = spot(1 / away, (tree % 2 == 0 ? -1 : 1) * (half + 40 + CGFloat(tree * 37 % 60)))
        let high = CGFloat(66 + tree * 53 % 40) / away, trunk = 9 / away
        path.append(UIBezierPath(rect: CGRect(x: foot.x - trunk / 2, y: foot.y - high, width: trunk, height: high)))
        path.append(UIBezierPath(ovalIn: CGRect(x: foot.x - high * 0.3, y: foot.y - high * 1.5, width: high * 0.6, height: high * 1.05)))
    }
}
