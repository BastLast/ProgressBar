import UIKit

/// What only the HARDCORE version of `Seesaw` has: a bar full to the brim, which gives way under the weight unless it is level in time.
final class Brim {
    /// How far from level, in degrees, and for how long.
    private static let level = 1.6, steadyFor = 1.0, spiltFor = 2.0

    private let scene: Scenery, paint: Paint
    private var cracks: [Shape] = [], splinters: [UIView] = []
    private(set) var isFull = false
    /// Seconds it has been cracking, and level.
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
        cracks = (0..<5).map { _ in
            let crack = Shape(stroke: paint.ground, width: 3.5)
            crack.draw { path in
                for (index, place) in [(-3, -12), (4, -5), (-4, 2), (3, 12)].enumerated() {
                    let place = CGPoint(x: place.0, y: place.1)
                    index == 0 ? path.move(to: place) : path.addLine(to: place)
                }
            }
            scene.addSubview(crack)
            return crack
        }
        splinters = (0..<5).map { _ in scene.group() }
        for splinter in splinters { splinter.box(-6, -2, 6, 2, round: 1, paint.ink.over(paint.ground, 0.7)) }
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

    /// It cracks under the weight, from the middle to the low end, and splinters fly up.
    func show(_ turn: CGFloat) {
        let share = CGFloat(spilt / Brim.spiltFor)
        for (index, crack) in cracks.enumerated() {
            crack.isHidden = !isFull || share * CGFloat(cracks.count) <= CGFloat(index)
            let far = scene.reach * (0.3 + 0.15 * CGFloat(index))
            crack.center = CGPoint(x: far * cos(turn), y: far * sin(turn))
            crack.transform = .init(rotationAngle: turn + [0.2, -0.25, 0.1, -0.15, 0.3][index])
        }
        for (index, splinter) in splinters.enumerated() {
            let age = CGFloat((life * 1.7 + Double(index) * 0.37).truncatingRemainder(dividingBy: 1)), far = scene.reach * (0.35 + 0.13 * CGFloat(index))
            splinter.isHidden = !isFull || angle <= Brim.level || share <= 0
            splinter.center = CGPoint(x: far * cos(turn) + (age - 0.3) * 18, y: far * sin(turn) - 12 - 90 * age * (1 - age))
            splinter.transform = .init(rotationAngle: age * 7)
        }
    }
}
