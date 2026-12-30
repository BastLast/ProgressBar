import CoreText
import UIKit

/// The bar is the piece that the bricks were waiting for.
final class LongBrick: Level {
    private enum State { case hovering, falling, down }
    private static let gap = 7
    /// Seconds the full rows light up, then between two rows, between two bricks, and in the air.
    private static let flash = 0.22, betweenRows = 0.17, betweenBricks = 0.012, flight = 0.28
    private let piece = Grip(), landing = Shape()
    /// By rows from the top. Those of the empty column only show once the piece is there.
    private var bricks: [[UIView]] = []
    private var side: CGFloat = 32, state = State.hovering, isUp = false
    private var x: CGFloat = 0, y: CGFloat = 0, goal = CGPoint.zero, start = CGPoint.zero
    private var angle: CGFloat = 0, spin: CGFloat = 0, squash: CGFloat = 0, spring: CGFloat = 0, speed: CGFloat = 0
    private var cleared: Double?, rows = 0

    private var left: CGFloat { W / 2 - side * 5 }
    private var ground: CGFloat { barY + side * 5.56 }
    private var top: CGFloat { ground - side * 4 }
    private var above: CGFloat { barY - side * 1.375 }
    /// The middle of the empty column.
    var well: CGFloat { left + (CGFloat(LongBrick.gap) + 0.5) * side }
    /// Where the piece would stop if it was let go.
    private var rest: CGFloat { isUp ? (goal.x == well ? ground : top) - side * 2 : top - side / 2 }

    override func build() {
        side = (H * 0.08).clamped(32, 42)
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        // The piece is the bar: that of every level only comes back to be filled
        bar.alpha = 0
        let walls = Shape(stroke: paint.ink.over(paint.ground, 0.45), width: 4)
        walls.draw { path in
            path.move(to: CGPoint(x: self.left - 5, y: self.top - 34))
            path.addLine(to: CGPoint(x: self.left - 5, y: self.ground + 5))
            path.addLine(to: CGPoint(x: self.left + self.side * 10 + 5, y: self.ground + 5))
            path.addLine(to: CGPoint(x: self.left + self.side * 10 + 5, y: self.top - 34))
        }
        addSubview(walls)
        bricks = (0..<4).map { row in
            (0..<10).map { column in
                let brick = UIView().sized(side - 3, side - 3), home = home(row, column)
                brick.isUserInteractionEnabled = false
                brick.isHidden = column == LongBrick.gap
                brick.backgroundColor = paint.ink.over(paint.ground, 0.38)
                brick.layer.cornerRadius = 5
                return add(brick, home.x, home.y)
            }
        }
        landing.shape.fillColor = nil
        landing.shape.strokeColor = paint.ink.over(paint.ground, 0.8).cgColor
        landing.shape.lineWidth = 2.5
        landing.shape.lineDashPattern = [7, 7]
        add(landing, 0, 0)
        piece.sized(side * 4 + 24, 68).named("piece")
        piece.isAccessibilityElement = true
        piece.accessibilityValue = bar.accessibilityValue
        // Edged with the ground, to stand out from the bricks where both have one colour
        for (color, edge) in [(paint.ground, 1.5), (paint.fill, -1.5)] as [(UIColor, CGFloat)] {
            let block = UIView().sized(side * 4 + edge * 2, side + edge * 2)
            block.backgroundColor = color
            block.layer.cornerRadius = block.bounds.height / 2
            block.isUserInteractionEnabled = false
            piece.addSubview(block)
            block.at(piece.bounds.midX, piece.bounds.midY)
        }
        goal = CGPoint(x: column(W / 2), y: above)
        x = goal.x
        y = goal.y
        add(piece, x, y)
        piece.onStart = { [unowned self] _ in self.start = self.goal }
        piece.onMove = { [unowned self] centre, _ in self.carry(to: centre) }
        piece.onEnd = { [unowned self] centre, _, moved in
            guard self.state == .hovering else { return }
            // A finger that trembles still only touches
            if !moved || centre.distance(to: self.start) < 12 { self.turn() } else { self.drop() }
        }
    }

    private func home(_ row: Int, _ column: Int) -> CGPoint { CGPoint(x: left + (CGFloat(column) + 0.5) * side, y: top + (CGFloat(row) + 0.5) * side) }

    /// The middle of the columns that the piece would take there.
    private func column(_ x: CGFloat) -> CGFloat {
        let half: CGFloat = isUp ? 0.5 : 2
        return left + (((x - left) / side - half).rounded().clamped(0, isUp ? 9 : 6) + half) * side
    }

    private func turn() {
        isUp.toggle()
        // Between two columns, always the one on the right
        goal = CGPoint(x: column(goal.x + 1), y: above)
        Sounds.shared.play(.press)
        tap(.medium)
    }

    private func carry(to centre: CGPoint) {
        guard state == .hovering else { return }
        // Once in the column it stays there, until it is lifted out
        let isIn = isUp && goal.x == well && goal.y > above + 20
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
        if let cleared { clear(time - cleared); return }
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
        // Lying, it lifts one end now and then, as if to stand up
        let lift = state == .hovering && !isUp && !piece.isHeld ? pow(CGFloat(max(0, sin(time * 1.7))), 6) * -0.22 : 0
        let bob = state == .hovering && !piece.isHeld ? CGFloat(sin(time * 2.6)) * 3 : 0
        piece.center = CGPoint(x: x, y: y + bob + squash * side * (isUp ? 2 : 0.5))
        piece.transform = CGAffineTransform(rotationAngle: angle + lift).concatenating(.init(scaleX: 1 + squash * 0.5, y: 1 - squash))
        showLanding()
    }

    private func showLanding() {
        landing.isHidden = !piece.isHeld || state != .hovering
        guard !landing.isHidden else { return }
        let half = CGSize(width: side * (isUp ? 0.5 : 2) - 3, height: side * (isUp ? 2 : 0.5) - 3)
        landing.shape.lineDashPhase = -CGFloat(time * 20)
        landing.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: self.goal.x - half.width, y: self.rest - half.height, width: half.width * 2, height: half.height * 2), cornerRadius: 8)) }
    }

    private func land() {
        state = .down
        Sounds.shared.play(.knock)
        guard isUp && x == well else {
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
        // It breaks into the bricks that were missing
        piece.isHidden = true
        landing.isHidden = true
        for brick in bricks.joined() { brick.isHidden = false; brick.backgroundColor = paint.fill }
        UIView.animate(withDuration: 0.2) { self.bar.alpha = 1 }
    }

    /// The full rows light up together, then leave for the bar from the top, the nearest to its start first.
    private func clear(_ since: Double) {
        let swell = 1 + 0.14 * CGFloat(sin(min(1, since / LongBrick.flash) * .pi))
        for (row, line) in bricks.enumerated() {
            for (column, brick) in line.enumerated() {
                let begun = LongBrick.flash + Double(row) * LongBrick.betweenRows + Double(column) * LongBrick.betweenBricks
                let share = CGFloat(max(0, (since - begun) / LongBrick.flight)), way = share * share, from = home(row, column)
                let end = barLeft + barWidth * (CGFloat(row) + (CGFloat(column) + 0.5) / 10) / 4
                brick.isHidden = share >= 1
                brick.center = CGPoint(x: from.x + (end - from.x) * way, y: from.y + (barY - from.y) * way)
                brick.transform = CGAffineTransform(scaleX: swell, y: swell).scaledBy(x: 1 - way * 0.55, y: 1 - way * 0.55)
            }
        }
        let arrived = bricks.filter { $0.allSatisfy(\.isHidden) }.count
        guard arrived > rows else { return }
        rows = arrived
        tap(.medium)
        number.beat(1.08, 0.14)
        filled = Double(rows) * 25
    }
}
