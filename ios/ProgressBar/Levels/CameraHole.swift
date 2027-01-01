import UIKit

/// The hole the marble has to fall into is a real one: that of the camera. Twice.
final class CameraHole: Level {
    private let ball = UIView().sized(38, 38), halo = Shape()
    /// The one drawn where the screen has none.
    private let lens = UIView()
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
        halo.shape.strokeColor = paint.fill.cgColor
        halo.shape.fillColor = nil
        halo.shape.lineWidth = 4
        lens.isUserInteractionEnabled = false
        add(halo, 0, 0)
        add(lens, 0, 0)
        idle(halo) { let s = 1 + CGFloat(1 - cos($0 * 2 * .pi / 1.4)) * 0.06; return .init(scaleX: s, y: s) }
        findCamera()
        add(ball, W / 2, below)
        at = [Double(W / 2), Double(below)]
    }

    /// Where a camera is cut out of the screen: its middle, from the corner of the window, and its size, in points.
    struct Cutout: Equatable { let middle: CGPoint, size: CGSize }

    /// Told by the margins the system keeps around it, for want of anything better. An iPhone that folds has a round
    /// one, in a corner of its outer screen, and none inside.
    static func cutout(in window: CGSize, insets: UIEdgeInsets, onTheLeft: Bool) -> Cutout? {
        let inset = max(insets.left, insets.right), deep: CGFloat, size: CGSize, y: CGFloat
        switch inset {
        case 70...: (deep, size, y) = (48, CGSize(width: 37, height: 37), onTheLeft ? 48 : window.height - 48)
        case 51..<70: (deep, size, y) = (inset - 29, CGSize(width: 37, height: 126), window.height / 2)
        case 40..<51: (deep, size, y) = (16, CGSize(width: 32, height: 160), window.height / 2)
        default: return nil
        }
        return Cutout(middle: CGPoint(x: onTheLeft ? deep : window.width - deep, y: y), size: size)
    }

    /// What the camera was found from: once the phone is folded or unfolded, it is another one.
    private struct Around: Equatable { let whole: CGRect, insets: UIEdgeInsets, onTheLeft: Bool }
    private var around: Around?

    /// The cut-out of the screen, where there is one; a lens is drawn at the same place elsewhere.
    private func findCamera() {
        let now = Around(whole: whole, insets: window?.safeAreaInsets ?? .zero, onTheLeft: window?.windowScene?.interfaceOrientation != .landscapeLeft)
        guard now != around else { return }
        around = now
        lens.subviews.forEach { $0.removeFromSuperview() }
        // Only when the canvas goes as far as the screen does, or nearly: some iPhones have a few points more
        let real = abs(whole.width - W) < 12 ? CameraHole.cutout(in: game.size, insets: now.insets, onTheLeft: now.onTheLeft) : nil
        let size = real.map { CGSize(width: $0.size.width / zoom, height: $0.size.height / zoom) } ?? CGSize(width: 44, height: 44)
        let around: CGFloat = real == nil ? 7 : 7 / zoom, half = CGSize(width: size.width / 2 + around, height: size.height / 2 + around)
        hole = real.map { CGPoint(x: whole.minX + $0.middle.x / zoom, y: whole.minY + $0.middle.y / zoom) } ?? CGPoint(x: now.onTheLeft ? 46 : W - 46, y: H / 2)
        radius = half.width
        halo.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -half.width, y: -half.height, width: half.width * 2, height: half.height * 2), cornerRadius: half.width)) }
        halo.at(hole.x, hole.y)
        lens.at(hole.x, hole.y)
        guard real == nil else { return }
        for (colour, x, y, width) in [(paint.ink, 0, 0, 44), (paint.ground, 0, 0, 28), (paint.ink, -4, -4, 8)] as [(UIColor, CGFloat, CGFloat, CGFloat)] {
            let part = Shape(fill: colour)
            part.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -width / 2, y: -width / 2, width: width, height: width))) }
            lens.addSubview(part.at(x, y))
        }
    }

    override func tick(_ dt: Double) { if !isFalling { findCamera() } }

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
        if ball.center.distance(to: hole) < max(26, radius) { tumble() }
    }

    private func bump(_ speed: Double) {
        guard abs(speed) > 120, time - bumped > 0.15 else { return }
        bumped = time
        tap()
    }

    private func tumble() {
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
