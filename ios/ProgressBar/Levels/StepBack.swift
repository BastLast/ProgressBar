import CoreText
import UIKit

/// The level is there, full, but the nose is on it.
///
/// HARDCORE: one is drawn in again all the time.
final class StepBack: Level {
    private let world = UIView()
    private var zoomed: CGFloat = 1, goal: CGFloat = 1, from: CGFloat = 1
    private var isPinching = false, lastTap = -1.0, lastTouch = -1.0
    private var start: CGPoint?, slide = CGPoint.zero
    /// How much nearer it comes each second, in the hard version.
    private static let drawnIn = 1.5
    private static let fall = (from: 0.9, to: 1.4)

    /// So close that only the feet of the digits and the edge of the bar are seen.
    private var near: CGFloat { H / (barY / 2 - 24) }
    private var hasFallen: Bool { time >= StepBack.fall.to }

    override func build() {
        world.frame = bounds
        world.isUserInteractionEnabled = false
        addSubview(world)
        world.addSubview(number)
        world.addSubview(bar)
        bar.set(100, animated: false)
        // Drawn finely enough to be looked at from there
        number.contentScaleFactor *= 3
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinched)))
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
        switch pinch.state {
        case .began where hasFallen && question == nil:
            isPinching = true
            start = nil
            from = zoomed
        case .changed:
            guard isPinching, question == nil else { return }
            // A hand cannot close to a seventh of its opening
            goal = (from * pow(pinch.scale, 1.4)).clamped(1, near * 1.7)
            zoomed = goal
        default:
            guard isPinching else { return }
            isPinching = false
            if goal > near * 1.1 { shake(world) }
        }
    }

    override func down(_ p: CGPoint) {
        guard hasFallen else { return }
        start = p
        // Banging on the glass is no double tap: one comes after a rest
        let isRested = time - lastTouch > hard(0.6, 0.3)
        lastTouch = time
        if time - lastTap < 0.35 {
            lastTap = -1
            goal = max(1, goal * 0.5)
            tap(.medium)
        } else {
            lastTap = isRested ? time : -1
            zoomed *= 1.05
        }
    }

    override func move(_ p: CGPoint) {
        guard let start, !isPinching else { return }
        slide = CGPoint(x: (p.x - start.x).clamped(-160, 160) * 0.5, y: (p.y - start.y).clamped(-160, 160) * 0.5)
    }

    override func up(_ p: CGPoint) { start = nil }

    override func tick(_ dt: Double) {
        if !hasFallen {
            let share = CGFloat(((time - StepBack.fall.from) / (StepBack.fall.to - StepBack.fall.from)).clamped(0, 1))
            goal = 1 + (near - 1) * share * share
            zoomed = goal
        } else if !isPinching {
            if isHard && goal > 1 { goal *= CGFloat(pow(StepBack.drawnIn, dt)) }
            if goal > near { goal = near }
            if goal < 1.35 { goal = 1 }
            zoomed += (goal - zoomed) * CGFloat(min(1, dt * 11))
            if zoomed < 1.02 { zoomed = 1 }
        }
        if start == nil { let left = CGFloat(max(0, 1 - dt * 10)); slide = CGPoint(x: slide.x * left, y: slide.y * left) }
        // It breathes backwards, as someone who would like to step away
        let breath = hasFallen ? 1 - 0.05 * min(1, (zoomed - 1) / 4) * CGFloat(max(0, sin((time - StepBack.fall.to) * 2))) : 1
        look(zoomed * breath)
        if hasFallen && zoomed <= 1 { look(1); filled = 100 }
    }

    /// Enlarged around a point chosen so that the top of what is seen is just above the feet of the digits.
    private func look(_ scale: CGFloat) {
        let y = (barY / 2 + 26) * near / (near - 1) - H / 2, away = scale > 1 ? slide : .zero
        world.transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: away.x, ty: (1 - scale) * y + away.y)
    }
}
