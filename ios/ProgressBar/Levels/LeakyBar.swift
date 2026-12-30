import UIKit

/// The bar fills by itself, but it leaks: hold a finger on each hole until its patch stays.
final class LeakyBar: Level {
    private struct Hole { let at: Double, x: CGFloat, view: UIView; var held = 0.0, isShut = false }
    private var holes: [Hole] = []
    private var drops: [(view: UIView, speed: CGFloat)] = []
    private var finger: CGPoint?
    private var drip = 0.0

    override func build() {
        for at in [35.0, 62, 86] {
            let view = UIView().sized(24, 24)
            view.backgroundColor = paint.ground
            view.layer.borderColor = paint.mid.cgColor
            view.layer.borderWidth = 3
            view.layer.cornerRadius = 12
            view.isUserInteractionEnabled = false
            let x = barLeft + barWidth * CGFloat(at) / 100
            holes.append(Hole(at: at, x: x, view: add(view, x, barY)))
        }
    }

    override func down(_ p: CGPoint) { finger = p }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        if let index = holes.firstIndex(where: { !$0.isShut && filled >= $0.at - 0.5 }) {
            let hole = holes[index], isOn = finger.map { $0.distance(to: CGPoint(x: hole.x, y: barY)) < 48 } ?? false
            holes[index].held = isOn ? hole.held + dt : 0
            hole.view.transform = .init(scaleX: 1 + CGFloat(holes[index].held) * 0.7, y: 1 + CGFloat(holes[index].held) * 0.7)
            if holes[index].held > 0.9 {
                holes[index].isShut = true
                hole.view.backgroundColor = paint.fill
                hole.view.layer.borderColor = paint.ink.cgColor
                tap()
            }
            drip += dt
            if !isOn && drip > 0.14 { drip = 0; leak(hole.x) }
        } else {
            filled += dt * 26
        }
        for index in drops.indices {
            drops[index].speed += 700 * CGFloat(dt)
            drops[index].view.center.y += drops[index].speed * CGFloat(dt)
        }
        drops.filter { $0.view.center.y > H + 10 }.forEach { $0.view.removeFromSuperview() }
        drops.removeAll { $0.view.center.y > H + 10 }
    }

    private func leak(_ x: CGFloat) {
        let drop = UIView().sized(9, 9)
        drop.backgroundColor = paint.fill
        drop.layer.cornerRadius = 4.5
        drop.isUserInteractionEnabled = false
        drops.append((add(drop, x + .random(in: -3...3), barY + 16), 40))
    }
}
