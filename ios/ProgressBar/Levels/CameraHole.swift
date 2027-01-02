import UIKit

/// The hole the ball has to fall into is a real one: that of the camera. See `GolfMole` for the course around it. Twice.
///
/// HARDCORE: the mole has dug other holes on the way. A ball that falls into one of them is a fall.
final class CameraHole: Level {
    private lazy var golf = GolfMole(self)
    private var speed = SIMD2<Double>(), at = SIMD2<Double>()
    private var hole = CGPoint.zero, radius: CGFloat = 24
    /// From 0, about to fall, to 1, gone.
    private var falling: CGFloat?
    /// The hole of the mole it falls into, if it does.
    private var trapped: CGPoint?
    private static let trapping: CGFloat = 19
    private var bumped = 0.0
    override var fuse: Double { 60 }
    override var usesMotion: Bool { true }

    override func build() {
        golf.isDug = isHard
        findCamera()
        at = [Double(W / 2), Double(below)]
        lay(0)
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
        // Only when the canvas goes as far as the screen does, or nearly: some iPhones have a few points more
        let real = abs(whole.width - W) < 12 ? CameraHole.cutout(in: game.size, insets: now.insets, onTheLeft: now.onTheLeft) : nil
        let size = real.map { CGSize(width: $0.size.width / zoom, height: $0.size.height / zoom) } ?? CGSize(width: 34, height: 34)
        let around: CGFloat = real == nil ? 7 : 7 / zoom, half = CGSize(width: size.width / 2 + around, height: size.height / 2 + around)
        hole = real.map { CGPoint(x: whole.minX + $0.middle.x / zoom, y: whole.minY + $0.middle.y / zoom) } ?? CGPoint(x: now.onTheLeft ? 46 : W - 46, y: H / 2)
        radius = half.width
        golf.isReal = real != nil
        golf.holeX = hole.x - W / 2
        golf.holeY = hole.y - barY
        golf.holeWide = half.width
        golf.holeHigh = half.height
    }

    override func tick(_ dt: Double) {
        if let gone = falling { fallIn(gone + CGFloat(dt / 0.28)) } else { findCamera() }
        lay(dt)
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { lay(dt) } }

    private func lay(_ dt: Double) {
        golf.ballX = CGFloat(at.x) - W / 2
        golf.ballY = CGFloat(at.y) - barY
        golf.ballSize = 1 - (falling ?? 0)
        golf.isBallOut = !isWon
        golf.step(dt)
    }

    /// Pushed with a finger, it only trembles.
    override func down(_ p: CGPoint) { if p.distance(to: middle) < 60 { golf.refuse() } }

    #if DEBUG
    /// The way to the flag, whatever is on it.
    var straight: SIMD2<Double> { ((SIMD2(Double(hole.x), Double(hole.y)) - at) / 120 - speed / 160).clamped(lowerBound: [-1, -1], upperBound: [1, 1]) }
    #endif

    private var middle: CGPoint { CGPoint(x: at.x, y: at.y) }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard falling == nil, dt > 0 else { return }
        #if DEBUG
        // Up to the path between the holes of the mole, then along it
        let isOffThePath = isHard && at.y > Double(barY) + 26 && abs(at.x - Double(hole.x)) > 130
        let to = (isOffThePath ? SIMD2(at.x, Double(barY) + 8) : SIMD2(Double(hole.x), Double(hole.y))) - at
        FakeSensors.wanted = (to / 120 - speed / 160).clamped(lowerBound: [-1, -1], upperBound: [1, 1])
        #endif
        speed += SIMD2(-motion.up.x, motion.up.y) * 1500 * dt
        speed *= exp(-dt * 0.9)
        at += speed * dt
        let edge = 19.0, right = Double(W) - edge, bottom = Double(H) - edge
        // It bounces on the sides, so it is never lost
        if at.x < edge || at.x > right { bump(speed.x); speed.x *= -0.45; at.x = at.x.clamped(edge, right) }
        if at.y < edge || at.y > bottom { bump(speed.y); speed.y *= -0.45; at.y = at.y.clamped(edge, bottom) }
        if middle.distance(to: hole) < max(26, radius) { falling = 0; tap(.medium) }
        else if let trap = golf.traps.map({ CGPoint(x: $0.x + W / 2, y: $0.y + barY) }).first(where: { $0.distance(to: middle) < CameraHole.trapping }) {
            trapped = trap
            falling = 0
            Sounds.shared.play(.drop)
        }
    }

    private func bump(_ speed: Double) {
        guard abs(speed) > 120, time - bumped > 0.15 else { return }
        bumped = time
        tap()
    }

    private func fallIn(_ gone: CGFloat) {
        falling = gone
        let hole = trapped ?? self.hole
        at += (SIMD2(Double(hole.x), Double(hole.y)) - at) * 0.3
        guard gone >= 1 else { return }
        if trapped != nil { fall(); return }
        falling = nil
        golf.holed += 1
        filled = Double(golf.holed) * 50
        at = [Double(hole.x < W / 2 ? W * 0.75 : W * 0.25), Double(below)]
        speed = .zero
    }
}
