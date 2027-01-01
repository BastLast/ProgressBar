import UIKit

/// What only the HARDCORE version of `Seesaw` has: a bar full to the brim, which runs over unless it is level in time.
final class Brim {
    /// How far from level, in degrees, and for how long.
    private static let level = 1.6, steadyFor = 1.0, spiltFor = 2.0

    private let scene: Scenery, paint: Paint
    private var drops: [UIView] = [], puddle = UIView()
    private(set) var isFull = false
    /// Seconds it has run over, and been level.
    private(set) var spilt = 0.0
    private var levelFor = 0.0, angle = 0.0, life = 0.0
    /// It went back by the other end.
    private(set) var isLost = false
    var isSpilt: Bool { spilt > Brim.spiltFor }
    var isSteady: Bool { levelFor > Brim.steadyFor }

    init(_ level: Level, pivot: CGFloat) {
        paint = level.paint
        scene = Scenery(level, over: true)
        scene.center.y = pivot
    }

    func build() {
        puddle = scene.oval(-1, -5, 1, 5, paint.fill)
        drops = (0..<12).map { _ in scene.disc(0, 0, 5, paint.fill) }
        show(0)
    }

    func fill() { isFull = true; isLost = false; levelFor = 0 }

    func step(_ dt: Double, _ angle: Double) {
        self.angle = angle
        life += dt
        if abs(angle) < Brim.level { levelFor += dt } else { levelFor = 0 }
        if angle > Brim.level { spilt += dt }
        if angle < -Brim.level * 2 { isFull = false; isLost = true }
    }

    /// Drops from the low end, more and more of them, over the child.
    func show(_ turn: CGFloat) {
        let x = scene.reach * cos(turn), y = scene.reach * sin(turn), grass = Playground.grass
        for (index, drop) in drops.enumerated() {
            let age = CGFloat((life * 1.5 + Double(index) * 0.29).truncatingRemainder(dividingBy: 1))
            drop.isHidden = !isFull || angle <= Brim.level || index >= 3 + Int(spilt * 4)
            drop.center = CGPoint(x: x + 4 + age * 16 + CGFloat(index % 3) * 5, y: y + age * age * (grass - y))
            drop.transform = .init(scaleX: 1 - age * 0.4, y: 1 - age * 0.4)
        }
        // How wet the ground is, before it is too much
        puddle.isHidden = spilt == 0
        puddle.transform = .init(scaleX: max(0.01, CGFloat(spilt) * 30), y: 1)
        puddle.center = CGPoint(x: x + 10, y: grass + 2)
    }
}
