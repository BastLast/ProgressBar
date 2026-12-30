import CoreText
import UIKit

/// The bar is a rubber band.
final class RubberBand: Level {
    private let back = Shape(), front = Shape()
    private var pull: CGFloat = 0, speed: CGFloat = 0, x: CGFloat = 0, held: CGPoint?
    private var isShot = false, since = 2.5
    /// How far it has to be pulled.
    private static let far: CGFloat = 115

    override func build() {
        bar.isHidden = true
        x = W / 2
        for (part, color) in [(back, paint.track), (front, paint.fill)] {
            part.shape.fillColor = nil
            part.shape.strokeColor = color.cgColor
            part.shape.lineWidth = 16
            addSubview(part)
        }
        for end in [barLeft + 8, barLeft + barWidth - 8] {
            let nail = Shape(fill: paint.ground, stroke: paint.ink, width: 4)
            nail.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -6, y: -6, width: 12, height: 12))) }
            add(nail, end, barY)
        }
        lay()
    }

    override func down(_ p: CGPoint) {
        guard !isShot else { return }
        if abs(p.y - barY) < 56 { held = p; move(p) } else { speed += p.y > barY ? 200 : -200 }
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        pull = (p.y - held.y).clamped(-140, 170)
        x = p.x.clamped(barLeft + 90, barLeft + barWidth - 90)
        speed = 0
    }

    override func up(_ p: CGPoint) {
        guard held != nil else { return }
        held = nil
        since = 0
        let share = min(1, abs(pull) / RubberBand.far)
        guard share > 0.15 else { return }
        speed = -pull * 30
        filled = 0
        tap(share >= 1 ? .heavy : .light)
        if share >= 1 { isShot = true } else { filled = Double(share) * 70 }
    }

    override func tick(_ dt: Double) {
        since += dt
        if held == nil {
            for _ in 0..<4 {
                let step = CGFloat(dt / 4)
                speed += -pull * 1400 * step - speed * (isShot ? 13 : 5) * step
                pull += speed * step
            }
            // Plucked, as a string: it is not as stiff as it looks
            if since > 3 { since = 0; if abs(pull) < 1 { speed = 300 } }
            if isShot {
                let new = filled + dt * 240
                if new >= 100 { pull = 0; lay(); front.shape.strokeEnd = 1 }
                filled = new
            } else if filled > 0 {
                filled -= dt * 45
            }
        }
        lay()
    }

    private func lay() {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: barLeft + 8, y: barY))
        path.addQuadCurve(to: CGPoint(x: barLeft + barWidth - 8, y: barY), controlPoint: CGPoint(x: x, y: barY + pull * 1.8))
        back.shape.path = path.cgPath
        front.shape.path = path.cgPath
        front.shape.strokeEnd = CGFloat(filled / 100)
        front.isHidden = filled <= 0
    }
}
