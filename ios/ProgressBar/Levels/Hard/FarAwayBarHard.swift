import UIKit

/// What only the HARDCORE version of `FarAwayBar` has: a hedgehog that crosses the road, in front of whoever pulls it. Its
/// origin is between its feet.
final class Hedgehog: UIView {
    private static let waiting: CGFloat = 1.1, crossing: CGFloat = 2.3, ahead: CGFloat = 2.4, forgiven: CGFloat = 0.55
    /// How far along the road it is, and how far aside, from -1 to 1.
    private(set) var away: CGFloat = 0, across: CGFloat = -1
    /// Seconds since the last one was gone, and when the next one comes.
    private var since: CGFloat = 0, comes: CGFloat = .random(in: 1.6...2.4), side: CGFloat = -1
    /// How far the player was when it set foot on the road.
    private var from: CGFloat?
    private let feet = [Shape(), Shape()], body = UIView()

    /// It waits at the side, its eyes on who comes; then it is on the road.
    var isThere: Bool { since > comes }
    var isOnTheRoad: Bool { since > comes + Hedgehog.waiting }

    init(_ paint: Paint) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        for foot in feet {
            foot.shape.strokeColor = paint.ink.over(paint.ground, 0.75).cgColor
            foot.shape.lineWidth = 7
            addSubview(foot)
        }
        addSubview(body)
        func spikes(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -40, y: -6))
            for spike in 0...8 {
                let angle = CGFloat(180 + spike * 20) * .pi / 180, between = angle + 10 * .pi / 180
                path.addLine(to: CGPoint(x: cos(angle) * 46, y: -8 + sin(angle) * 46))
                if spike < 8 { path.addLine(to: CGPoint(x: cos(between) * 34, y: -8 + sin(between) * 34)) }
            }
            path.addLine(to: CGPoint(x: 40, y: -6))
            path.close()
        }
        body.piece(fill: paint.ground, stroke: paint.ground, width: 9, spikes)
        body.piece(fill: paint.ink.over(paint.ground, 0.5), spikes)
        func face(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: 12, y: -34))
            path.addQuadCurve(to: CGPoint(x: 62, y: -8), controlPoint: CGPoint(x: 40, y: -30))
            path.addQuadCurve(to: CGPoint(x: 8, y: -4), controlPoint: CGPoint(x: 40, y: 0))
            path.close()
        }
        body.piece(fill: paint.ink, stroke: paint.ground, width: 4, face)
        body.disc(62, -10, 6, paint.fill)
        body.disc(36, -21, 4.5, paint.ground)
        isHidden = true
    }

    required init?(coder: NSCoder) { nil }

    /// Whether the player went on while it was on the road.
    func live(_ dt: CGFloat, _ way: CGFloat, left: CGFloat) -> Bool {
        since += dt
        // None comes when the bar is at hand
        if !isThere {
            if since + dt > comes && left < Hedgehog.ahead + 0.6 { since = 0 }
            isHidden = true
            return false
        }
        if isHidden {
            isHidden = false
            side = Bool.random() ? 1 : -1
            away = way + Hedgehog.ahead
            from = nil
        }
        // As long as it is not on the road, it keeps its distance
        if !isOnTheRoad { away = way + Hedgehog.ahead }
        let walked = ((since - comes - Hedgehog.waiting) / Hedgehog.crossing).clamped(0, 1)
        across = -side * (1 - 2 * walked)
        body.transform = CGAffineTransform(scaleX: side, y: 1).rotated(by: isOnTheRoad ? sin(since * 16) * 0.06 : 0)
        for (index, foot) in feet.enumerated() {
            let x = CGFloat(index * 30 - 15), step = isOnTheRoad ? sin(since * 16 + CGFloat(index) * 3) * 7 : 0
            foot.draw { $0.line(x, -8, x + step, 0) }
        }
        if walked == 1 {
            since = 0
            comes = .random(in: 1.4...2.6)
            return false
        }
        guard isOnTheRoad else { return false }
        from = min(from ?? way, way)
        return way - from! > Hedgehog.forgiven
    }
}
