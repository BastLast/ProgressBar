import UIKit

/// The hole the marble has to fall into is a real one: that of the camera. Twice.
final class CameraHole: Level {
    private let ball = UIView().sized(38, 38), halo = Shape()
    private var speed = SIMD2<Double>(), at = SIMD2<Double>()
    private var hole = CGPoint.zero, radius: CGFloat = 24
    private var isFalling = false, bumped = 0.0
    override var usesMotion: Bool { true }

    override func build() {
        ball.backgroundColor = paint.fill
        ball.layer.cornerRadius = 19
        ball.layer.borderWidth = 3
        ball.layer.borderColor = paint.ink.cgColor
        ball.isUserInteractionEnabled = false
        findCamera()
        add(ball, W / 2, below)
        at = [Double(W / 2), Double(below)]
    }

    /// The cut-out of the screen, where there is one; a lens is drawn at the same place elsewhere.
    private func findCamera() {
        let insets = window?.safeAreaInsets ?? .zero, inset = max(insets.left, insets.right)
        let onTheLeft = window?.windowScene?.interfaceOrientation != .landscapeLeft
        // Only when the canvas goes as far as the screen does, or nearly: some iPhones have a few points more
        let isWide = abs(whole.width - W) < 12, isIsland = isWide && inset >= 51, isNotch = isWide && inset >= 40 && !isIsland
        let deep = isIsland ? inset - 29 : isNotch ? 16 : 0
        let long: CGFloat = isIsland ? 126 : isNotch ? 160 : 0, thick: CGFloat = isIsland ? 37 : isNotch ? 32 : 44
        let isReal = isIsland || isNotch, x = isReal ? deep / zoom : 46, size = isReal ? zoom : 1
        hole = CGPoint(x: !isReal ? (onTheLeft ? x : W - x) : onTheLeft ? whole.minX + x : whole.maxX - x, y: H / 2)
        let half = CGSize(width: (thick / 2 + 7) / size, height: (max(long, thick) / 2 + 7) / size)
        radius = half.width
        halo.shape.strokeColor = paint.fill.cgColor
        halo.shape.fillColor = nil
        halo.shape.lineWidth = 4
        halo.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -half.width, y: -half.height, width: half.width * 2, height: half.height * 2), cornerRadius: half.width)) }
        add(halo, hole.x, hole.y)
        if !isReal {
            let lens = Shape(fill: paint.ink), glass = Shape(fill: paint.ground), glint = Shape(fill: paint.ink)
            lens.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -22, y: -22, width: 44, height: 44))) }
            glass.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -14, y: -14, width: 28, height: 28))) }
            glint.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -8, y: -8, width: 8, height: 8))) }
            for part in [lens, glass, glint] { add(part, hole.x, hole.y) }
        }
        idle(halo) { let s = 1 + CGFloat(1 - cos($0 * 2 * .pi / 1.4)) * 0.06; return .init(scaleX: s, y: s) }
    }

    /// Pushed with a finger, it only trembles.
    override func down(_ p: CGPoint) { if p.distance(to: ball.center) < 60 { ball.shakeSideways(5) } }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard !isFalling, dt > 0 else { return }
        #if DEBUG
        let to = SIMD2(Double(hole.x), Double(hole.y)) - at
        FakeSensors.wanted = (to / 120 - speed / 160).clamped(lowerBound: [-1, -1], upperBound: [1, 1])
        #endif
        speed += SIMD2(-motion.up.x, motion.up.y) * 1500 * dt
        speed *= exp(-dt * 0.9)
        at += speed * dt
        let edge = 19.0, right = Double(W) - edge, bottom = Double(H) - edge
        // It bounces on the sides, so it is never lost
        if at.x < edge || at.x > right { bump(speed.x); speed.x *= -0.45; at.x = at.x.clamped(edge, right) }
        if at.y < edge || at.y > bottom { bump(speed.y); speed.y *= -0.45; at.y = at.y.clamped(edge, bottom) }
        ball.center = CGPoint(x: at.x, y: at.y)
        if ball.center.distance(to: hole) < max(26, radius) { fall() }
    }

    private func bump(_ speed: Double) {
        guard abs(speed) > 120, time - bumped > 0.15 else { return }
        bumped = time
        tap()
    }

    private func fall() {
        isFalling = true
        tap(.medium)
        UIView.animate(withDuration: 0.25) {
            self.ball.center = self.hole
            self.ball.transform = .init(scaleX: 0.05, y: 0.05)
        }
        after(0.3) { [unowned self] in
            self.filled += 50
            guard !self.isWon else { self.ball.isHidden = true; return }
            self.at = [Double(self.hole.x < self.W / 2 ? self.W * 0.75 : self.W * 0.25), Double(self.below)]
            self.speed = .zero
            self.ball.center = CGPoint(x: self.at.x, y: self.at.y)
            UIView.animate(withDuration: 0.2) { self.ball.transform = .identity }
            self.isFalling = false
        }
    }
}
