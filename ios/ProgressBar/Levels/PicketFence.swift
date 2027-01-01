import UIKit

/// The bar is behind a fence, and is seen by its gaps alone, as in those pictures that move under a grid: slid along,
/// the fence makes it flow and fill. The right way fills it, the other one empties it, too far empties it again; held
/// full for an instant, the fence comes down.
///
/// HARDCORE: nobody knows how far that is any more, it has to be exact and held longer, and sliding well past it is a
/// fall.
final class PicketFence: Level {
    /// How far the fence goes to fill the bar, and how far it can go either way.
    static let full: CGFloat = 240, range: ClosedRange<CGFloat> = -52...390
    /// How full the bar looks at first, and how far from full the fence may be for it to look so.
    private static let start: CGFloat = 0.16, ease: CGFloat = 15
    /// The fence is heavy: a finger in a hurry leaves it behind, and its gaps never flicker.
    private static let fastest: CGFloat = 460
    private lazy var holding = hard(0.6, 1.5)
    /// How far the fence goes this time, and how far from there it may be.
    private lazy var full: CGFloat = hard(PicketFence.full, .random(in: 150...320))
    private lazy var ease: CGFloat = hard(PicketFence.ease, 9)
    private static let past: CGFloat = 60
    override var fuse: Double { 35 }
    /// How long the front of the water is, and how far apart its waves are.
    private static let front: CGFloat = 170, wave: CGFloat = 186

    private let thick: CGFloat = 50
    /// Lower than usual, for the fence not to touch the number.
    private var line: CGFloat { barY + 14 }
    private var gap: CGFloat = 6, pitch: CGFloat = 28, pixel: CGFloat = 0.5
    private let fence = Fence(), tank = UIView(), back = Shape(), water = Shape()
    /// Where the middle of the fence is when it has not been moved, and its first gap.
    private var home = CGPoint.zero, first: CGFloat = 0
    /// How far the fence is, and where it is going.
    private var shift: CGFloat = 0, goal: CGFloat = 0
    private var held = 0.0, rested = 0.0
    private(set) var isOpen = false

    override var overflow: CGRect { CGRect(x: barLeft, y: line - thick / 2, width: barWidth, height: thick) }

    override func build() {
        bar.isHidden = true
        // Whole pixels: every gap is as wide and as sharp as the others
        pixel = 1 / max(1, (window?.screen.scale ?? 2) * zoom)
        gap = (6 / pixel).rounded() * pixel
        pitch = (28 / pixel).rounded() * pixel

        tank.frame = overflow
        tank.backgroundColor = paint.track
        tank.layer.cornerRadius = 8
        tank.clipsToBounds = true
        tank.isUserInteractionEnabled = false
        addSubview(tank)
        back.shape.fillColor = paint.fill.over(paint.track, 0.42).cgColor
        water.shape.fillColor = paint.fill.cgColor
        tank.addSubview(back)
        tank.addSubview(water)

        // What it slides on
        let top = line - thick / 2 - 17, high = 17 + thick + (H - line - thick / 2) * 0.72
        let rail = UIView(frame: CGRect(x: 0, y: top + high, width: W, height: 4))
        rail.backgroundColor = paint.ink.over(paint.ground, 0.6)
        rail.isUserInteractionEnabled = false
        addSubview(rail)

        // Wide enough to be slid without showing an end
        let before = Int((PicketFence.range.upperBound + 20) / pitch) + 1, boards = before + Int((W - PicketFence.range.lowerBound + 20) / pitch) + 2
        first = -CGFloat(before) * pitch
        fence.build(boards, pitch: pitch, gap: gap, high: high, laths: [17 + thick + 20, high - 46], paint)
        home = CGPoint(x: first + fence.bounds.width / 2, y: top + high / 2)
        add(fence, home.x, home.y).named("fence")
        fence.accessibilityLabel = text("slider")
        head(for: 0)
        fence.onStart = { [unowned self] _ in
            // Taken where it is, swaying or not
            self.goal = self.shift
            self.rested = 0
        }
        fence.onMove = { [unowned self] centre, _ in self.head(for: centre.x - self.home.x) }
        fence.onEnd = { [unowned self] _, _, hasMoved in
            if !hasMoved { self.fence.shakeSideways(5) }
            // Let go of almost there, it settles
            if abs(self.goal - self.full) < self.ease * 1.7 { self.goal = self.full }
        }
        fence.onStep = { [unowned self] way in
            let next = self.goal + way * self.full / 10, isPassing = (self.goal - self.full) * (next - self.full) < 0
            self.rested = 0
            self.head(for: isPassing || abs(next - self.full) < 1 ? self.full : next)
        }
        lay()
    }

    private func head(for x: CGFloat) {
        guard !isOpen else { return }
        let to = x.clamped(PicketFence.range.lowerBound, PicketFence.range.upperBound)
        if to != x && to != goal { tap() }
        goal = to
        fence.accessibilityValue = "\(Int((level(goal) * 100).rounded())) %"
    }

    /// How full the bar is, from 0 to 1, with the fence there.
    private func level(_ shift: CGFloat) -> CGFloat {
        let slope = (1 - PicketFence.start) / (full - ease), away = abs(shift - full)
        return (1 - max(0, away - ease) * slope).clamped(0, 1)
    }

    /// How high the water is drawn at this place of the bar, from 0 to 1, with the fence there.
    private func height(_ x: CGFloat, _ shift: CGFloat, _ isBehind: Bool) -> CGFloat {
        let level = level(shift), edge = level * (barWidth + PicketFence.front)
        let share = ((edge - x) / PicketFence.front).clamped(0, 1), body = share * share * (3 - 2 * share)
        // One wave goes by every two boards; they die down in a bar that is full
        let swell = min(1, (1 - level) * 5), turn = (x / PicketFence.wave - shift / pitch / 2) * 2 * .pi
        let ripple = isBehind ? sin(turn + 2.4) * 0.13 + 0.05 : sin(turn) * 0.15 - 0.13
        return (body * (1 + ripple * swell)).clamped(0, 1)
    }

    override func tick(_ dt: Double) {
        guard !isOpen else { return }
        let step = PicketFence.fastest * CGFloat(dt)
        shift += (goal - shift).clamped(-step, step)
        rested = fence.isHeld ? 0 : rested + dt
        let isFull = abs(shift - full) <= ease
        // Sways by itself: enough for the bar to shimmer
        if !fence.isHeld && !isFull && rested > 0.6 && abs(goal - shift) < 9 {
            let calm = CGFloat(min(1, (rested - 0.6) / 1.2)), rest = goal + CGFloat(sin((rested - 0.6) * 1.9)) * 7 * calm
            shift = rest
        }
        held = isFull ? held + dt : max(0, held - dt)
        lay()
        // The last hundredth is for the fence to come down
        filled = min(99, Double(level(abs(goal - shift) < 9 && !fence.isHeld ? goal : shift) * 100))
        if isHard && shift > full + PicketFence.past { fall(); return }
        if held > holding { open() }
    }

    private func lay() {
        let at = (shift / pixel).rounded() * pixel
        fence.center = CGPoint(x: home.x + at, y: home.y)
        for (shape, isBehind) in [(back, true), (water, false)] {
            shape.draw { path in
                var left = self.first + at - self.barLeft
                while left < self.barWidth {
                    if left > -self.gap { self.see(path, left, at, isBehind) }
                    left += self.pitch
                }
            }
        }
    }

    /// What is seen by one gap: the boards hide the rest, which is not drawn.
    private func see(_ path: UIBezierPath, _ left: CGFloat, _ at: CGFloat, _ isBehind: Bool) {
        path.move(to: CGPoint(x: left, y: thick))
        for part in 0...3 {
            let across = gap * CGFloat(part) / 3
            path.addLine(to: CGPoint(x: left + across, y: thick * (1 - height(left + across, at, isBehind))))
        }
        path.addLine(to: CGPoint(x: left + gap, y: thick))
        path.close()
    }

    private func open() {
        isOpen = true
        tank.backgroundColor = paint.fill
        fence.isUserInteractionEnabled = false
        tap(.medium)
        Sounds.shared.play(.knock)
        let seconds = fence.fall(from: -fence.frame.minX, wide: W, by: H)
        for beat in 1...4 { after(seconds * Double(beat) / 6) { [unowned self] in self.tap(); Sounds.shared.play(.knock, share: 0.5) } }
        after(seconds) { [unowned self] in
            self.fence.isHidden = true
            self.filled = 100
        }
    }
}

/// Boards side by side, held by two laths. It is taken anywhere.
private final class Fence: Grip {
    /// For who moves it without seeing it: a step to the right, or to the left.
    var onStep: ((CGFloat) -> Void)?
    private var boards: [UIView] = [], laths: [UIView] = []

    func build(_ count: Int, pitch: CGFloat, gap: CGFloat, high: CGFloat, laths heights: [CGFloat], _ paint: Paint) {
        let wide = pitch - gap, shades = [0.3, 0.26, 0.33, 0.28, 0.31, 0.25, 0.29] as [CGFloat]
        sized(CGFloat(count) * pitch, high)
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        for index in 0..<count {
            let board = UIView(frame: CGRect(x: CGFloat(index) * pitch + gap, y: 0, width: wide, height: high))
            board.isUserInteractionEnabled = false
            let wood = Shape(fill: paint.ink.over(paint.ground, shades[index % shades.count]))
            let shade = Shape(fill: paint.ground.withAlphaComponent(0.3)), grain = Shape(stroke: paint.ground.withAlphaComponent(0.4), width: 1.5)
            wood.draw { self.outline($0, 0, wide, high) }
            // The side away from the light
            shade.draw { path in
                path.move(to: CGPoint(x: wide - 4, y: 5))
                path.addLine(to: CGPoint(x: wide, y: 11))
                path.addLine(to: CGPoint(x: wide, y: high))
                path.addLine(to: CGPoint(x: wide - 4, y: high))
                path.close()
            }
            grain.draw { self.grain($0, index, wide, high, heights) }
            [wood, shade, grain].forEach(board.addSubview)
            addSubview(board)
            boards.append(board)
        }
        for y in heights {
            let lath = UIView(frame: CGRect(x: 0, y: y, width: bounds.width, height: 15))
            lath.backgroundColor = paint.ink.over(paint.ground, 0.42)
            lath.isUserInteractionEnabled = false
            let nails = Shape(fill: paint.ground.withAlphaComponent(0.75))
            nails.draw { path in
                for index in 0..<count {
                    path.append(UIBezierPath(ovalIn: CGRect(x: CGFloat(index) * pitch + gap + wide / 2 - 2, y: 5.5, width: 4, height: 4)))
                }
            }
            lath.addSubview(nails)
            addSubview(lath)
            laths.append(lath)
        }
    }

    private func outline(_ path: UIBezierPath, _ x: CGFloat, _ wide: CGFloat, _ high: CGFloat) {
        path.move(to: CGPoint(x: x, y: high))
        path.addLine(to: CGPoint(x: x, y: 11))
        path.addLine(to: CGPoint(x: x + wide / 2 - 3, y: 1))
        path.addQuadCurve(to: CGPoint(x: x + wide / 2 + 3, y: 1), controlPoint: CGPoint(x: x + wide / 2, y: -1))
        path.addLine(to: CGPoint(x: x + wide, y: 11))
        path.addLine(to: CGPoint(x: x + wide, y: high))
        path.close()
    }

    /// A few veins, and a knot here and there: never twice the same side by side.
    private func grain(_ path: UIBezierPath, _ index: Int, _ wide: CGFloat, _ high: CGFloat, _ laths: [CGFloat]) {
        let seed = index * 5 % 7, x = 5 + CGFloat(seed) * 1.2, top = 24 + CGFloat(seed) * 5
        path.move(to: CGPoint(x: x, y: top))
        path.addLine(to: CGPoint(x: x, y: top + 26))
        let middle = (laths[0] + 15 + laths[1]) / 2, y = middle + CGFloat(seed - 3) * 3
        if index % 5 == 1 {
            path.move(to: CGPoint(x: wide / 2 + 1.5, y: y))
            path.addEllipse(CGRect(x: wide / 2 - 5, y: y - 5, width: 7, height: 10))
            path.addEllipse(CGRect(x: wide / 2 - 2.1, y: y - 1.2, width: 1.2, height: 2.4))
        } else {
            path.move(to: CGPoint(x: wide - x - 3, y: y - 12))
            path.addLine(to: CGPoint(x: wide - x - 3, y: y + 10))
        }
    }

    /// The laths let go, then the boards fall one by one. Tells how long it lasts.
    func fall(from left: CGFloat, wide: CGFloat, by high: CGFloat) -> Double {
        let each = 0.42, spread = 0.42
        for (index, lath) in laths.enumerated() {
            UIView.animate(withDuration: 0.4, delay: Double(1 - index) * 0.07, options: .curveEaseIn) {
                lath.transform = CGAffineTransform(translationX: 0, y: high).rotated(by: index == 0 ? 0.08 : -0.06)
            }
        }
        for (index, board) in boards.enumerated() {
            let along = ((board.frame.midX - left) / wide).clamped(0, 1), lean = (CGFloat(index * 5 % 7) - 3) * 0.09
            UIView.animate(withDuration: each, delay: 0.1 + Double(along) * spread, options: .curveEaseIn) {
                board.transform = CGAffineTransform(translationX: 0, y: high + 60).rotated(by: lean == 0 ? 0.12 : lean)
            }
        }
        return 0.1 + spread + each
    }

    override func accessibilityIncrement() { onStep?(1) }
    override func accessibilityDecrement() { onStep?(-1) }
    /// Only what is seen of it.
    override var accessibilityFrame: CGRect {
        get { superview.map { UIAccessibility.convertToScreenCoordinates(frame.intersection($0.bounds), in: $0) } ?? .zero }
        set {}
    }
}
