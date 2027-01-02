import UIKit

/// The long piece everyone waits for: stood up and dropped in the only empty column, it completes four rows at once. It is
/// the lift of a house, and hangs from a crane that is the bar: see `CraneSite`.
///
/// In the hard version it turns by itself, and there are two of them. Put down anywhere else, it breaks.
final class LongBrick: Level {
    private enum State { case hovering, falling, down }
    /// The empty column, and in the hard version how many were filled and seconds before the piece turns.
    private(set) var gap = 7
    private var houses = 0, turning = LongBrick.turns
    private static let turns = 1.1
    var isReady: Bool { state == .hovering && isUp && turning > LongBrick.turns * 0.8 }
    override var fuse: Double { 25 }
    /// Seconds from one floor to the next.
    private static let floors = 0.28
    private let piece = Grip()
    private lazy var site = CraneSite(self, behind: true)
    private var side: CGFloat = 32, state = State.hovering, isUp = false
    private var x: CGFloat = 0, y: CGFloat = 0, goal = CGPoint.zero, start = CGPoint.zero
    private var angle: CGFloat = 0, spin: CGFloat = 0, squash: CGFloat = 0, spring: CGFloat = 0, speed: CGFloat = 0
    private var cleared: Double?, rows = 0

    private var left: CGFloat { W / 2 - side * 5 }
    private var ground: CGFloat { barY + side * 5.56 }
    private var top: CGFloat { ground - side * 4 }
    private var above: CGFloat { barY - side * 1.375 }
    /// The middle of the empty column.
    var well: CGFloat { left + (CGFloat(gap) + 0.5) * side }
    /// Where the piece would stop if it was let go.
    private var rest: CGFloat { isUp ? (goal.x == well ? ground : top) - side * 2 : top - side / 2 }

    override func build() {
        side = (H * 0.08).clamped(32, 42)
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        if isHard { gap = .random(in: 1...8) }
        site.side = side
        site.left = left - W / 2
        site.floor = ground - barY
        site.arm = -side * 4.3
        bar.center.y = barY + site.arm
        piece.sized(side * 4 + 24, 68).named("piece")
        piece.isAccessibilityElement = true
        piece.accessibilityValue = bar.accessibilityValue
        goal = CGPoint(x: column(W / 2), y: above)
        x = goal.x
        y = goal.y
        add(piece, x, y)
        piece.onStart = { [unowned self] _ in self.start = self.goal; self.hand = nil }
        piece.onMove = { [unowned self] centre, _ in self.carry(to: centre) }
        piece.onEnd = { [unowned self] centre, _, moved in
            guard self.state == .hovering else { return }
            // A finger that trembles still only touches
            if !moved || centre.distance(to: self.start) < 12 { if !self.isHard { self.turn() } } else { self.drop() }
        }
    }

    /// The middle of the columns that the piece would take there.
    private func column(_ x: CGFloat) -> CGFloat {
        let half: CGFloat = isUp ? 0.5 : 2
        return left + (((x - left) / side - half).rounded().clamped(0, isUp ? 9 : 6) + half) * side
    }

    /// Where the finger carries it, before any column is chosen.
    private var hand: CGPoint?

    private func turn() {
        isUp.toggle()
        // Between two columns, always the one on the right
        // Held, it stays under the finger, and not on the column beside it
        if let hand, piece.isHeld {
            goal = CGPoint(x: column(hand.x), y: min(hand.y, above + 12))
        } else {
            goal = CGPoint(x: column(goal.x + 1), y: above)
        }
        Sounds.shared.play(.press)
        tap(.medium)
    }

    private func carry(to centre: CGPoint) {
        guard state == .hovering else { return }
        hand = centre
        // Once its foot is under the roof it stays there, until it is lifted out
        let isIn = isUp && goal.x == well && goal.y > top - side * 2
        let new = isIn ? well : column(centre.x), deepest = isUp && new == well ? ground - side * 2 : isUp ? above + 12 : top - side / 2
        if new != goal.x { tap(.light) }
        goal = CGPoint(x: new, y: centre.y.clamped(above - 20, deepest))
    }

    private func drop() {
        state = .falling
        x = goal.x
        angle = isUp ? -.pi / 2 : 0
        spin = 0
        speed = 300
    }

    override func down(_ p: CGPoint) { if state == .hovering { spin -= 4 } }

    override func tick(_ dt: Double) {
        if let cleared { clear(time - cleared); show(dt); return }
        if isHard && state == .hovering {
            turning -= dt
            if turning < 0 { turning = LongBrick.turns; turn() }
        }
        for _ in 0..<3 {
            let step = CGFloat(dt / 3)
            switch state {
            case .hovering:
                x += (goal.x - x) * min(1, step * 32)
                y += (goal.y - y) * min(1, step * 26)
                spin += ((isUp ? -.pi / 2 : 0) - angle) * 620 * step - spin * 28 * step
                angle += spin * step
            case .falling:
                speed += 5200 * step
                y += speed * step
                if y >= rest { y = rest; land() }
            case .down: break
            }
            spring += -squash * 1100 * step - spring * 24 * step
            squash += spring * step
        }
        piece.center = CGPoint(x: x, y: y)
        piece.transform = CGAffineTransform(rotationAngle: angle)
        show(dt)
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { show(dt) } }

    private func show(_ dt: Double) {
        site.gap = gap
        site.x = x - W / 2
        site.y = y - barY
        site.up = -angle / (.pi / 2)
        site.squash = squash
        site.isHung = state == .hovering
        site.landing = piece.isHeld && state == .hovering ? rest - barY : -1
        site.isLandingUp = isUp
        site.haste = isHard ? CGFloat(1 - turning / LongBrick.turns) : 0
        site.step(dt)
    }

    private func land() {
        state = .down
        Sounds.shared.play(.knock)
        guard isUp && x == well else {
            if isHard { fall(); return }
            spring = 6
            shake(piece)
            after(0.5) { [unowned self] in
                self.goal = CGPoint(x: self.column(self.x), y: self.above)
                self.state = .hovering
            }
            return
        }
        tap(.heavy)
        cleared = time
        piece.isUserInteractionEnabled = false
    }

    /// The lift goes up, and each floor lights up as it gets there.
    private func clear(_ since: Double) {
        site.lit = CGFloat(min(4.4, since / LongBrick.floors))
        let arrived = min(4, Int(since / LongBrick.floors + 0.5))
        if arrived > rows {
            rows = arrived
            tap(.medium)
            number.beat(1.08, 0.14)
            filled = Double(houses * 4 + rows) * hard(25, 12.5)
        }
        if isHard && since > LongBrick.floors * 4.5 && houses == 0 { rebuild() }
    }

    /// Another house, with its empty column elsewhere.
    private func rebuild() {
        houses += 1
        rows = 0
        cleared = nil
        site.lit = 0
        gap = (gap + .random(in: 2...6)) % 8 + 1
        isUp = false
        angle = 0
        spin = 0
        turning = LongBrick.turns
        goal = CGPoint(x: column(W / 2), y: above)
        x = goal.x
        y = goal.y
        piece.isUserInteractionEnabled = true
        state = .hovering
    }
}
