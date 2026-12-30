import UIKit

/// Move while the eye is shut, freeze as soon as it opens.
final class ShutEye: Level {
    private enum Eye { case open, shut, warning, caught }
    private let ball = Grip(), lid = Shape(), white = Shape(), iris = UIView(), eye = UIView()
    private var state = Eye.open, left = 1.1, openness = 1.0
    private var x: CGFloat = 0, seen: CGFloat = 0, kept: CGFloat = 0, slack: CGFloat = 10, misses = 0
    private var from: CGFloat { barLeft + 14 }
    private var to: CGFloat { barLeft + barWidth - 14 }

    override func build() {
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        eye.isUserInteractionEnabled = false
        eye.sized(180, 120)
        add(eye, W / 2, barY / 2 - 4)
        white.shape.fillColor = paint.ink.cgColor
        iris.sized(46, 46)
        iris.backgroundColor = paint.ground
        iris.layer.cornerRadius = 23
        lid.shape.strokeColor = paint.ink.cgColor
        lid.shape.fillColor = nil
        lid.shape.lineWidth = 5
        for part in [white, iris, lid] as [UIView] { eye.addSubview(part) }
        x = from
        seen = x
        kept = x
        ball.sized(80, 80).named("ball")
        let round = UIView(frame: CGRect(x: 18, y: 18, width: 44, height: 44))
        round.backgroundColor = paint.ink
        round.layer.cornerRadius = 22
        round.layer.borderColor = paint.ground.cgColor
        round.layer.borderWidth = 3
        round.isUserInteractionEnabled = false
        ball.addSubview(round)
        add(ball, x, barY)
        ball.onMove = { [unowned self] centre, _ in self.push(centre.x.clamped(self.from, self.to)) }
        look()
    }

    /// For the tests, which cannot see the eye.
    var isShut: Bool { state == .shut && left > 0.05 }

    private func push(_ wanted: CGFloat) {
        guard state == .open else {
            if state != .caught { x = max(kept, wanted) }
            return
        }
        guard abs(wanted - seen) > slack, openness > 0.8 else { return }
        misses += 1
        if misses > 1 { slack = 22 }
        x = kept
        shake(ball)
        state = .caught
        left = 0.7
    }

    override func tick(_ dt: Double) {
        left -= dt
        if left <= 0 {
            switch state {
            case .open: state = .shut; left = .random(in: 0.9...1.9)
            case .shut: state = .warning; left = 0.45
            case .warning, .caught: state = .open; left = .random(in: 0.8...1.5); seen = x
            }
        }
        // Where a third was passed, one never goes back before it
        for third in [1, 2] as [CGFloat] { let mark = from + (to - from) * third / 3; if x > mark { kept = max(kept, mark) } }
        let goal = state == .shut ? 0 : state == .warning ? 0.28 + sin(time * 34) * 0.12 : 1
        openness += (goal - openness) * min(1, dt * 14)
        look()
        ball.center = CGPoint(x: x, y: barY)
        filled = Double((x - from) / (to - from)) * 101
    }

    private func look() {
        let open = CGFloat(openness) * 62
        func almond(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -84, y: 0))
            path.addQuadCurve(to: CGPoint(x: 84, y: 0), controlPoint: CGPoint(x: 0, y: -open * 1.6))
            path.addQuadCurve(to: CGPoint(x: -84, y: 0), controlPoint: CGPoint(x: 0, y: open * 1.6))
        }
        white.draw(almond)
        lid.draw(almond)
        for part in [white, lid] { part.at(90, 60) }
        iris.center = CGPoint(x: 90 + ((x - from) / (to - from) - 0.5) * 60, y: 60)
        iris.transform = .init(scaleX: 1, y: max(0.02, min(1, CGFloat(openness) * 1.1)))
        iris.alpha = openness < 0.12 ? 0 : 1
    }
}
