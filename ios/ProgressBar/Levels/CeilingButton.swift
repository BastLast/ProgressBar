import simd
import UIKit

/// The screen is a window on a room, and the button is stuck to its ceiling: raise the phone to see it.
final class CeilingButton: Level {
    /// What slides with the phone, and where each thing is at the start.
    private var room: [(view: UIView, home: CGFloat, rise: CGFloat)] = []
    private let arrow = UIView()
    private var button: Key!
    private var start: Double?, angle = 0.0
    /// 1 when the button is higher, -1 for who already looks at the ceiling: it is on the floor then.
    private var way = 1.0
    /// How far the room has slid, and how far a finger drags it.
    private var slid = 0.0, pull: CGFloat = 0, from: CGFloat?
    private var isPressed = false, isSeen = false
    private var turned: Double { start.map { ((angle - $0) * way).clamped(-50, 50) } ?? 0 }
    override var usesMotion: Bool { true }

    override func build() {
        let rise: CGFloat = 600
        // Both begin just out of sight; the number and the bar are on the wall between them
        let ceiling = surface(max(260, barY + 20)), floor = surface(max(260, H - barY + 30)), rose = rose()
        floor.transform = .init(scaleX: 1, y: -1)
        insertSubview(ceiling.at(W / 2, barY), belowSubview: bar)
        insertSubview(floor.at(W / 2, barY), belowSubview: bar)
        insertSubview(rose, belowSubview: bar)
        button = key("+", "key") { [unowned self] in self.press() }
        room = [(number, number.center.y, 0), (bar, barY, 0), (ceiling, barY, 0), (floor, barY, 0), (rose, below, rise), (button, below, rise)]
        rose.at(W / 2, below - rise)
        add(button, W / 2, below - rise)

        // On the glass, while the room slides behind
        for (colour, width) in [(paint.ground, 17), (paint.ink, 8)] as [(UIColor, CGFloat)] {
            arrow.piece(stroke: colour, width: width) { path in
                path.move(to: CGPoint(x: -22, y: 12))
                path.addLine(to: CGPoint(x: 0, y: -10))
                path.addLine(to: CGPoint(x: 22, y: 12))
            }
        }
        arrow.isUserInteractionEnabled = false
        arrow.alpha = 0
        add(arrow, W / 2, below)
        idle(arrow) { [unowned self] t in
            .init(scaleX: 1, y: CGFloat(self.way)).translatedBy(x: 0, y: -CGFloat(abs(sin(t * 2.6))) * 14)
        }
    }

    /// The ink, laid that much over the ground.
    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    /// The ceiling, from its cornice so far above the bar; the floor is the same upside down.
    private func surface(_ cornice: CGFloat) -> UIView {
        let surface = UIView(), wide = W / 2 + 10, deep: CGFloat = 840
        surface.isUserInteractionEnabled = false
        func across(_ y: CGFloat, _ colour: UIColor, _ width: CGFloat) {
            surface.piece(stroke: colour, width: width) { $0.move(to: CGPoint(x: -wide, y: -y)); $0.addLine(to: CGPoint(x: wide, y: -y)) }
        }
        surface.piece(fill: shade(0.1)) { $0.append(UIBezierPath(rect: CGRect(x: -wide, y: -cornice - deep, width: wide * 2, height: deep))) }
        // Everything is larger the nearer it comes to the head: 1 at the cornice, more than 3 right above
        func size(_ y: CGFloat) -> CGFloat { 1 + y / deep * 2.23 }
        // The joists, one behind another at equal distances
        for joist in 1...5 {
            let near = 1 / (1 - CGFloat(joist) * 0.13), y = (near - 1) / 2.23 * deep
            across(cornice + y, shade(0.2), 2 * near)
        }
        // The beams spread out as they come over the head
        surface.piece(fill: shade(0.2), stroke: shade(0.34), width: 2.5) { path in
            for beam in -4...4 {
                let x = CGFloat(beam) * 130, half: CGFloat = 7
                path.move(to: CGPoint(x: x - half, y: -cornice))
                path.addLine(to: CGPoint(x: (x - half) * size(deep), y: -cornice - deep))
                path.addLine(to: CGPoint(x: (x + half) * size(deep), y: -cornice - deep))
                path.addLine(to: CGPoint(x: x + half, y: -cornice))
                path.close()
            }
        }
        // The cornice, with its moulding down the wall
        surface.piece(fill: shade(0.18)) { $0.append(UIBezierPath(rect: CGRect(x: -wide, y: -cornice, width: wide * 2, height: 16))) }
        across(cornice, paint.ink, 5)
        across(cornice - 16, shade(0.45), 3)
        return surface
    }

    /// The round of plaster of the ceiling, with the button in its middle.
    private func rose() -> UIView {
        let rose = UIView()
        rose.isUserInteractionEnabled = false
        func oval(_ wide: CGFloat, _ high: CGFloat) -> UIBezierPath { UIBezierPath(ovalIn: CGRect(x: -wide, y: -high, width: wide * 2, height: high * 2)) }
        rose.piece(fill: shade(0.1), stroke: shade(0.55), width: 3) { $0.append(oval(190, 104)) }
        // Its flutes, between the two rounds
        rose.piece(stroke: shade(0.3), width: 3) { path in
            for flute in 0..<28 {
                let angle = CGFloat(flute) / 28 * 2 * .pi
                path.move(to: CGPoint(x: cos(angle) * 142, y: sin(angle) * 76))
                path.addLine(to: CGPoint(x: cos(angle) * 176, y: sin(angle) * 95))
            }
        }
        rose.piece(fill: shade(0.1), stroke: shade(0.55), width: 3) { $0.append(oval(128, 68)) }
        return rose
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let long = length(motion.held)
        guard long > 0.5 else { return }
        // How high the back of the phone looks: -90 lying on a table, 0 upright, 90 held above the head
        let now = -asin((motion.held.z / long).clamped(-1, 1)) * 180 / .pi
        if start == nil {
            start = now
            angle = now
            way = now > 25 ? -1 : 1
        }
        angle += (now - angle) * min(1, dt * 10)
    }

    /// Pulled with a finger, the room resists, then comes back.
    override func down(_ p: CGPoint) { from = p.y }
    override func move(_ p: CGPoint) { if let from { pull = (p.y - from) * 0.22 } }
    override func up(_ p: CGPoint) {
        from = nil
        if abs(pull) > 6 { arrow.hop(18 * CGFloat(way)) }
    }

    override func tick(_ dt: Double) {
        guard !isPressed else { return }
        if from == nil { pull *= CGFloat(exp(-dt * 9)) }
        slid += (turned * 12 * way - slid) * (1 - exp(-dt * 18))
        for one in room { one.view.center.y = one.home - one.rise * CGFloat(way) + CGFloat(slid) + pull }
        // The arrow waits to know which way, and has nothing left to say once the button is there
        let isIn = (0...H).contains(button.center.y)
        if isIn && !isSeen { tap() }
        isSeen = isIn
        arrow.alpha += ((isSeen || time < 0.5 ? 0 : 1) - arrow.alpha) * CGFloat(min(1, dt * 10))
    }

    private func press() {
        // Not where the window goes further than the canvas, and nothing is drawn
        guard !isPressed, bounds.contains(button.center) else { return }
        isPressed = true
        arrow.isHidden = true
        tap(.medium)
        // The bar, left behind, comes back to be filled, and the ceiling makes room for it
        UIView.animate(withDuration: 0.36, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0) {
            for one in self.room { one.view.center.y = one.home + (636 - one.rise) * CGFloat(self.way) }
            self.bar.center.y = self.barY
        }
        after(0.42) { [unowned self] in self.filled = 100 }
    }
}
