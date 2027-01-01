import UIKit

/// An ordinary level, where nothing answers: it is on the phone of somebody. Two fingers pinched take a step back, then
/// another, until there is a planet, and the planet is the bar.
///
/// HARDCORE: one is drawn in again all the time.
final class StepBack: Level {
    override var isStepFelt: Bool { false }
    private var picture: Picture!
    private var zoomed: CGFloat = 1, goal: CGFloat = 1, from: CGFloat = 1
    private var isPinching = false, lastTap = -1.0, lastTouch = -1.0
    private var start: CGPoint?, slide = CGPoint.zero, seen = 0.0
    /// How much nearer it comes each second, in the hard version.
    private static let drawnIn = 2.6

    /// So close that the phone fills the screen, but for its edges.
    private var near: CGFloat { barWidth * 0.279 }
    private var isOpen: Bool { time >= 0.4 }

    override func build() {
        bar.isHidden = true
        // Drawn elsewhere, it is still read aloud
        number.textColor = .clear
        goal = near
        zoomed = near
        let all = CGRect(x: whole.minX - W / 2, y: whole.minY - barY, width: whole.width, height: whole.height)
        picture = Picture(self, all, behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: CGFloat(self.time))) }
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinched)))
    }

    private func paint(_ crayon: Crayon) {
        // It breathes backwards, as someone who would like to step away
        let breath = isPinching || zoomed < 1.5 ? 1 : 1 - 0.06 * CGFloat(max(0, sin(time * 2)))
        crayon.at(slide.x, slide.y) {
            crayon.abyss(barWidth / 2, near, max(1, zoomed * breath), CGFloat(filled) / 100, number.text ?? "", number.center.y - barY, number.font.pointSize)
        }
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
        switch pinch.state {
        case .began where isOpen && question == nil:
            isPinching = true
            start = nil
            from = zoomed
        case .changed:
            guard isPinching, question == nil else { return }
            // It takes three hands or so, from the phone to the stars
            goal = (from * pow(pinch.scale, 1.8)).clamped(1, near * 1.15)
            zoomed = goal
        default:
            guard isPinching else { return }
            isPinching = false
            if goal > near * 1.1 { shake(picture) }
        }
    }

    override func down(_ p: CGPoint) {
        guard isOpen, goal > 1 else { return }
        start = p
        // Banging on the glass is no double tap: one comes after a rest
        let isRested = time - lastTouch > hard(0.6, 0.3)
        lastTouch = time
        if time - lastTap < 0.35 {
            lastTap = -1
            goal = max(1, goal * 0.22)
            tap(.medium)
        } else {
            lastTap = isRested ? time : -1
            zoomed *= 1.03
        }
    }

    override func move(_ p: CGPoint) {
        guard let start, !isPinching else { return }
        slide = CGPoint(x: (p.x - start.x).clamped(-160, 160) * 0.5, y: (p.y - start.y).clamped(-160, 160) * 0.5)
    }

    override func up(_ p: CGPoint) { start = nil }

    override func tick(_ dt: Double) {
        if !isPinching {
            if isHard && goal > 1 && zoomed > 1 { goal = min(near, goal * CGFloat(pow(StepBack.drawnIn, dt))) }
            if goal > near { goal = near }
            if goal < 1.5 { goal = 1 }
            // As fast from the phone as from the planet
            zoomed *= pow(goal / zoomed, CGFloat(min(1, dt * 8)))
            if zoomed < 1.02 { zoomed = 1 }
        }
        if start == nil { let left = CGFloat(max(0, 1 - dt * 10)); slide = CGPoint(x: slide.x * left, y: slide.y * left) }
        filled = min(99, max(0, Double(1 - log(zoomed) / log(near)) * 100))
        picture.redraw()
        // The whole of it is seen for a moment
        seen = zoomed <= 1 ? seen + dt : 0
        guard isOpen, seen > 0.55 else { return }
        bar.set(100, animated: false)
        bar.isHidden = false
        number.textColor = paint.ink
        filled = 100
    }
}
