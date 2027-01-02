import UIKit

/// The bar is the seesaw of a playground. The number is heavy, and has left a child up in the air: as on any seesaw, the
/// heavier one comes nearer to the middle, until both are level. The level it is, the fuller the bar.
///
/// HARDCORE: the child does not sit still. Level, it moves to another seat, twice, and all is to be done again.
final class Seesaw: Level {
    private let beam = UIView(), fluid = UIView(), weight = Grip()
    private lazy var ground = Playground(self, pivot: pivot)
    /// Where the heavy one balances the child, in parts of its way; how fast it leans from there; and what is level.
    private static let heavier = 0.36, leverage = 16.0, level = 1.2
    private var x: CGFloat = 0, lit: CGFloat = 0, wobble = 0.0
    /// Where the child sits, from the middle to its end, and how long all has been level.
    private(set) var seat = 1.0
    private var seatShown = 1.0, evenFor = 0.0, rounds = 0
    /// Where the number is to stand, for who plays it in the tests.
    var even: CGFloat { W / 2 - CGFloat(Seesaw.heavier * seat) * reach }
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
        let far = Double((x - W / 2) / reach), even = -Seesaw.heavier * seat
        angle += (((far - even) * Seesaw.leverage).clamped(-9, 9) * (weight.isHeld ? 0.8 : 1) - angle) * min(1, dt * 5)
        wobble *= exp(-dt * 5)
        let turn = CGFloat((angle + sin(time * 17) * wobble) * .pi / 180)
        beam.transform = .init(rotationAngle: turn)
        weight.center = CGPoint(x: x, y: pivot + tan(turn) * (x - W / 2) - 54 - (weight.isHeld ? 10 : 0))
        weight.transform = .init(rotationAngle: turn)
        seatShown += (seat - seatShown) * min(1, dt * 4)
        ground.child.center.x = barWidth / 2 + CGFloat(seatShown) * (barWidth / 2 - 26)
        ground.child.transform = .init(rotationAngle: -turn * 0.6)
        let isEven = abs(angle) < Seesaw.level
        ground.live(dt, isGlad: isEven)
        // It spreads from the middle as the seesaw comes level
        let long = barWidth * CGFloat(isEven ? 1 : max(0.04, 1 - abs(angle) / 9))
        lit += (long - lit) * CGFloat(min(1, dt * 9))
        fluid.frame = CGRect(x: (barWidth - lit) / 2, y: 0, width: lit, height: 26)
        fluid.layer.cornerRadius = 13
        evenFor = isEven && !weight.isHeld ? evenFor + dt : 0
        guard evenFor > hard(0.6, 0.9) else {
            filled = max(filled, Double(rounds) * 33)
            return
        }
        rounds += 1
        evenFor = 0
        if rounds == hard(1, 3) { filled = 100; return }
        // Off to another seat
        seat = rounds == 1 ? .random(in: 0.35...0.55) : .random(in: 0.8...1)
        Sounds.shared.play(.knock)
        tap()
    }
}
