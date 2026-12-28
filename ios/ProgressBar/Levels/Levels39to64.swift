import UIKit

/// The bar is the tape of a tape measure, which winds itself back: push the brake, then pull it to the mark.
final class Level39: Level {
    private let box = Shape(), coil = Shape(), brake = Shape(), hook = UIView(), tape = UIView(), strip = UIView(), grip = Grip()
    private var out: CGFloat = 0, isLocked = false, isDone = false, pulled: CGFloat = 0
    private var start: CGFloat { barLeft + 106 }
    private var most: CGFloat { barWidth - 112 }
    override var overflow: CGRect { CGRect(x: start - 6, y: barY - 15, width: barWidth - 100, height: 30) }

    override func build() {
        bar.isHidden = true
        let mark = Shape(stroke: paint.mid, width: 4)
        mark.shape.lineDashPattern = [4, 9]
        mark.draw { $0.move(to: CGPoint(x: 0, y: -34)); $0.addLine(to: CGPoint(x: 0, y: 34)) }
        add(mark, barLeft + barWidth, barY)

        // The tape comes out of its box: its marks move with the hook
        tape.clipsToBounds = true
        tape.isUserInteractionEnabled = false
        tape.addSubview(strip)
        strip.backgroundColor = paint.fill
        strip.sized(most + 60, 30)
        let ticks = Shape(stroke: paint.onFill, width: 2)
        ticks.draw { path in
            for index in 0..<Int((self.most + 40) / 12) {
                let x = self.most + 48 - CGFloat(index) * 12
                path.move(to: CGPoint(x: x, y: 30))
                path.addLine(to: CGPoint(x: x, y: index % 5 == 0 ? 17 : 24))
            }
        }
        strip.addSubview(ticks)
        for index in 1...Int(most / 60) {
            let digit = Text(String(index), Fonts.heavy(11), paint.onFill).fit()
            strip.addSubview(digit)
            digit.at(most + 48 - CGFloat(index) * 60, 9)
        }
        add(tape, 0, 0)

        let zone = Key("", paint).named("brake")
        zone.backgroundColor = .clear
        zone.accessibilityLabel = "+"
        zone.sized(96, 74)
        zone.onPress = { [unowned self] in self.pushBrake() }
        brake.shape.fillColor = paint.fill.cgColor
        brake.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -23, y: -13, width: 46, height: 40), cornerRadius: 8)) }
        zone.addSubview(brake)
        brake.at(48, 47)
        add(zone, barLeft + 51, barY - 83)

        box.shape.fillColor = paint.mid.cgColor
        box.shape.strokeColor = paint.ink.cgColor
        box.shape.lineWidth = 5
        box.draw { path in
            path.append(UIBezierPath(roundedRect: CGRect(x: -48, y: -48, width: 96, height: 98), cornerRadius: 22))
        }
        coil.shape.fillColor = paint.ground.cgColor
        coil.shape.strokeColor = paint.ink.cgColor
        coil.shape.lineWidth = 4
        coil.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -26, y: -26, width: 52, height: 52)))
            for spoke in 0..<3 {
                let angle = CGFloat(spoke) * 2 * .pi / 3
                path.move(to: CGPoint(x: cos(angle) * 9, y: sin(angle) * 9))
                path.addLine(to: CGPoint(x: cos(angle) * 18, y: sin(angle) * 18))
            }
        }
        box.addSubview(coil)
        add(box, barLeft + 51, barY - 11)

        hook.sized(12, 48)
        hook.backgroundColor = paint.ink
        hook.layer.cornerRadius = 4
        hook.isUserInteractionEnabled = false
        add(hook, start, barY + 5)
        grip.sized(90, 90).named("hook")
        grip.onStart = { [unowned self] _ in self.pulled = self.out }
        grip.onMove = { [unowned self] centre, _ in
            guard !self.isDone else { return }
            self.out = (centre.x - self.start).clamped(0, self.most)
            self.pulled = max(self.pulled, self.out)
            self.lay()
        }
        grip.onEnd = { [unowned self] _, _, _ in self.settle() }
        add(grip, start, barY + 5)
        lay()
    }

    private func pushBrake() {
        guard !isDone else { return }
        isLocked.toggle()
        tap()
        Sounds.shared.play(.click)
        UIView.animate(withDuration: 0.12) { self.brake.transform = self.isLocked ? .init(translationX: 0, y: 13) : .identity }
        if !isLocked { pulled = 0 }
        settle()
    }

    private func settle() {
        guard isLocked, out > most - 16, !isDone else { return }
        isDone = true
        out = most
        lay()
        hook.beat(1.3)
        after(0.35) { [unowned self] in self.filled = 100 }
    }

    /// A finger on the box itself: what gives way on it is above.
    override func down(_ p: CGPoint) {
        if p.distance(to: box.center) < 70 { brake.hop(8, 0.3) }
    }

    override func tick(_ dt: Double) {
        guard !isDone, !grip.isHeld else { return }
        if !isLocked && out > 0 {
            out = max(0, out - CGFloat(dt) * 1500)
            if out == 0 {
                // It snaps back into its box
                Sounds.shared.play(.click)
                if pulled > 60 { shake(box) }
                brake.hop(10)
                pulled = 0
            }
        }
        lay()
    }

    private func lay() {
        let peek = out == 0 && !grip.isHeld ? CGFloat(max(0, sin(time * 2.5))) * 14 : 0, width = out + peek + 6
        tape.frame = CGRect(x: start - 6, y: barY - 15, width: width, height: 30)
        strip.frame.origin = CGPoint(x: width - strip.bounds.width, y: 0)
        hook.center.x = start + out + peek
        coil.transform = .init(rotationAngle: (out + peek) / 30)
        if !grip.isHeld { grip.center.x = start + out }
    }
}

/// It is always the other queue that moves: push the one that is not yours.
final class Level40: Level {
    private var low: Bar!
    private var people: [Shape] = [], share = [20.0, 20.0], isOver = false
    private var lane: CGFloat { barWidth - 122 }
    private var rows: [CGFloat] { [barY, below] }

    override func build() {
        bar.sized(lane, 16).at(barLeft + lane / 2, barY)
        low = Bar(Paint(ground: paint.ground, ink: paint.ink, fill: paint.mid, onFill: paint.onFill, track: paint.track, line: paint.line))
        add(low.sized(lane, 16), barLeft + lane / 2, below)
        for index in 0..<2 {
            // Someone waits at the end of each queue
            let one = Shape(fill: index == 0 ? paint.fill : paint.mid), eyes = Shape(fill: paint.onFill)
            one.draw { path in
                path.append(UIBezierPath(roundedRect: CGRect(x: -13, y: -30, width: 26, height: 30), byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: 13, height: 13)))
            }
            eyes.draw { path in for x in [1, 8] as [CGFloat] { path.append(UIBezierPath(ovalIn: CGRect(x: x - 2, y: -21, width: 4, height: 7))) } }
            one.addSubview(eyes)
            people.append(add(one, 0, rows[index] - 10))

            let push = key("+", index == 0 ? "top" : "bottom") { [unowned self] in self.push(index) }
            if index == 1 { push.backgroundColor = paint.mid }
            add(push.sized(92, 64), barLeft + barWidth - 46, rows[index])
        }
        show(animated: false)
    }

    private func push(_ index: Int) {
        guard !isOver else { return }
        let other = 1 - index
        share[other] = min(100, share[other] + 14)
        share[index] = max(8, share[index] - 3)
        show(animated: true)
        guard !isWon else { return }
        people[other].hop(14, 0.3)
        people[index].shakeSideways(4)
        guard share[1] >= 100 else { return }
        isOver = true
        shake(low)
        after(0.5) { [unowned self] in
            self.share = [20, 20]
            self.show(animated: true)
            self.isOver = false
        }
    }

    /// Starting again is no step forward.
    override func step(_ degree: Int, _ share: Float) { if !isOver { super.step(degree, share) } }

    private func show(animated: Bool) {
        filled = share[0]
        low.set(share[1], animated: animated)
        UIView.animate(withDuration: animated ? 0.18 : 0, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
            for (index, one) in self.people.enumerated() { one.center.x = self.barLeft + self.lane * CGFloat(self.share[index]) / 100 - 13 }
        }
    }
}

/// Seven keys to be lit together, that go out too fast to be tapped: slide over them all.
final class Level45: Level {
    private static let glow = 0.75
    private var notes: [UIView] = [], lights: [UIView] = [], left = [Double](repeating: 0, count: 7)
    private var finger: CGPoint?
    private var gap: CGFloat { W / 10 }
    private var high: CGFloat { (H - barY) * 0.57 }

    override func build() {
        for index in 0..<7 {
            let note = UIView().sized(gap - 6, high).named("note\(index)"), light = UIView()
            for view in [note, light] {
                view.layer.cornerRadius = 12
                view.isUserInteractionEnabled = false
            }
            note.clipsToBounds = true
            note.backgroundColor = paint.track
            note.layer.borderWidth = 3
            note.layer.borderColor = paint.mid.cgColor
            light.backgroundColor = paint.fill
            note.addSubview(light)
            notes.append(add(note, W / 2 + CGFloat(index - 3) * gap, below + 4))
            lights.append(light)
        }
    }

    // Several fingers light several keys, but only the first one slides
    override func touched(_ p: CGPoint) { light(p) }
    override func down(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func move(_ p: CGPoint) {
        guard let from = finger else { return }
        // A fast finger jumps over keys between two frames
        let steps = max(1, Int(from.distance(to: p) / 20))
        for step in 1...steps {
            let share = CGFloat(step) / CGFloat(steps)
            light(CGPoint(x: from.x + (p.x - from.x) * share, y: from.y + (p.y - from.y) * share))
        }
        finger = p
    }

    private func light(_ p: CGPoint) {
        guard let index = notes.firstIndex(where: { abs(p.x - $0.center.x) <= gap / 2 && abs(p.y - $0.center.y) < high / 2 + 12 }) else { return }
        if left[index] <= 0 { tap() }
        left[index] = Level45.glow
    }

    override func tick(_ dt: Double) {
        left = left.map { max(0, $0 - dt) }
        if let finger { light(finger) }
        // Now and then a wave runs along the keys, as a finger would
        let wave = time.truncatingRemainder(dividingBy: 3.5) * 14 - 6
        for index in 0..<7 {
            let share = CGFloat(left[index] / Level45.glow), rise = finger == nil ? CGFloat(max(0, 1 - abs(wave - Double(index)))) * 14 : 0
            lights[index].frame = CGRect(x: 0, y: high * (1 - share), width: gap - 6, height: high * share)
            notes[index].transform = .init(translationX: 0, y: share > 0 ? 5 : -rise)
        }
        filled = Double(left.filter { $0 > 0 }.count) / 7 * 100
    }
}

/// The bar is in five pieces, and each one takes its neighbours along.
final class Level47: Level {
    private var pieces: [Key] = [], fills: [UIView] = [], on = [false, true, true, true, false], isDone = false
    private var high: CGFloat { min(90, (H - barY) * 0.29) }
    private var line: CGFloat { barY + 29 }
    override var overflow: CGRect { CGRect(x: barLeft, y: line - high / 2, width: barWidth, height: high) }

    override func build() {
        bar.isHidden = true
        let gap = (barWidth + 6) / 5
        for index in 0..<5 {
            let piece = Key("", paint).named("piece\(index)"), fill = UIView()
            piece.sized(gap - 6, high)
            piece.backgroundColor = paint.track
            piece.layer.cornerRadius = 16
            piece.layer.borderColor = paint.ink.cgColor
            piece.accessibilityLabel = String(index + 1)
            piece.onPress = { [unowned self] in self.press(index) }
            fill.sized(gap - 14, high - 8)
            fill.backgroundColor = paint.fill
            fill.layer.cornerRadius = 12
            fill.isUserInteractionEnabled = false
            piece.addSubview(fill)
            fill.at((gap - 6) / 2, high / 2)
            pieces.append(add(piece, barLeft + gap * (CGFloat(index) + 0.5) - 3, line))
            fills.append(fill)
        }
        for index in 0..<5 { show(index) }
        count()
    }

    private func press(_ index: Int) {
        guard !isDone else { return }
        for near in index - 1...index + 1 where on.indices.contains(near) {
            on[near].toggle()
            // From the finger outwards
            UIView.animate(withDuration: 0.3, delay: near == index ? 0 : 0.07, usingSpringWithDamping: 0.65, initialSpringVelocity: 0, options: [.beginFromCurrentState, .allowUserInteraction]) { self.show(near) }
            if near != index { pieces[near].shakeSideways(5) }
        }
        count()
    }

    private func show(_ index: Int) {
        fills[index].transform = on[index] ? .identity : .init(scaleX: 0.001, y: 1)
        pieces[index].accessibilityValue = on[index] ? "100 %" : "0 %"
    }

    private func count() {
        isDone = on.allSatisfy { $0 }
        if isDone { after(0.4) { [unowned self] in self.filled = 100 } } else { filled = Double(on.filter { $0 }.count) * 20 }
    }

    /// The first press of the shortest way to a full bar.
    private var wanted: Int? {
        var best: Int?
        for way in 1..<32 {
            var after = on
            for index in 0..<5 where way >> index & 1 == 1 {
                for near in index - 1...index + 1 where after.indices.contains(near) { after[near].toggle() }
            }
            if after.allSatisfy({ $0 }), way.nonzeroBitCount < (best ?? 63).nonzeroBitCount { best = way }
        }
        return best?.trailingZeroBitCount
    }

    override func tick(_ dt: Double) {
        guard rank >= 2 else { return }
        let next = isDone ? nil : wanted, beat = CGFloat(max(0, sin(time * 6)))
        for (index, piece) in pieces.enumerated() where !piece.isHighlighted {
            piece.transform = index == next ? .init(scaleX: 1 + beat * 0.05, y: 1 + beat * 0.16) : .identity
            piece.layer.borderWidth = index == next ? 4 : 0
        }
    }
}

/// Everything is under a layer to be scratched, and there the bar is already full.
final class Level48: Level {
    private static let slots = 31, sharp: CGFloat = 2
    private let cover = UIView(), star = Shape()
    private var paper: CGContext?
    private var isStale = false, from: CGPoint?, seen = Set<Int>(), isDone = false, note = 0
    private var crumbs: [(view: UIView, speed: CGPoint)] = [], since: CGFloat = 0
    private var area: CGRect { CGRect(x: 20, y: 44, width: W - 40, height: H - 60) }

    override func build() {
        bar.set(100, animated: false)
        let area = area, sharp = Level48.sharp
        paper = CGContext(data: nil, width: Int(area.width * sharp), height: Int(area.height * sharp), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        if let paper {
            // From here on, in the points of the screen
            paper.translateBy(x: 0, y: CGFloat(paper.height))
            paper.scaleBy(x: sharp, y: -sharp)
            paper.translateBy(x: -area.minX, y: -area.minY)
            paper.addPath(UIBezierPath(roundedRect: area, cornerRadius: 16).cgPath)
            paper.clip()
            paper.setFillColor(paint.line.cgColor)
            paper.fill(area)
            paper.setFillColor(paint.ink.over(paint.line, 0.08).cgColor)
            for _ in 0..<260 {
                let r = CGFloat.random(in: 3...12)
                paper.fillEllipse(in: CGRect(x: .random(in: area.minX...area.maxX) - r, y: .random(in: area.minY...area.maxY) - r, width: r * 2, height: r * 2))
            }
            paper.setBlendMode(.clear)
            paper.setLineCap(.round)
            paper.setLineWidth(52)
        }
        cover.frame = area
        cover.isUserInteractionEnabled = false
        // There at once: what it hides must not be seen while the level fades in
        cover.alpha = 0.999
        addSubview(cover)
        let right = barLeft + barWidth
        rub(CGPoint(x: right - 46, y: barY + 21), CGPoint(x: right - 6, y: barY - 11))
        refresh()

        star.shape.fillColor = paint.ink.cgColor
        star.draw { path in
            for index in 0..<8 {
                let angle = CGFloat(index) * .pi / 4, r: CGFloat = index % 2 == 0 ? 13 : 4, p = CGPoint(x: cos(angle) * r, y: sin(angle) * r)
                index == 0 ? path.move(to: p) : path.addLine(to: p)
            }
            path.close()
        }
        add(star, right + 2, barY - 22)
        idle(star) { t in
            let size = CGFloat(max(0.001, sin(t * 3)))
            return CGAffineTransform(rotationAngle: CGFloat(t) * 0.6).scaledBy(x: size, y: size)
        }
    }

    override func down(_ p: CGPoint) {
        from = p
        star.isHidden = true
        rub(p, p)
    }

    override func move(_ p: CGPoint) {
        guard let from, !isDone else { return }
        rub(from, p)
        crumble(p, from.distance(to: p))
        self.from = p
    }

    override func up(_ p: CGPoint) { from = nil }

    private func rub(_ a: CGPoint, _ b: CGPoint) {
        guard !isDone else { return }
        paper?.move(to: a)
        paper?.addLine(to: CGPoint(x: b.x + 0.1, y: b.y))
        paper?.strokePath()
        isStale = true
        let steps = max(1, Int(a.distance(to: b) / 10)), slot = barWidth / CGFloat(Level48.slots - 1)
        for step in 0...steps {
            let share = CGFloat(step) / CGFloat(steps), y = a.y + (b.y - a.y) * share
            guard abs(y - barY) < 26 else { continue }
            let middle = Int(((a.x + (b.x - a.x) * share - barLeft) / slot).rounded())
            for near in middle - 1...middle + 1 where (0..<Level48.slots).contains(near) { seen.insert(near) }
        }
        let share = Double(seen.count) / Double(Level48.slots), degree = Sounds.degree(share * 100)
        if degree > note {
            note = degree
            if time > 0 { step(degree, 0.6) }
        }
        guard share > 0.8 else { return }
        isDone = true
        UIView.animate(withDuration: 0.3) { self.cover.alpha = 0 }
        after(0.4) { [unowned self] in self.filled = 100 }
    }

    private func refresh() {
        guard isStale else { return }
        isStale = false
        cover.layer.contents = paper?.makeImage()
    }

    /// Crumbs fall from under the finger.
    private func crumble(_ p: CGPoint, _ far: CGFloat) {
        since += far
        guard since > 34, crumbs.count < 16, area.contains(p) else { return }
        since = 0
        let crumb = UIView().sized(.random(in: 5...10), .random(in: 4...7))
        crumb.backgroundColor = paint.mid
        crumb.layer.cornerRadius = 2
        crumb.isUserInteractionEnabled = false
        crumbs.append((add(crumb, p.x + .random(in: -18...18), p.y + 20), CGPoint(x: .random(in: -60...60), y: -60)))
    }

    override func tick(_ dt: Double) {
        refresh()
        for index in crumbs.indices {
            crumbs[index].speed.y += 900 * CGFloat(dt)
            let speed = crumbs[index].speed
            crumbs[index].view.center = crumbs[index].view.center + CGPoint(x: speed.x * CGFloat(dt), y: speed.y * CGFloat(dt))
            crumbs[index].view.transform = crumbs[index].view.transform.rotated(by: speed.x * CGFloat(dt) / 12)
        }
        crumbs.filter { $0.view.center.y > H + 12 }.forEach { $0.view.removeFromSuperview() }
        crumbs.removeAll { $0.view.center.y > H + 12 }
    }
}

/// There is no bar: draw it, from one dot to the other.
final class Level51: Level {
    private var dots: [UIView] = []
    private let trace = Shape()
    private var points: [CGPoint] = [], goal: Int?, settling: Double?

    override func build() {
        bar.isHidden = true
        trace.shape.strokeColor = paint.fill.cgColor
        trace.shape.fillColor = nil
        trace.shape.lineWidth = 16
        add(trace, 0, 0)
        for index in 0..<2 {
            let dot = UIView().sized(26, 26).named("dot\(index)")
            dot.layer.cornerRadius = 13
            dot.isUserInteractionEnabled = false
            if index == 0 {
                dot.backgroundColor = paint.fill
            } else {
                dot.layer.borderColor = paint.mid.cgColor
                dot.layer.borderWidth = 5
            }
            dots.append(add(dot, index == 0 ? barLeft + 8 : barLeft + barWidth - 8, barY))
        }
        idle(dots[0]) { t in
            let size = 1 + CGFloat(1 - cos(t * 4.5)) * 0.22
            return .init(scaleX: size, y: size)
        }
    }

    override func down(_ p: CGPoint) {
        guard settling == nil else { return }
        guard let start = dots.firstIndex(where: { $0.center.distance(to: p) < 50 }) else {
            // Not from there
            dots.forEach { $0.hop(12, 0.3) }
            return
        }
        goal = 1 - start
        points = [dots[start].center]
        dots[start].beat(1.7, 0.3)
        tap()
    }

    override func move(_ p: CGPoint) {
        guard let goal, let first = points.first, let last = points.last else { return }
        let end = dots[goal].center
        if last.distance(to: p) > 3 { points.append(p) }
        if p.distance(to: end) < 48 {
            points.append(end)
            self.goal = nil
            settling = 0
            tap()
            after(0.45) { [unowned self] in
                self.bar.isHidden = false
                self.trace.isHidden = true
                self.dots.forEach { $0.isHidden = true }
                self.filled = 100
            }
        } else {
            filled = max(filled, min(95, Double(abs(p.x - first.x) / abs(end.x - first.x)) * 100))
        }
        draw(0)
    }

    override func up(_ p: CGPoint) {
        guard goal != nil else { return }
        goal = nil
        // Wiped off like chalk
        let chalk = Shape(stroke: paint.fill, width: 16)
        chalk.shape.path = trace.shape.path
        insertSubview(chalk, aboveSubview: trace)
        if points.count > 6 { shake(chalk) }
        UIView.animate(withDuration: 0.35, animations: { chalk.alpha = 0 }, completion: { _ in chalk.removeFromSuperview() })
        points = []
        draw(0)
        filled = 0
    }

    /// The line drawn by hand straightens into a bar.
    override func tick(_ dt: Double) {
        guard let settling else { return }
        self.settling = settling + dt
        draw(CGFloat(min(1, (settling + dt) / 0.25)))
    }

    private func draw(_ share: CGFloat) {
        let ease = share * share * (3 - 2 * share), ends = dots[0].center.x...dots[1].center.x
        trace.draw { path in
            for (index, p) in self.points.enumerated() {
                let q = CGPoint(x: p.x + (p.x.clamped(ends.lowerBound, ends.upperBound) - p.x) * ease, y: p.y + (self.barY - p.y) * ease)
                index == 0 ? path.move(to: q) : path.addLine(to: q)
            }
        }
    }
}

/// A snail goes to the end of the bar, if it is not hurried.
final class Level57: Level {
    private let snail = Grip(), foot = Shape(), horns = Shape(), shell = Shape()
    private var x: CGFloat = 0, finger: CGFloat = 0, before: CGFloat = 0, owed: CGFloat = 0
    private var speed: CGFloat = 0, shy = 0.0, out: CGFloat = 1, crawl = 0.0
    private var first: CGFloat { barLeft + 21 }

    override func build() {
        x = first
        snail.sized(90, 90).named("snail")
        foot.shape.strokeColor = paint.mid.cgColor
        foot.shape.fillColor = nil
        foot.shape.lineWidth = 14
        foot.draw { path in
            path.move(to: CGPoint(x: -28, y: -7))
            path.addLine(to: CGPoint(x: 16, y: -7))
            path.addQuadCurve(to: CGPoint(x: 29, y: -24), controlPoint: CGPoint(x: 28, y: -8))
        }
        horns.shape.strokeColor = paint.ink.cgColor
        horns.shape.fillColor = paint.ink.cgColor
        horns.shape.lineWidth = 3
        horns.draw { path in
            for tip in [CGPoint(x: -4, y: -15), CGPoint(x: 9, y: -13)] {
                path.move(to: CGPoint(x: tip.x / 3, y: 0))
                path.addLine(to: tip)
                path.append(UIBezierPath(ovalIn: CGRect(x: tip.x - 2, y: tip.y - 2, width: 4, height: 4)))
            }
        }
        shell.shape.fillColor = paint.fill.cgColor
        shell.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -20, y: -20, width: 40, height: 40))) }
        let spiral = Shape(stroke: paint.onFill, width: 3.5)
        spiral.draw { path in
            for index in 0...40 {
                let angle = CGFloat(index) / 40 * 3.6 * .pi, r = 1 + CGFloat(index) / 40 * 13, p = CGPoint(x: cos(angle) * r, y: sin(angle) * r)
                index == 0 ? path.move(to: p) : path.addLine(to: p)
            }
        }
        shell.addSubview(spiral)
        for view in [foot, horns, shell] { snail.addSubview(view) }
        foot.at(45, 67)
        horns.at(75, 36)
        shell.at(39, 41)
        add(snail, x, barY - 30)
        snail.onStart = { [unowned self] p in
            self.finger = p.x
            self.before = p.x
            self.owed = 0
            self.speed = 0
        }
        snail.onMove = { [unowned self] _, p in self.finger = p.x }
    }

    /// Pushing the bar does nothing: the snail is there.
    override func down(_ p: CGPoint) { if abs(p.y - barY) < 60 { snail.hop(8, 0.3) } }

    override func tick(_ dt: Double) {
        guard dt > 0 else { return }
        // Shares of the bar, so that it is as slow on every screen
        let fastest = barWidth * 0.3, went = snail.isHeld ? finger - before : 0
        before = finger
        speed += (went / CGFloat(dt) - speed) * CGFloat(1 - exp(-dt * 17))
        if snail.isHeld && speed > fastest {
            if shy <= 0 {
                shake(snail)
                owed = 0
            }
            shy = 0.7
        }
        shy -= dt
        if shy > 0 || !snail.isHeld {
            // What the finger does meanwhile is lost: it does not catch up on its own
            owed = 0
        } else {
            owed = max(0, owed + went)
            let walk = min(owed, barWidth * 0.29 * CGFloat(dt))
            owed -= walk
            x = min(x + walk, barLeft + barWidth)
            crawl += Double(walk) * 0.22
        }
        out += ((shy > 0 ? 0 : 1) - out) * CGFloat(1 - exp(-dt * (shy > 0 ? 30 : 7)))
        snail.center.x = x
        foot.transform = .init(translationX: -6 * (1 - out), y: 0).scaledBy(x: 0.45 + 0.55 * out + CGFloat(sin(crawl)) * 0.05, y: 0.6 + 0.4 * out)
        horns.transform = CGAffineTransform(translationX: -34 * (1 - out), y: 14 * (1 - out)).rotated(by: CGFloat(sin(time * 2.2)) * 0.1).scaledBy(x: max(0.001, out), y: max(0.001, out))
        shell.transform = .init(translationX: 0, y: 6 * (1 - out) + CGFloat(sin(crawl)) * 0.8)
        filled = Double((x - first) / (barWidth - 31)) * 100
    }
}

/// The balls are afraid of the finger: they are not caught, they are driven into the pen.
final class Level59: Level {
    private struct Ball { let body: Shape, eyes: Shape; var at: CGPoint, speed = CGPoint.zero, isIn = false, fear: CGFloat = 0 }
    private var balls: [Ball] = [], finger: CGPoint?
    private var penLeft: CGFloat { W - 204 }
    private var penRight: CGFloat { W - 48 }
    private var top: CGFloat { 92 }
    private var bottom: CGFloat { H - 66 }
    /// The middle of the opening, and half of it.
    var door: CGPoint { CGPoint(x: penLeft, y: (top + bottom) / 2) }
    private var half: CGFloat { max(70, (bottom - top) * 0.27) }
    /// The balls still out.
    var strays: [CGPoint] { balls.filter { !$0.isIn }.map(\.at) }

    override func build() {
        number.font = Fonts.heavy(66)
        number.fit().at(W / 2, 48)
        bar.center.y = H - 38
        let fence = Shape(stroke: paint.ink, width: 5)
        fence.draw { path in
            path.move(to: CGPoint(x: self.penLeft, y: self.door.y - self.half))
            for p in [CGPoint(x: self.penLeft, y: self.top), CGPoint(x: self.penRight, y: self.top), CGPoint(x: self.penRight, y: self.bottom),
                      CGPoint(x: self.penLeft, y: self.bottom), CGPoint(x: self.penLeft, y: self.door.y + self.half)] { path.addLine(to: p) }
        }
        add(fence, 0, 0)
        for (index, place) in [(0.31, 0.27), (0.39, 0.77), (0.54, 0.46)].enumerated() {
            let body = Shape(fill: paint.mid), eyes = Shape(fill: paint.onFill)
            body.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -18, y: -18, width: 36, height: 36))) }
            eyes.draw { path in for x in [-6, 6] as [CGFloat] { path.append(UIBezierPath(ovalIn: CGRect(x: x - 3, y: -5, width: 6, height: 10))) } }
            body.addSubview(eyes)
            let at = CGPoint(x: W * CGFloat(place.0), y: top + (bottom - top) * CGFloat(place.1))
            balls.append(Ball(body: add(body, at.x, at.y).named("ball\(index)"), eyes: eyes, at: at))
        }
    }

    override func down(_ p: CGPoint) { finger = p }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        let dt = CGFloat(dt)
        for index in balls.indices { run(index, dt) }
        for index in balls.indices {
            let ball = balls[index]
            ball.body.center = ball.at
            // They keep an eye on the finger, wide open when it is near
            let look = finger.map { $0 - ball.at } ?? .zero, far = max(1, hypot(look.x, look.y)), wide = 1 + ball.fear * 0.45
            ball.eyes.transform = ball.isIn ? CGAffineTransform(translationX: 0, y: 2).scaledBy(x: 1.3, y: 0.3)
                : CGAffineTransform(translationX: look.x / far * 6, y: look.y / far * 6).scaledBy(x: wide, y: wide)
        }
    }

    private func run(_ index: Int, _ dt: CGFloat) {
        var ball = balls[index]
        let before = ball.at
        ball.fear = 0
        if !ball.isIn, let finger {
            let away = ball.at - finger, far = max(1, hypot(away.x, away.y))
            if far < 130 {
                ball.fear = (130 - far) / 130
                // Right under the finger, any way out will do
                let way = far > 1 ? CGPoint(x: away.x / far, y: away.y / far) : CGPoint(x: 0, y: 1)
                ball.speed = ball.speed + CGPoint(x: way.x * ball.fear * 2600 * dt, y: way.y * ball.fear * 2600 * dt)
            }
        }
        let low = top + 10, high = bottom - 10, passage = half - 16
        if !ball.isIn && ball.fear == 0 {
            // Left alone against an edge, it comes back within reach
            if before.x < 110 { ball.speed.x += 120 * dt }
            if before.x > penLeft - 60 { ball.speed.x -= 120 * dt }
            if before.y < low + 40 { ball.speed.y += 120 * dt }
            if before.y > high - 40 { ball.speed.y -= 120 * dt }
        }
        let calm = exp(-3.2 * dt)
        ball.speed = CGPoint(x: ball.speed.x * calm, y: ball.speed.y * calm)
        ball.at = before + CGPoint(x: ball.speed.x * dt, y: ball.speed.y * dt)
        for other in balls.indices where other != index {
            let away = ball.at - balls[other].at, far = max(1, hypot(away.x, away.y))
            if far < 38 { ball.at = ball.at + CGPoint(x: away.x / far * (38 - far) / 2, y: away.y / far * (38 - far) / 2) }
        }
        if ball.isIn {
            ball.at = CGPoint(x: ball.at.x.clamped(penLeft + 24, penRight - 24), y: ball.at.y.clamped(top + 24, bottom - 24))
        } else {
            if ball.at.x < 70 { ball.at.x = 70; ball.speed.x = abs(ball.speed.x) * 0.6 + 60 }
            if ball.at.y < low { ball.at.y = low; ball.speed.y = abs(ball.speed.y) * 0.6 + 60 }
            if ball.at.y > high { ball.at.y = high; ball.speed.y = -abs(ball.speed.y) * 0.6 - 60 }
            if ball.at.x > penLeft - 20 {
                if before.x > penLeft - 20 {
                    // Between the two posts
                    ball.at.y = ball.at.y.clamped(door.y - passage, door.y + passage)
                } else if abs(ball.at.y - door.y) > passage {
                    ball.at.x = penLeft - 20
                    ball.speed.x = -abs(ball.speed.x) * 0.6
                }
            }
            if ball.at.x > penLeft + 22 { ball.isIn = true }
        }
        let entered = ball.isIn && !balls[index].isIn
        balls[index] = ball
        guard entered else { return }
        ball.body.shape.fillColor = paint.fill.cgColor
        ball.body.hop(16)
        tap()
        let count = balls.filter(\.isIn).count
        if count < 3 { filled = Double(count) * 33 } else { after(0.35) { [unowned self] in self.filled = 100 } }
    }
}

/// The bar is that of a video, and a long one: two quick touches on the right skip ten seconds.
final class Level64: Level {
    private let clock = Text("0:00 / 1:40", Fonts.medium(16), .white), icon = Shape(), skip = UIView(), skipped = Text("+10", Fonts.heavy(28), .white)
    private var isPlaying = true, last = -1.0, side = 0.0, isStreak = false, pauseAt: Double?, from: CGPoint?, shown = -1
    private var middle: CGFloat { barY + (H - barY) * 0.4 }

    override func build() {
        // Waiting is a way too: the screen must not go dark meanwhile
        UIApplication.shared.isIdleTimerDisabled = true
        clock.textColor = paint.ink
        clock.textAlignment = .left
        clock.fit()
        clock.bounds.size.width += 20
        add(clock, barLeft + clock.bounds.width / 2, barY + 32)
        icon.shape.fillColor = paint.ink.cgColor
        icon.shape.strokeColor = paint.ink.cgColor
        icon.shape.lineWidth = 6
        add(icon, W / 2, middle)
        drawIcon()
        skip.sized(150, 96)
        skip.backgroundColor = paint.track
        skip.layer.cornerRadius = 48
        skip.isUserInteractionEnabled = false
        skip.alpha = 0
        skipped.textColor = paint.ink
        skip.addSubview(skipped)
        add(skip, W * 0.78, middle)
    }

    private func drawIcon() {
        icon.draw { path in
            if self.isPlaying {
                for x in [-16, 7] as [CGFloat] { path.append(UIBezierPath(rect: CGRect(x: x, y: -20, width: 9, height: 40))) }
            } else {
                path.move(to: CGPoint(x: -14, y: -21))
                path.addLine(to: CGPoint(x: 22, y: 0))
                path.addLine(to: CGPoint(x: -14, y: 21))
                path.close()
            }
        }
    }

    override func down(_ p: CGPoint) {
        from = p
        let half = p.x > W / 2 ? 1.0 : -1.0
        // Once it skips, every touch counts, and there is more time for the next
        if half == side && time - last < (isStreak ? 0.6 : 0.38) {
            pauseAt = nil
            isStreak = true
            show(half)
            filled += 10 * half
        } else {
            isStreak = false
            pauseAt = time + 0.39
        }
        last = time
        side = half
    }

    /// Pulling the bar, as one would: it has no handle.
    override func move(_ p: CGPoint) {
        guard let from, p.distance(to: from) > 24 else { return }
        self.from = nil
        pauseAt = nil
        last = -1
        if abs(from.y - barY) < 44 { shake() }
    }

    override func up(_ p: CGPoint) { from = nil }

    private func show(_ half: Double) {
        skipped.set(half > 0 ? "+10" : "−10")
        skipped.fit().at(75, 48)
        skip.center.x = W * (half > 0 ? 0.78 : 0.22)
        skip.layer.removeAllAnimations()
        skip.alpha = 1
        skip.beat(1.12, 0.2)
        UIView.animate(withDuration: 0.35, delay: 0.25, options: .curveEaseIn) { self.skip.alpha = 0 }
        tap()
    }

    override func tick(_ dt: Double) {
        if let pauseAt, time >= pauseAt {
            self.pauseAt = nil
            isPlaying.toggle()
            drawIcon()
            icon.beat(1.25)
            tap()
        }
        if isPlaying { filled += dt }
        // Stopped, it asks to be started again
        let size = isPlaying ? 1 : 1 + CGFloat(max(0, sin(time * 4))) * 0.1
        icon.transform = .init(scaleX: size, y: size)
        let seconds = Int(filled)
        if seconds != shown {
            shown = seconds
            clock.set("\(seconds / 60):" + String(format: "%02d", seconds % 60) + " / 1:40")
        }
    }
}
