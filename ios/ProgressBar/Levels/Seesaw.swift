import UIKit

/// The bar is the seesaw of a playground. The number is heavy, and it leans on its side: carry it to the other end, where
/// a child has been left up in the air, and the bar flows full.
///
/// HARDCORE: the bar does not stop once it is full, it runs over on the child. The number is to be brought back to the
/// middle in time, and the seesaw kept level. See Brim.
final class Seesaw: Level {
    private let beam = UIView(), fluid = UIView(), weight = Grip()
    private lazy var ground = Playground(self, pivot: pivot)
    private(set) lazy var brim = Brim(self, pivot: pivot)
    private var x: CGFloat = 0, amount = 30.0, wobble = 0.0
    private(set) var angle = -9.0
    /// The child is left alone at its end.
    private var reach: CGFloat { barWidth / 2 - 102 }
    private var pivot: CGFloat { barY + 34 }
    override var overflow: CGRect { CGRect(x: barLeft, y: pivot - 13, width: barWidth, height: 26) }
    override var fuse: Double { 25 }

    override func build() {
        bar.isHidden = true
        number.isHidden = true
        ground.raise()
        let edge = UIView().sized(barWidth + 8, 34)
        edge.backgroundColor = paint.ground
        edge.layer.cornerRadius = 17
        beam.sized(barWidth, 26)
        let trough = UIView().sized(barWidth, 26)
        trough.backgroundColor = paint.track
        trough.layer.cornerRadius = 13
        trough.clipsToBounds = true
        beam.isUserInteractionEnabled = false
        fluid.backgroundColor = paint.fill
        trough.addSubview(fluid)
        for part in [edge, trough] { beam.addSubview(part.at(barWidth / 2, 13)) }
        // What one holds on to
        for side in [-1, 1] as [CGFloat] {
            let bar = beam.group(barWidth / 2 + side * (barWidth / 2 - 52), 0)
            bar.line(0, 0, 0, -24, paint.ground, 13)
            bar.line(0, 0, 0, -24, ground.shade(0.55), 6)
            bar.line(-9, -25, 9, -25, ground.shade(0.55), 7)
        }
        ground.child.center = CGPoint(x: barWidth - 26, y: -36)
        beam.addSubview(ground.child)
        add(beam, W / 2, pivot)
        let hub = Shape(fill: paint.ink, stroke: paint.ground, width: 3)
        hub.draw { $0.disc(0, 0, 7.5) }
        add(hub, W / 2, pivot)
        if isHard { brim.build() }
        weight.sized(130, 90).named("weight")
        let label = Text(String(place), Fonts.heavy(80), paint.ink, kern: -3).fit()
        weight.addSubview(label)
        label.at(65, 45)
        weight.isAccessibilityElement = true
        weight.accessibilityLabel = String(place)
        x = W / 2 - reach
        add(weight, x, pivot - 60)
        weight.onMove = { [unowned self] centre, _ in self.x = centre.x.clamped(self.W / 2 - self.reach, self.W / 2 + self.reach) }
        tick(0)
    }

    override func down(_ p: CGPoint) { if abs(p.y - pivot) < 60 { wobble = 5 } }

    override func tick(_ dt: Double) {
        let far = Double((x - W / 2) / reach), goal = far * 9 * (weight.isHeld ? 0.55 : 1)
        angle += (goal - angle) * min(1, dt * 5)
        wobble *= exp(-dt * 5)
        let turn = CGFloat((angle + sin(time * 17) * wobble) * .pi / 180)
        beam.transform = .init(rotationAngle: turn)
        weight.center = CGPoint(x: x, y: pivot + tan(turn) * (x - W / 2) - 54 - (weight.isHeld ? 10 : 0))
        weight.transform = .init(rotationAngle: turn)
        if isHard && brim.isFull {
            brim.step(dt, angle)
            if brim.isLost { amount = 90 }
        } else {
            // What the bar holds gathers on its low side; only once it flows to the right does it fill
            if angle > 4 { amount += dt * 60 } else { amount += (30 + max(0, 20 - abs(angle) * 6) - amount) * min(1, dt * 3) }
            amount = min(100, amount)
            if isHard && amount >= 100 { brim.fill(); Sounds.shared.play(.drop) }
        }
        let low = CGFloat(angle / 8 + 0.5).clamped(0, 1), long = barWidth * CGFloat(amount) / 100
        fluid.frame = CGRect(x: (barWidth - long) * low, y: 0, width: long, height: 26)
        fluid.layer.cornerRadius = 13
        ground.child.transform = .init(rotationAngle: -turn * 0.6)
        ground.live(dt, height: CGFloat(-angle / 9), isWet: isHard && brim.isFull)
        guard isHard else {
            if amount >= 100 && !weight.isHeld { filled = 100 }
            return
        }
        brim.show(turn)
        filled = brim.isSteady ? 100 : min(99, amount)
        if brim.isSpilt { fall() }
    }
}
