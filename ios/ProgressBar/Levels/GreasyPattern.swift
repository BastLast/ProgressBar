import UIKit

/// An unlock pattern, and the greasy trace left on the glass by who drew it before. As on a real screen, it is only
/// seen when the light catches it: the phone has to be tilted a little, any way, from how it was held when the level
/// opened. Where nothing can be felt, as on a Mac, the light passes by itself. Their fries are still there.
///
/// HARDCORE: eight points, and the mark is wiped off for good once it has been seen for four seconds. A wrong pattern is a
/// fall.
final class GreasyPattern: Level {
    /// Each point next to the one before, so that no finger brushes another on its way.
    private static let patterns = [
        [0, 1, 2, 4, 6, 7], [2, 1, 0, 3, 4, 5], [0, 4, 8, 7, 6, 3], [6, 3, 0, 1, 4, 8], [1, 3, 4, 5, 7, 6],
        [2, 5, 4, 3, 6, 7], [3, 0, 4, 8, 5, 2], [7, 4, 1, 0, 3, 6], [5, 2, 4, 6, 3, 0], [0, 3, 4, 1, 2, 5]
    ]
    /// Eight points each, for the HARDCORE mode, and how long their mark lasts under the light, in seconds.
    private static let longer = [
        [2, 1, 0, 3, 4, 5, 8, 7], [6, 3, 0, 1, 2, 5, 8, 7], [0, 4, 1, 2, 5, 8, 7, 6], [2, 5, 8, 7, 4, 1, 0, 3], [8, 5, 2, 1, 4, 7, 6, 3], [0, 1, 2, 5, 4, 3, 6, 7]
    ]
    private static let memory = 4.0
    override var fuse: Double { 50 }
    private var seen = 0.0, age: CGFloat = 0, jump: CGFloat = 0, table: Picture!, phone: Picture!
    /// For the tests, which cannot see the trace.
    private(set) lazy var pattern = hard(GreasyPattern.patterns, GreasyPattern.longer).randomElement()!
    private lazy var smear = Smear(paint, pattern.map(spot))
    private let grid = UIView(), mine = Shape()
    private var dots: [UIView] = [], drawn: [Int] = [], last: CGPoint?, isOpen = false
    /// Where the sky is for the phone, then where it was when the level opened, and the seconds since then.
    private var sky: SIMD3<Double>?, start: SIMD3<Double>?, awake = 0.0
    /// How far the phone is tilted from there, in degrees.
    private var tilt = 0.0
    /// How much of the light the mark sends back, from 0 to 1.
    var gleam: Double { smear.gleam }
    private var gap: CGFloat { min(130, H * 0.2625) }

    func spot(_ index: Int) -> CGPoint {
        CGPoint(x: W / 2 - 20 + CGFloat(index % 3 - 1) * gap, y: H * 0.45 + CGFloat(index / 3 - 1) * gap)
    }

    override func build() {
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        bar.center.y = H * 0.9
        let middle = spot(4), x = middle.x - W / 2, y = middle.y - barY, half = gap + 46, floor = H * 0.9 - 20 - barY
        let fries = min(x + half + 96, W / 2 - 62)
        table = Picture(self, CGRect(x: fries - 150, y: floor - 170, width: 300, height: 180), behind: true) { [unowned self] in
            let crayon = Crayon(on: $0, time: self.age)
            crayon.crumbs(fries, floor)
            crayon.fries(fries, floor, self.jump, self.isOpen ? 1 : 0)
        }
        phone = Picture(self, CGRect(x: x - half - 16, y: y - half - 12, width: half * 2 + 34, height: half * 2 + 24), behind: true) { [unowned self] in
            Crayon(on: $0, time: self.age).lockedPhone(x, y, half, half, self.isOpen ? 1 : 0)
        }
        add(smear.sized(W, H), W / 2, H / 2)
        mine.shape.fillColor = nil
        mine.shape.strokeColor = paint.fill.cgColor
        mine.shape.lineWidth = 8
        add(mine, 0, 0)
        grid.isUserInteractionEnabled = false
        add(grid, 0, 0)
        for index in 0..<9 {
            let dot = UIView().sized(18, 18)
            dot.backgroundColor = paint.ink
            dot.layer.cornerRadius = 9
            grid.addSubview(dot)
            dots.append(dot.at(spot(index).x, spot(index).y))
        }
    }

    override var usesMotion: Bool { true }

    override func moved(_ motion: Motion, _ dt: Double) { sky = motion.held }

    /// Held another way, perhaps, after a pause.
    override func woke(after nap: TimeInterval) { sky = nil; start = nil; awake = 0 }

    override func tick(_ dt: Double) {
        awake += dt
        if let sky {
            // It is given an instant to be held still
            let held = awake > 0.4 ? start ?? sky : sky
            start = held
            let cosine = (sky * held).sum() / max(0.001, ((sky * sky).sum() * (held * held).sum()).squareRoot())
            tilt += (acos(cosine.clamped(-1, 1)) * 180 / .pi - tilt) * min(1, dt * 12)
        } else {
            tilt = (awake.truncatingRemainder(dividingBy: 5) - 2) * 18
        }
        smear.wiped = hard(0, 1 - ((GreasyPattern.memory - seen) * 1.5).clamped(0, 1))
        smear.tilt = tilt
        if smear.gleam > 0.05 || seen > GreasyPattern.memory - 1 { seen += dt }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        jump = max(0, jump - dt * 2.5)
        table.redraw()
    }

    private func join(_ path: UIBezierPath, _ points: [CGPoint]) {
        for (index, point) in points.enumerated() { if index == 0 { path.move(to: point) } else { path.addLine(to: point) } }
    }

    override func down(_ p: CGPoint) {
        guard !isOpen else { return }
        drawn = []
        last = p
        reach(p)
        draw(p)
    }

    override func move(_ p: CGPoint) {
        guard let from = last, !isOpen else { return }
        // A fast finger skips over points between two moves
        let steps = max(1, Int(p.distance(to: from) / 10))
        for step in 1...steps { let share = CGFloat(step) / CGFloat(steps); reach(CGPoint(x: from.x + (p.x - from.x) * share, y: from.y + (p.y - from.y) * share)) }
        last = p
        draw(p)
    }

    override func up(_ p: CGPoint) {
        guard last != nil, !isOpen else { return }
        last = nil
        if drawn == pattern || drawn == pattern.reversed() {
            isOpen = true
            phone.redraw()
            draw(nil)
            tap(.medium)
            Sounds.shared.play(.click)
            drawn.forEach { dots[$0].beat(1.9, 0.3) }
            after(0.35) { [unowned self] in self.filled = 100 }
            return
        }
        if drawn.count > 1 {
            jump = 1
            if isHard { fall() } else { shake(grid) }
        }
        drawn.forEach(rest)
        drawn = []
        draw(nil)
    }

    private func reach(_ p: CGPoint) {
        guard let index = (0..<9).first(where: { spot($0).distance(to: p) < gap * 0.31 }), !drawn.contains(index) else { return }
        drawn.append(index)
        tap()
        UIView.animate(withDuration: 0.12) { self.dots[index].transform = .init(scaleX: 1.6, y: 1.6) }
    }

    private func rest(_ index: Int) { UIView.animate(withDuration: 0.2) { self.dots[index].transform = .identity } }

    private func draw(_ finger: CGPoint?) {
        mine.draw { path in
            guard !self.drawn.isEmpty else { return }
            self.join(path, self.drawn.map(self.spot) + (finger.map { [$0] } ?? []))
        }
    }
}
