import UIKit

/// It rains on an umbrella that keeps the bar dry: turned inside out, it pours the rain into the bar.
final class Umbrella: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.drop, degree: degree) }

    private struct Drop { let view: UIView; var x: CGFloat, y: CGFloat, speed: CGFloat, isCaught = false }
    private static let wide: CGFloat = 150
    private var drops: [Drop] = []
    private var flip = 0.0, isFlipped = false, x: CGFloat = 0, from: CGFloat = 0
    private let canvas = Shape(), handle = Shape(), grip = Grip()
    private var roof: CGFloat { H * 0.5 }
    private var barAt: CGFloat { H - 56 }

    override func build() {
        bar.center.y = barAt
        number.font = Fonts.heavy(80)
        number.fit().at(cornerLeft + number.bounds.width / 2, 60)
        x = W / 2
        for _ in 0..<Int(W / 14) {
            let view = UIView().sized(3, 14)
            view.backgroundColor = paint.fill
            view.layer.cornerRadius = 1.5
            view.isUserInteractionEnabled = false
            addSubview(view)
            drops.append(Drop(view: view, x: .random(in: 20...W - 20), y: .random(in: -20...barAt), speed: .random(in: 420...560)))
        }
        handle.shape.strokeColor = paint.ink.cgColor
        handle.shape.fillColor = nil
        handle.shape.lineWidth = 6
        canvas.shape.fillColor = paint.mid.cgColor
        canvas.shape.strokeColor = paint.ink.cgColor
        canvas.shape.lineWidth = 4
        addSubview(handle)
        addSubview(canvas)
        grip.sized(320, 200).named("umbrella")
        add(grip, x, roof + 20)
        grip.onStart = { [unowned self] in self.from = $0.y }
        grip.onMove = { [unowned self] centre, finger in
            self.x = centre.x.clamped(self.barLeft + 90, self.barLeft + self.barWidth - 90)
            if self.from - finger.y > 55 && !self.isFlipped { self.isFlipped = true; self.tap(.medium) }
            if finger.y - self.from > 70 { self.isFlipped = false }
        }
        grip.onEnd = { [unowned self] _, _, _ in self.grip.at(self.x, self.roof + 20) }
        tick(0)
    }

    override func tick(_ dt: Double) {
        flip += ((isFlipped ? 1 : 0) - flip) * min(1, dt * 9)
        let f = CGFloat(flip), wide = Umbrella.wide, sway = CGFloat(sin(time * 3)) * 3 * (1 - f)
        let edge = roof - f * 40
        canvas.draw { path in
            path.move(to: CGPoint(x: self.x - wide, y: edge + sway))
            path.addQuadCurve(to: CGPoint(x: self.x + wide, y: edge - sway), controlPoint: CGPoint(x: self.x, y: edge - 140 + f * 250))
            path.addQuadCurve(to: CGPoint(x: self.x - wide, y: edge + sway), controlPoint: CGPoint(x: self.x, y: edge - 14 + f * 60))
        }
        handle.draw { path in
            if self.isFlipped {
                path.move(to: CGPoint(x: self.x, y: self.roof + 20))
                path.addLine(to: CGPoint(x: self.x, y: self.barAt - 18))
            } else {
                path.move(to: CGPoint(x: self.x, y: edge - 60))
                path.addLine(to: CGPoint(x: self.x, y: edge + 88))
                path.addArc(withCenter: CGPoint(x: self.x + 14, y: edge + 88), radius: 14, startAngle: .pi, endAngle: 0, clockwise: false)
            }
        }
        var caught = 0.0
        for index in drops.indices {
            drops[index].y += drops[index].speed * CGFloat(dt)
            var drop = drops[index]
            let isUnder = abs(drop.x - x) < wide, dome = pow((drop.x - x) / wide, 2)
            if isUnder && !drop.isCaught && drop.y < barAt - 20 {
                if isFlipped {
                    if drop.y > roof + 20 { drop.isCaught = true; drop.x = x + .random(in: -6...6) }
                } else if drop.y > edge - 68 * (1 - dome) {
                    drop.y = .random(in: -80...0)
                    drop.x = .random(in: 20...W - 20)
                }
            }
            if drop.y > barAt - 8 {
                if abs(drop.x - W / 2) < barWidth / 2 { caught += 0.2 }
                drop.isCaught = false
                drop.y = .random(in: -80...0)
                drop.x = .random(in: 20...W - 20)
            }
            drop.view.center = CGPoint(x: drop.x, y: drop.y)
            drops[index] = drop
        }
        // Turned over, it pours steadily; until then only what falls beside it reaches the bar
        if isFlipped && flip > 0.95 { filled += dt * 28 } else if filled < 24 { filled = min(24, filled + caught) }
    }
}
