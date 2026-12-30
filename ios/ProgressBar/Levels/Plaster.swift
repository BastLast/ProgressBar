import CoreText
import UIKit

final class Plaster: Level {
    private static let half: CGFloat = 280, high: CGFloat = 45
    private let plaster = UIView(), body = Shape(), pad = Shape(), holes = Shape(), flap = Shape(), grip = Grip()
    /// How much has come off, and how far the hand has pulled.
    private var peeled: CGFloat = 14, pull: CGFloat = 0
    private var trail: [(pull: CGFloat, time: Double)] = []
    private var from = CGPoint.zero, isOff = false, isHurt = false, isRefused = false
    /// How fast is fast enough, less and less after each miss.
    private var needed: CGFloat = 900

    override func build() {
        let y = (H * 0.55).rounded()
        bar.sized(barWidth, 34).center.y = y
        bar.set(100, animated: false)
        plaster.isUserInteractionEnabled = false
        add(plaster, W / 2, y)
        for (part, color) in [(body, paint.pale), (pad, paint.mid), (holes, paint.ground), (flap, paint.ink)] {
            part.shape.fillColor = color.cgColor
            plaster.addSubview(part)
        }
        for part in [body, flap] {
            part.shape.strokeColor = paint.ground.cgColor
            part.shape.lineWidth = 4
        }
        grip.sized(150, 150).named("corner")
        add(grip, W / 2 + Plaster.half - 25, y)
        grip.onStart = { [unowned self] in
            self.from = $0
            self.isRefused = false
            self.trail = [(0, self.time)]
        }
        grip.onMove = { [unowned self] _, finger in self.pulled(to: finger) }
        grip.onEnd = { [unowned self] _, _, moved in
            guard !self.isOff else { return }
            if !moved { self.peeled = 50 }
            if self.pull > 30 { self.isHurt = true; self.needed = max(350, self.needed * 0.8) }
            self.pull = 0
        }
        lay()
    }

    private func pulled(to finger: CGPoint) {
        guard !isOff else { return }
        // Upwards or downwards will do as well, but it cannot go where it is not stuck
        pull = hypot(max(0, from.x - finger.x), finger.y - from.y)
        if finger.x - from.x > 40 && pull < 40 && !isRefused { isRefused = true; plaster.shakeSideways(6) }
        trail = trail.filter { time - $0.time < 0.12 } + [(pull, time)]
        let first = trail[0], speed = (pull - first.pull) / CGFloat(max(1.0 / 60, time - first.time))
        peeled = max(34, min(pull / 2, Plaster.half * 0.6))
        if pull > 130 && speed > needed { tear() }
    }

    private func tear() {
        isOff = true
        pull = 0
        grip.isUserInteractionEnabled = false
        Sounds.shared.play(.peel)
        tap(.heavy)
        number.hop(16, 0.4)
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    /// Anywhere else it holds: only its end shows that it can come off.
    override func down(_ p: CGPoint) { if !isOff && abs(p.y - plaster.center.y) < 70 { peeled = max(peeled, 60) } }

    override func tick(_ dt: Double) {
        if isOff {
            peeled = min(Plaster.half * 2, peeled + CGFloat(dt) * 4200)
            if peeled >= Plaster.half * 1.6 {
                plaster.center = plaster.center + CGPoint(x: CGFloat(dt) * -2600, y: CGFloat(dt) * -500)
                plaster.transform = plaster.transform.rotated(by: CGFloat(dt) * 1.4)
            }
        } else if !grip.isHeld {
            let rest = 16 + CGFloat(max(0, sin(time * 2.4))) * 14
            peeled = peeled > rest + 4 ? max(rest, peeled - CGFloat(dt) * 700) : rest
            if isHurt && peeled <= rest { isHurt = false; shake(number) }
        } else if pull < 1 {
            peeled = 34
        }
        lay()
    }

    /// Its end is folded back over the rest of it, and stretches when the glue no longer gives way.
    private func lay() {
        let half = Plaster.half, high = Plaster.high, fold = half - peeled
        let long = max(peeled, min(pull - peeled, peeled * 1.6)), thin = high * (1 - 0.35 * (long / max(1, peeled) - 1))
        body.shape.path = UIBezierPath(roundedRect: CGRect(x: -half, y: -high, width: max(0, fold + half), height: high * 2), byRoundingCorners: [.topLeft, .bottomLeft], cornerRadii: CGSize(width: 26, height: 26)).cgPath
        pad.shape.path = fold > -90 ? CGPath(rect: CGRect(x: -90, y: -high + 8, width: min(90, fold) + 90, height: high * 2 - 16), transform: nil) : nil
        holes.draw { path in
            for x in [120, 150, 180, 210, 240] as [CGFloat] {
                for spot in [CGPoint(x: -x, y: -18), CGPoint(x: -x, y: 18), CGPoint(x: x, y: -18), CGPoint(x: x, y: 18)] where spot.x < fold - 6 {
                    path.append(UIBezierPath(ovalIn: CGRect(x: spot.x - 4, y: spot.y - 4, width: 8, height: 8)))
                }
            }
        }
        flap.shape.path = UIBezierPath(roundedRect: CGRect(x: fold - long, y: -thin, width: long, height: thin * 2), byRoundingCorners: [.topLeft, .bottomLeft], cornerRadii: CGSize(width: min(26, long), height: 26)).cgPath
    }
}
