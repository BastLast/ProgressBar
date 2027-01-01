import UIKit

/// A tube of toothpaste, its cap still on: nothing comes out until it is pulled away, or unscrewed with two taps. Then
/// there are those who squeeze the tube in its middle, and those who begin at the end. A tooth waits for it, and holds out
/// its brush.
///
/// HARDCORE: once the tube is empty, its cap has to be put back before all goes back in. Squeezed from its middle, or
/// taken back, it is a fall.
final class Toothpaste: Level {
    private let tube = Shape(), paste = Shape(), worm = Shape(), stripe = Shape(), ends = Shape()
    private let drawing = UIView()
    private static let parts = 36
    override var fuse: Double { 35 }
    /// How long the paste takes to go back in, in the HARDCORE mode, and whether only the cap is missing.
    private static let back: CGFloat = 5
    private(set) var isToClose = false
    private var bath: Picture!, sulk: CGFloat = 0, cheered = 0.0
    /// Where the neck is, for the tests.
    var neck: CGPoint { CGPoint(x: left + long + 31, y: y) }
    private var swell = [CGFloat](repeating: 1, count: parts)
    /// Where the finger landed along the tube and how far it went, from 0 to 1, and how much is out.
    private var from: CGFloat?, reached: CGFloat = 0, out: CGFloat = 0, isEmpty = false
    /// On the neck, then in the hand or falling, then on the floor.
    private enum Stopper { case on, off, down }
    private var cap = Stopper.on
    private let lid = UIView(), ridges = Shape(), grip = Grip()
    /// Where the middle of its open side is, seen from its place on the neck, how it leans, and how fast it falls.
    private var away = CGPoint.zero, lean: CGFloat = 0, plunge: CGFloat = 0
    /// How far it is unscrewed, one tap being enough to loosen it, and how hard the paste pushes on it, from 0 to 1.
    private var turn: CGFloat = 0, isLoose = false, push: CGFloat = 0
    private var taken = CGPoint.zero
    private var left: CGFloat { W * 0.131 }
    private var long: CGFloat { W * 0.56 }
    private var y: CGFloat { below + 12 }

    override func build() {
        drawing.isUserInteractionEnabled = false
        let reach = barWidth / 2, low = y - barY, end = left + long - W / 2
        _ = Picture(self, CGRect(x: -reach, y: -94, width: barWidth, height: 130), behind: true) { Crayon(on: $0, time: 0).bathroom(reach) }
        bath = Picture(self, CGRect(x: end + 60, y: low - 112, width: W / 2 - end - 60, height: 166), behind: true) { [unowned self] in
            let crayon = Crayon(on: $0, time: CGFloat(self.time + self.cheered))
            crayon.brush(end + 78, reach, low + 12)
            crayon.tooth(reach - 24, low - 46, self.out, self.sulk, self.isWon || self.isEmpty ? 1 : 0)
        }
        tube.shape.fillColor = paint.track.cgColor
        tube.shape.strokeColor = paint.ink.cgColor
        tube.shape.lineWidth = 4
        paste.shape.fillColor = paint.fill.cgColor
        ends.shape.fillColor = paint.mid.cgColor
        ends.shape.strokeColor = paint.ink.cgColor
        ends.shape.lineWidth = 4
        ends.draw { path in
            path.append(UIBezierPath(roundedRect: CGRect(x: self.left - 16, y: self.y - 54, width: 16, height: 108), cornerRadius: 3))
            path.append(UIBezierPath(roundedRect: CGRect(x: self.left + self.long, y: self.y - 20, width: 26, height: 40), cornerRadius: 4))
        }
        for (part, color, width) in [(worm, paint.fill, 30), (stripe, paint.onFill, 4)] as [(Shape, UIColor, CGFloat)] {
            part.shape.fillColor = nil
            part.shape.strokeColor = color.cgColor
            part.shape.lineWidth = width
        }
        for part in [worm, stripe, tube, paste, ends] { drawing.addSubview(part) }
        add(drawing, 0, 0)
        buildCap()
        tick(0)
    }

    /// Wide where it is open, with ridges all around. Its middle is that of its open side.
    private func buildCap() {
        let body = Shape(fill: paint.ink, stroke: paint.ink, width: 6), blank = Shape(stroke: paint.ground, width: 12)
        for part in [blank, body] {
            part.draw { path in
                path.move(to: CGPoint(x: 3, y: -35))
                for (x, y) in [(14, -35), (59, -27), (59, 27), (14, 35), (3, 35)] as [(CGFloat, CGFloat)] { path.addLine(to: CGPoint(x: x, y: y)) }
                path.close()
            }
        }
        ridges.shape.strokeColor = paint.ground.cgColor
        ridges.shape.lineWidth = 2.5
        for part in [blank, body, ridges] { lid.addSubview(part) }
        lid.isUserInteractionEnabled = false
        add(lid, 0, 0)
        grip.named("cap")
        add(grip.sized(106, 144), left + long + 49, y)
        grip.onStart = { [unowned self] in
            self.taken = $0
            if self.isToClose { self.cap = .off; self.plunge = 0 }
        }
        grip.onMove = { [unowned self] _, finger in self.pull(finger - self.taken) }
        grip.onEnd = { [unowned self] _, _, _ in
            if self.isToClose { self.close(); return }
            defer { self.grip.isUserInteractionEnabled = self.cap == .on }
            // Let go before it came off: a mere tap turns it, and the second one is enough
            guard self.cap == .on, hypot(self.away.x, self.away.y) <= 3 else { return }
            if self.isLoose { self.uncap() } else { Sounds.shared.play(.click); self.tap() }
            self.isLoose = true
        }
    }

    /// The cap holds a little, then comes with the finger.
    private func pull(_ by: CGPoint) {
        if isToClose { away = CGPoint(x: taken.x + by.x - neck.x, y: taken.y + by.y - neck.y); return }
        if cap == .on && max(by.x, abs(by.y)) > 30 { uncap() }
        away = cap == .on ? CGPoint(x: max(0, by.x) * 0.3, y: by.y * 0.1) : CGPoint(x: max(12, by.x), y: by.y)
    }

    /// The cap goes back on once it is near enough.
    private func close() {
        guard hypot(away.x, away.y) < 52 else { return }
        cap = .on
        away = .zero
        lean = 0
        Sounds.shared.play(.click)
        filled = 100
    }

    private func uncap() {
        cap = .off
        Sounds.shared.play(.click)
        tap()
    }

    /// Once off, it falls beside the tube and stands there on its open side.
    private func moveCap(_ dt: CGFloat) {
        turn += ((isLoose || cap != .on ? 1 : 0) - turn) * min(1, dt * 10)
        if cap == .on && !grip.isHeld {
            away.x -= away.x * min(1, dt * 12)
            away.y -= away.y * min(1, dt * 12)
        } else if cap == .off && !grip.isHeld {
            let floor = H - 8 - y
            plunge += 1500 * dt
            away.x += (away.x.clamped(70, barLeft + barWidth - left - long - 40) - away.x) * min(1, dt * 9)
            away.y = min(floor, away.y + plunge * dt)
            lean += (-.pi / 2 - lean) * min(1, dt * 11)
            if away.y == floor && lean < -1.55 { cap = .down; lean = -.pi / 2 }
        }
        // It trembles when the paste pushes, and once unscrewed it lets a little of the neck be seen
        let tremble = sin(CGFloat(time) * 75) * push * 3.5
        lid.at(left + long + away.x + turn * 7 + push * 3, y + away.y + tremble)
        lid.transform = CGAffineTransform(rotationAngle: lean + tremble * 0.014)
        ridges.draw { path in
            // They slide when it turns
            for ridge in -4...4 {
                let round = (CGFloat(ridge) + self.turn * 0.5) * 0.42
                guard abs(round) < 1.5 else { continue }
                path.move(to: CGPoint(x: 18, y: sin(round) * 32))
                path.addLine(to: CGPoint(x: 56, y: sin(round) * 25))
            }
            path.move(to: CGPoint(x: 10, y: -33))
            path.addLine(to: CGPoint(x: 10, y: 33))
        }
    }

    private func along(_ p: CGPoint) -> CGFloat { ((p.x - left) / long).clamped(0, 1) }

    override func down(_ p: CGPoint) {
        guard !isEmpty, abs(p.y - y) < 85, p.x > left - 60, p.x < left + long + 30 else { return }
        reached = along(p)
        if reached < 0.12 { reached = 0 }
        from = reached
        tap()
    }

    override func move(_ p: CGPoint) {
        guard from != nil, !isEmpty else { return }
        reached = max(reached, along(p))
    }

    override func up(_ p: CGPoint) {
        // The last of it may just have come
        if from != nil { tick(0) }
        guard let start = from, !isEmpty else { return }
        from = nil
        if isHard && cap != .on && start > 0 && out > 0.05 { fall() }
        sulk = 1
        shake(drawing)
    }

    override func tick(_ dt: Double) {
        let pressed = max(0, reached - (from ?? reached))
        push += ((cap == .on ? pressed : 0) - push) * CGFloat(min(1, dt * 14))
        moveCap(CGFloat(dt))
        sulk = max(0, sulk - CGFloat(dt) * 0.7)
        bath.redraw()
        if isToClose { out -= CGFloat(dt) / Toothpaste.back } else if cap == .on { out = 0 } else if from != nil { out = pressed } else { out = max(0, out - CGFloat(dt) * 1.8) }
        let count = Toothpaste.parts
        for index in 0..<count {
            let u = (CGFloat(index) + 0.5) / CGFloat(count)
            var goal: CGFloat = 1
            if isToClose {
                goal = 1 - 0.88 * out
            } else if let from {
                // What is behind the finger only goes and swells the end
                goal = u < from ? 1.08 + 0.24 * min(1, out * 4) : u < reached ? 0.12 : 1
                if abs(u - reached) < 0.05 { goal = 0.3 }
                // Under the cap, the paste comes back behind the finger, and swells what is ahead
                if cap == .on { goal = abs(u - reached) < 0.07 ? 0.45 : 1 + 0.35 * push }
            } else if time.truncatingRemainder(dividingBy: 4) > 3.4 && u < 0.2 {
                goal = 1.12
            }
            swell[index] += (goal - swell[index]) * CGFloat(min(1, dt * 16))
        }
        draw(tube, 1)
        draw(paste, 0.72)
        squeeze()
        guard !isEmpty else { return }
        if isToClose {
            // All goes back in; the cap is taken from wherever it is
            if out <= 0.02 { fall() }
            if !grip.isHeld { grip.center = CGPoint(x: neck.x - 31 + away.x + (cap == .down ? 0 : 31), y: y + away.y - (cap == .down ? 31 : 0)) }
            if grip.isHeld { lean -= lean * CGFloat(min(1, dt * 12)) }
            filled = Double(min(0.99, max(0, out)) * 100)
            return
        }
        filled = Double(min(0.99, out) * 100)
        if out >= 0.95 && isHard {
            isToClose = true
            from = nil
            grip.isUserInteractionEnabled = true
            bringSubviewToFront(grip)
            tap(.medium)
        } else if out >= 0.95 {
            isEmpty = true
            tap(.medium)
            after(0.35) { [unowned self] in self.filled = 100 }
        }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { cheered += dt; bath.redraw() }
    }

    private func draw(_ shape: Shape, _ share: CGFloat) {
        let count = Toothpaste.parts
        let points = (0..<count).map { index -> CGPoint in
            let u = (CGFloat(index) + 0.5) / CGFloat(count)
            let high = 18 + 38 * min(1, u * 3.2) * (u > 0.93 ? 0.7 : 1)
            return CGPoint(x: left + u * long, y: high * swell[index] * share)
        }
        shape.draw { path in
            path.move(to: CGPoint(x: self.left, y: self.y - 16 * share))
            points.forEach { path.addLine(to: CGPoint(x: $0.x, y: self.y - $0.y)) }
            path.addLine(to: CGPoint(x: self.left + self.long, y: self.y - 26 * share))
            path.addLine(to: CGPoint(x: self.left + self.long, y: self.y + 26 * share))
            points.reversed().forEach { path.addLine(to: CGPoint(x: $0.x, y: self.y + $0.y)) }
            path.addLine(to: CGPoint(x: self.left, y: self.y + 16 * share))
            path.close()
        }
    }

    private func squeeze() {
        let start = left + long + 42, reach = W * 0.18 * out
        for part in [worm, stripe] {
            part.isHidden = out < 0.02
            part.draw { path in
                path.move(to: CGPoint(x: start, y: self.y))
                for step in 1...12 {
                    let turn = CGFloat(step)
                    path.addLine(to: CGPoint(x: start + turn / 12 * reach, y: self.y + sin(turn * 1.1) * 7 * min(1, turn / 3) * self.out))
                }
            }
        }
    }
}
