import CoreText
import UIKit

final class Popcorn: Level {
    private struct Corn { let view: UIView, front: Shape; var x: CGFloat, y: CGFloat, across: CGFloat, speed: CGFloat; let rest: CGFloat }
    private static let grains = 26
    private var corns: [Corn] = [], seeds: [Shape] = []
    private let flames = Shape(), heap = UIView()
    private var isHeld = false, isBurnt = false, isServed = false
    private var heat = 0.0, pause = 0.0, quiet = 0.0
    /// Nothing is left to burst.
    var isQuiet: Bool { corns.count >= Popcorn.grains }
    private var top: CGFloat { below + 4 }

    override func build() {
        let x = W / 2, pan = Shape(fill: paint.track, stroke: paint.mid, width: 5), handle = Shape(stroke: paint.mid, width: 13)
        handle.draw { path in
            path.move(to: CGPoint(x: x + 122, y: self.top + 14))
            path.addLine(to: CGPoint(x: x + 262, y: self.top + 6))
        }
        pan.draw { path in
            path.move(to: CGPoint(x: x - 124, y: self.top))
            path.addLine(to: CGPoint(x: x + 124, y: self.top))
            path.addLine(to: CGPoint(x: x + 102, y: self.top + 56))
            path.addLine(to: CGPoint(x: x - 102, y: self.top + 56))
            path.close()
        }
        flames.shape.fillColor = paint.fill.cgColor
        addSubview(flames)
        addSubview(handle)
        addSubview(pan)
        for index in 0..<9 {
            let seed = Shape(fill: paint.fill)
            seed.draw { path in
                path.move(to: CGPoint(x: 0, y: -8))
                path.addQuadCurve(to: CGPoint(x: 0, y: 6), controlPoint: CGPoint(x: 12, y: 6))
                path.addQuadCurve(to: CGPoint(x: 0, y: -8), controlPoint: CGPoint(x: -12, y: 6))
            }
            seeds.append(add(seed, x + CGFloat(index - 4) * 21, top + 43))
        }
        heap.isUserInteractionEnabled = false
        add(heap.sized(W, H), W / 2, H / 2)
    }

    override func down(_ p: CGPoint) { if !isBurnt && !isServed { isHeld = true } }
    override func up(_ p: CGPoint) { isHeld = false }

    override func tick(_ dt: Double) {
        // It cools down fast: letting go too soon has to be seen, and the pan does not finish by itself
        heat = (heat + (isHeld ? dt * 0.5 : -dt * (isServed ? 3 : 1.4))).clamped(0, 1.4)
        burn()
        if heat > 0.55 && !isQuiet && !isBurnt {
            pause -= dt
            if pause <= 0 { burst() }
        }
        if isQuiet && !isBurnt && !isServed {
            if isHeld { quiet += dt } else { serve() }
            if quiet > 1.7 { blacken() }
        }
        for index in corns.indices {
            var corn = corns[index]
            corn.speed += 900 * CGFloat(dt)
            corn.y += corn.speed * CGFloat(dt)
            corn.x = (corn.x + corn.across * CGFloat(dt)).clamped(W / 2 - 98, W / 2 + 98)
            if corn.y > corn.rest && corn.speed > 0 { corn.y = corn.rest; corn.speed = 0; corn.across = 0 }
            corn.view.center = CGPoint(x: corn.x, y: corn.y)
            corns[index] = corn
        }
        for (index, seed) in seeds.enumerated() {
            seed.transform = heat > 0.2 ? .init(translationX: 0, y: CGFloat(abs(sin(time * 21 + Double(index) * 2)) * -5 * min(1, heat))) : .identity
        }
    }

    /// The fire; with nobody touching, a pilot light blinks where it would be.
    private func burn() {
        let strength = CGFloat(max(min(1, heat), 0.32 + 0.1 * sin(time * 4))), base = top + 94
        flames.draw { path in
            for index in 0..<4 {
                let x = self.W / 2 + CGFloat(index * 2 - 3) * 24, wide = 5 + 8 * strength
                let high = 28 * strength + CGFloat(sin(self.time * 11 + Double(index))) * 5 * strength
                path.move(to: CGPoint(x: x, y: base))
                path.addCurve(to: CGPoint(x: x, y: base - high), controlPoint1: CGPoint(x: x - wide * 1.5, y: base), controlPoint2: CGPoint(x: x - wide * 0.4, y: base - high * 0.5))
                path.addCurve(to: CGPoint(x: x, y: base), controlPoint1: CGPoint(x: x + wide * 0.4, y: base - high * 0.5), controlPoint2: CGPoint(x: x + wide * 1.5, y: base))
            }
        }
    }

    /// First one, then all of them, then one here and there.
    private func burst() {
        let done = Double(corns.count) / Double(Popcorn.grains)
        pause = 0.42 - 0.36 * sin(.pi * min(1, done * 1.05))
        let view = UIView(), back = Shape(fill: paint.ground), front = Shape(fill: paint.ink), puffs = [(-6, -2), (5, -6), (7, 4), (-3, 6)] as [(CGFloat, CGFloat)]
        for (shape, radius) in [(back, 9.5), (front, 7.5)] as [(Shape, CGFloat)] {
            for (x, y) in puffs {
                let puff = Shape(fill: UIColor(cgColor: shape.shape.fillColor!))
                puff.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))) }
                shape.addSubview(puff)
            }
            view.addSubview(shape)
        }
        view.transform = CGAffineTransform(rotationAngle: .random(in: 0...6))
        heap.addSubview(view)
        let rest = top + .random(in: 2...38) - CGFloat(corns.count / 9) * 15
        corns.append(Corn(view: view, front: front, x: W / 2 + .random(in: -88...88), y: top + 20, across: .random(in: -60...60), speed: .random(in: -350 ... -240), rest: rest))
        view.center = CGPoint(x: corns.last!.x, y: corns.last!.y)
        seeds[min(8, corns.count * 9 / Popcorn.grains)].isHidden = true
        if isQuiet { seeds.forEach { $0.isHidden = true } }
        filled = Double(corns.count) / Double(Popcorn.grains) * 96
        Sounds.shared.play(.click, degree: corns.count % 4)
        tap(.light)
    }

    /// The fire goes out at the right moment: all of it jumps in the pan.
    private func serve() {
        isServed = true
        tap(.medium)
        for index in corns.indices { corns[index].speed = .random(in: -260 ... -150) }
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    private func blacken() {
        isBurnt = true
        isHeld = false
        for corn in corns {
            corn.front.subviews.forEach { ($0 as? Shape)?.shape.fillColor = paint.line.cgColor }
            corn.view.transform = corn.view.transform.scaledBy(x: 0.75, y: 0.75)
        }
        for index in 0..<5 {
            let smoke = Shape(stroke: paint.mid, width: 4), size = CGFloat(12 + index * 3)
            smoke.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -size, y: -size, width: size * 2, height: size * 2))) }
            heap.addSubview(smoke.at(W / 2 + CGFloat(index - 2) * 38, top - 24))
            UIView.animate(withDuration: 1, delay: Double(index % 3) * 0.08, options: .curveEaseOut) {
                smoke.center.y -= 90
                smoke.transform = .init(scaleX: 1.6, y: 1.6)
                smoke.alpha = 0
            }
        }
        fail()
        // The pan is still hot: less to wait the second time
        after(1.1) { [unowned self] in
            self.heap.subviews.forEach { $0.removeFromSuperview() }
            self.corns = []
            self.seeds.forEach { $0.isHidden = false }
            self.heat = 0.5
            self.quiet = 0
            self.pause = 0
            self.isBurnt = false
        }
    }
}
