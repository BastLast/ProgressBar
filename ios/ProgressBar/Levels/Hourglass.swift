import UIKit

/// The bar is half full: the other half is sand, down below. Turn the phone upside down, and wait.
final class Hourglass: Level {
    private var sand = 0.0, flow = false, isTurned = false
    /// Where a finger turned the glass to, and how much of that is still there once let go.
    private var angle: CGFloat = 0, settle = 0.0
    private let top = Shape(), bottom = Shape(), stream = Shape()
    private let glass = Grip()
    override var usesMotion: Bool { true }
    private let high: CGFloat = 74

    override func build() {
        filled = 50
        glass.sized(130, 170).named("glass")
        top.shape.fillColor = paint.fill.cgColor
        bottom.shape.fillColor = paint.fill.cgColor
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.lineWidth = 4
        let frame = Shape(stroke: paint.ink, width: 5)
        frame.draw { path in
            for end in [-1, 1] as [CGFloat] {
                path.move(to: CGPoint(x: -52, y: self.high * end))
                path.addLine(to: CGPoint(x: 52, y: self.high * end))
                path.move(to: CGPoint(x: -42, y: self.high * end))
                path.addCurve(to: CGPoint(x: -5, y: 0), controlPoint1: CGPoint(x: -42, y: 26 * end), controlPoint2: CGPoint(x: -5, y: 20 * end))
                path.move(to: CGPoint(x: 42, y: self.high * end))
                path.addCurve(to: CGPoint(x: 5, y: 0), controlPoint1: CGPoint(x: 42, y: 26 * end), controlPoint2: CGPoint(x: 5, y: 20 * end))
            }
        }
        for part in [top, bottom, stream, frame] { glass.addSubview(part); part.at(65, 85) }
        add(glass, W / 2, below)
        // Turned with a finger, it comes back upright: this is not how it is done
        glass.onMove = { [unowned self] _, finger in
            self.angle = ((finger.x - self.W / 2) / 90).clamped(-2.4, 2.4)
            self.settle = 0
        }
        glass.onEnd = { [unowned self] _, _, _ in
            self.settle = 1
        }
        pour()
    }

    /// The sand in each bulb: a level surface, narrower towards the neck.
    private func pour() {
        func heap(_ shape: Shape, _ share: Double, _ end: CGFloat, fromNeck: Bool) {
            shape.draw { path in
                guard share > 0.01 else { return }
                let deep = (self.high - 8) * CGFloat(share), wide = { (y: CGFloat) -> CGFloat in 6 + 32 * min(1, pow(y / 52, 1.3)) }
                let near = fromNeck ? 4 : self.high - 3 - deep, far = fromNeck ? 4 + deep : self.high - 3
                path.move(to: CGPoint(x: -wide(near), y: near * end))
                for step in 0...8 { let y = near + (far - near) * CGFloat(step) / 8; path.addLine(to: CGPoint(x: -wide(y), y: y * end)) }
                for step in 0...8 { let y = far - (far - near) * CGFloat(step) / 8; path.addLine(to: CGPoint(x: wide(y), y: y * end)) }
                path.close()
            }
        }
        // Upside down, the bulb drawn below is the upper one: its sand lies on the neck
        heap(bottom, 0.62 * (1 - sand), 1, fromNeck: flow)
        heap(top, 0.62 * sand, -1, fromNeck: !flow && sand > 0)
        stream.draw { path in
            guard self.flow && self.sand < 1 else { return }
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 0, y: -self.high + 8))
        }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        flow = motion.held.y < -0.5
        // Where the window turned with the tablet, the hourglass has to be turned over by hand
        isTurned = flow && motion.up.y > 0
    }

    override func tick(_ dt: Double) {
        if flow { sand = min(1, sand + dt / 4) }
        settle = max(0, settle - dt * 2)
        let swing = glass.isHeld ? angle : angle * CGFloat(settle * settle * cos((1 - settle) * 9))
        glass.transform = .init(rotationAngle: swing + (isTurned ? .pi : 0))
        pour()
        filled = 50 + sand * 50
    }
}
