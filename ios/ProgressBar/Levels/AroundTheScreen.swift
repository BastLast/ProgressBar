import UIKit

/// A wall stands on the right: leave by the left, and come back from the other side.
final class AroundTheScreen: SwipeLevel {
    private let ball = UIView().sized(46, 46), twin = UIView().sized(46, 46)
    private var x: CGFloat = 0, speed: CGFloat = 0, hasBounced = false
    private var home: CGFloat { W * 0.39 }
    private var wall: CGFloat { W * 0.6 }
    private var hole: CGFloat { W * 0.81 }

    override func build() {
        let slide = Shape(stroke: paint.ink, width: 3), block = UIView().sized(26, 76), ring = Shape(stroke: paint.fill, width: 5)
        slide.draw { path in
            for y in [-38, 38] as [CGFloat] {
                path.move(to: CGPoint(x: -20, y: y))
                path.addLine(to: CGPoint(x: self.W + 20, y: y))
            }
        }
        add(slide, 0, below)
        block.backgroundColor = paint.ink
        block.isUserInteractionEnabled = false
        add(block, wall + 13, below)
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -27, y: -27, width: 54, height: 54))) }
        add(ring, hole, below)
        for one in [ball, twin] {
            one.backgroundColor = paint.fill
            one.layer.cornerRadius = 23
            one.isUserInteractionEnabled = false
            add(one, W * 2, below)
        }
        x = home
        tick(0)
    }

    override func swiped(_ toTheRight: Bool) {
        guard abs(speed) < 6 else { return }
        speed = toTheRight ? 1050 : -1050
        hasBounced = false
    }

    override func tick(_ dt: Double) {
        let step = CGFloat(dt)
        x += speed * step
        speed *= exp(-step * (speed > 0 || hasBounced ? 1.4 : 0.5))
        if speed > 0 && x > wall - 23 {
            x = wall - 23
            speed *= -0.62
            hasBounced = true
            shake(ball)
        }
        if abs(speed) < 25 { speed = 0 }
        // Bounced a little past the left edge, it shows at the right one: that is the clue
        if speed == 0 && x < home { x += (home - x) * min(1, step * 3) }
        ball.center.x = x
        twin.center.x = x + W + 46
        if x + W + 46 <= hole + 6 && !hasBounced {
            twin.center.x = hole
            filled = 100
        }
    }
}
