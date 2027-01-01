import UIKit

/// The arrow of a computer is what clicks, not the finger: slide to move it, touch to click. The mouse on the desk does
/// as the finger does. A window closed opens another one, as they do.
///
/// HARDCORE: the mouse is the wrong way round, and so is all it does. There are five windows, one of which slips away
/// when it is about to be caught; and a click beside them is a fall.
final class MouseArrow: Level {
    /// Where the button of each window is, and which of them has eyes.
    private static let places = [(215, 90), (-200, 94), (20, 86), (-230, 84), (120, 92)].map { CGPoint(x: $0.0, y: $0.1) }, sly = 3
    private var windows: Int { hard(3, MouseArrow.places.count) }
    private var front: Picture!
    /// The arrow, and the button of the window that is open, from the middle of the bar.
    private(set) var tip = CGPoint(x: -210, y: 44), key = MouseArrow.places[0]
    private var open = 0, from: (finger: CGPoint, tip: CGPoint)?, travelled: CGFloat = 0
    private var clicked: CGFloat = 0, hit: CGFloat = 0, wave = CGPoint.zero, age: CGFloat = 0, wonFor: CGFloat = 0
    /// How much of its size a window has, and how long ago the one with eyes was first pointed at.
    private var grown: CGFloat = 1, seen: CGFloat = -1
    /// What a finger is worth for the arrow.
    var faster: CGFloat { hard(1.3, -1.3) }
    override var fuse: Double { 40 }

    override func build() {
        let reach = barWidth / 2, low = H - barY, edge = W / 2 + 4
        let back = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { [unowned self] in Crayon(on: $0, time: self.age).computer(reach, edge, low) }
        sendSubviewToBack(back)
        front = Picture(self, CGRect(x: -reach - 8, y: -154, width: barWidth + 16, height: low + 154)) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        live(0)
    }

    private var isOver: Bool { abs(tip.x - key.x) < 52 && abs(tip.y - key.y) < 26 }

    override func down(_ p: CGPoint) {
        from = (p, tip)
        travelled = 0
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        travelled = max(travelled, p.distance(to: from.finger))
        guard travelled > 6 else { return }
        let reach = barWidth / 2
        tip = CGPoint(x: (from.tip.x + (p.x - from.finger.x) * faster).clamped(-reach, reach - 16), y: (from.tip.y + (p.y - from.finger.y) * faster).clamped(-148, 128))
    }

    override func up(_ p: CGPoint) {
        defer { from = nil }
        guard from != nil, travelled <= 8 else { return }
        // The click is over there, at the tip
        clicked = 1
        wave = tip
        Sounds.shared.play(.click)
        if isOver && hit == 0 && grown > 0.8 {
            hit = 1
            open += 1
            tap()
            filled = open == windows ? 100 : Double(100 * open / windows)
        } else if isHard && hit == 0 {
            fall()
        }
    }

    override func tick(_ dt: Double) { live(CGFloat(dt)) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        clicked = max(0, clicked - dt / 0.7)
        grown = min(1, grown + dt * 6)
        if isWon { wonFor += dt }
        if isHard && open == MouseArrow.sly { slipAway(dt) }
        if hit > 0 {
            hit -= dt / 0.18
            if hit <= 0 {
                hit = 0
                if open < windows { (key, grown) = (MouseArrow.places[open], 0.2) }
            }
        }
        front.redraw()
    }

    /// Pointed at, it looks at the arrow, then goes elsewhere; once.
    private func slipAway(_ dt: CGFloat) {
        if seen < 0 && tip.distance(to: key) < 90 { seen = 0 }
        guard seen >= 0, seen <= 1 else { return }
        seen += dt / 0.35
        if seen > 0.5 { key.x = MouseArrow.places[MouseArrow.sly].x + 190 * min(1, (seen - 0.5) * 2) }
    }

    private func paint(_ crayon: Crayon) {
        let way: CGFloat = hard(1, -1), pressed = max(0, clicked * 3 - 2)
        if wonFor > 0 { crayon.cascade(key.x, key.y, wonFor) } else { crayon.dialog(key.x, key.y, grown, hit, isOver, isHard && open == MouseArrow.sly ? min(1, seen + 1.1) : 0) }
        crayon.deskMouse(190 + tip.x * 0.25 * way, 202 + tip.y * 0.05 * way, H - barY, pressed, isHard)
        if clicked > 0 { crayon.ripple(wave.x, wave.y, clicked) }
        crayon.arrow(tip.x, tip.y, pressed)
    }
}
