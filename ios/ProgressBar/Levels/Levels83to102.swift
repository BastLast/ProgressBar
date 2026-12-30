import UIKit

/// The button is not in the game but on its icon, on the home screen, under a long press.
final class Level83: Level {
    static let button = "com.bastlast.progressbar.fill"
    static func leaveIcon() { UIApplication.shared.shortcutItems = [] }

    /// The button of the icon was pressed: seen once the game is back on the screen.
    var isPressed = false { didSet { backAt = time } }
    private var backAt = 0.0
    private let icon = UIImageView(image: UIImage(named: "icon")), finger = UIView(), rings = [UIView(), UIView(), UIView()]
    private var pressedAt: Double?, awayUntil = 0.0
    /// Where the finger lands, on the icon.
    private var tip: CGPoint { CGPoint(x: W / 2 + 22, y: below + 14) }

    override func build() {
        // Stays there once the level is left: it is while away that it is looked for
        UIApplication.shared.shortcutItems = [UIApplicationShortcutItem(type: Level83.button, localizedTitle: "100 %", localizedSubtitle: nil, icon: .init(type: .confirmation))]
        icon.sized(112, 112).named("icon")
        icon.layer.cornerRadius = 26
        icon.layer.cornerCurve = .continuous
        icon.layer.borderColor = paint.ink.over(paint.ground, 0.55).cgColor
        icon.layer.borderWidth = 4
        icon.clipsToBounds = true
        add(icon, W / 2, below - 14)
        for ring in rings {
            // Edged with the ground, to be seen over the icon too
            for (colour, width) in [(paint.ground, 11), (paint.ink, 5)] as [(UIColor, CGFloat)] {
                let line = Shape(stroke: colour, width: width)
                line.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -40, y: -40, width: 80, height: 80))) }
                ring.addSubview(line)
            }
            ring.isUserInteractionEnabled = false
            ring.alpha = 0
            add(ring, tip.x, tip.y)
        }
        let nail = Shape(stroke: paint.ink, width: 3.5), skin = Shape(fill: paint.ground, stroke: paint.ink, width: 5)
        // Long enough to come from under the screen, whatever its height
        skin.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -19, y: -19, width: 38, height: 320), cornerRadius: 19)) }
        nail.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -9, y: -12, width: 18, height: 22), cornerRadius: 9)) }
        finger.addSubview(skin)
        finger.addSubview(nail)
        finger.isUserInteractionEnabled = false
        finger.transform = .init(rotationAngle: -0.56)
        add(finger, tip.x, tip.y)
    }

    override func tick(_ dt: Double) {
        if isPressed && time > backAt + 0.45 {
            Level83.leaveIcon()
            filled = 100
            return
        }
        // A finger comes down, stays there while the waves of its long press spread, and goes up again
        let beat = CGFloat(time.truncatingRemainder(dividingBy: 3.2))
        let up = beat < 0.3 ? 1 - beat / 0.3 : ((beat - 2.5) / 0.3).clamped(0, 1)
        let isAlone = pressedAt == nil && time > awayUntil
        finger.isHidden = !isAlone
        finger.center = CGPoint(x: tip.x + up * 22, y: tip.y + up * 16)
        for (index, ring) in rings.enumerated() {
            let age = beat - 0.3 - CGFloat(index) * 0.5, size = (14 + age * 66) / 40
            ring.alpha = isAlone && (0...1).contains(age) ? 1 - age : 0
            if ring.alpha > 0 { ring.transform = .init(scaleX: size, y: size) }
        }
        let size: CGFloat = pressedAt != nil ? 0.92 : isAlone ? 0.96 + 0.04 * up : 1
        icon.transform = .init(scaleX: size, y: size)
        if let since = pressedAt, time - since > 0.45 { pressedAt = nil; goAway() }
    }

    override func down(_ p: CGPoint) {
        guard time > awayUntil, icon.frame.insetBy(dx: -24, dy: -24).contains(p) else { return }
        pressedAt = time
    }

    override func up(_ p: CGPoint) { pressedAt = nil }

    /// As a game that is being left: that is where to go.
    private func goAway() {
        tap(.medium)
        let away = CAKeyframeAnimation(keyPath: "transform")
        let small = CATransform3DScale(CATransform3DMakeTranslation(0, H - below, 0), 0.2, 0.2, 1)
        away.values = [CATransform3DIdentity, small, small, CATransform3DIdentity].map { NSValue(caTransform3D: $0) }
        away.keyTimes = [0, 0.35, 0.6, 1]
        away.duration = 1.3
        awayUntil = time + 1.3
        icon.layer.add(away, forKey: "away")
    }
}

/// The bar jams at 99 %, as all bars do, and only starting it again helps: leave the level, or the game.
final class Level99: Level {
    private var isAgain = false
    private var hiccup = 0.0
    private var reached = 0.0
    private let wheel = Shape(), trace = Shape()
    private var angle = 0.0
    private lazy var reading = Text("0 %", Fonts.heavy(26), paint.ink)

    override func build() {
        isAgain = game.progress.isJammed
        reached = isAgain ? 99 : 0
        filled = reached
        reading.fit(120)
        add(reading.sized(120, 34), W / 2, below - 44).named("reading")
        for (shape, color, end) in [(trace, paint.track, 2.0), (wheel, paint.fill, 0.6)] {
            shape.shape.strokeColor = color.cgColor
            shape.shape.fillColor = nil
            shape.shape.lineWidth = 7
            shape.draw { $0.addArc(withCenter: .zero, radius: 25, startAngle: 0, endAngle: CGFloat(end) * .pi, clockwise: true) }
            add(shape, W / 2, below + 22)
        }
    }

    override func tick(_ dt: Double) {
        hiccup = max(0, hiccup - dt)
        if isAgain && time > 0.7 {
            reached += dt * 1.6
            if reached >= 99.95 {
                game.progress.isJammed = false
                reached = 100
            }
        } else if !isAgain && reached < 99 {
            // Fast, then slower and slower, as they all are
            reached = min(99, reached + dt * max(4, (103 - reached) * 1.5))
            if reached == 99 { game.progress.isJammed = true }
        }
        angle += dt * (hiccup > 0 ? -2 : 6)
        wheel.transform = .init(rotationAngle: CGFloat(angle))
        filled = hiccup > 0 && reached >= 99 ? 98 : reached
        reading.set("\(Int(filled)) %")
    }

    /// It lives, but it is stuck.
    override func touched(_ p: CGPoint) {
        guard !isAgain, reached >= 99, hiccup == 0 else { return }
        hiccup = 0.5
        wheel.beat(1.3)
        tap()
    }

    /// Only after a real departure: a call or a glance at the notifications does not send it to sleep.
    override func woke(after nap: TimeInterval) { isAgain = isAgain || game.progress.isJammed }
}

/// The whole game in one bar: ten gestures learnt long ago, then the bar is the player's to pour over the screen.
final class Level100: Level {
    enum Move: Int, CaseIterable { case press, swipe, hold, number, stretch, volume, stand, nothing, leak, pour }

    private(set) var move = Move.press
    private var since = 0.0
    private var props: [UIView] = []
    private var cuts: [UIView] = []
    private var button: Key?
    private var from: CGPoint?, finger: CGPoint?
    private var calm = 0.0, held = 0.0, drip = 0.0
    private var standing: Standing?
    private var isStanding = false
    private let flood = UIView()

    override var usesMotion: Bool { true }
    override var patience: Double { since + super.patience }
    override var ending: Double { 3 }
    override var overflow: CGRect { flood.frame }

    /// The clue of the level the gesture comes from.
    override func hint(_ rank: Int) -> String {
        rank == 1 ? super.hint(1) : ["hint_1_1", "hint_4_1", "hint_12_1", "hint_19_1", "hint_22_1", "hint_17_1", "hint_11_1", "hint_20_1", "hint_41_2", "hint_87_2"][move.rawValue]
    }

    override func build() {
        for index in 1..<10 {
            let cut = UIView().sized(4, 18)
            cut.backgroundColor = paint.ground
            cut.isUserInteractionEnabled = false
            cuts.append(add(cut, barLeft + barWidth * CGFloat(index) / 10, barY))
        }
        flood.backgroundColor = paint.fill
        flood.frame = bar.frame
        flood.layer.cornerRadius = 8
        flood.isHidden = true
        flood.isUserInteractionEnabled = false
        addSubview(flood)
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinched)))
        game.sensors.onVolume = { [weak self] _, _ in if self?.move == .volume { self?.remembered() } }
        game.sensors.watchVolume(true)
        show()
    }

    override func closed() {
        super.closed()
        game.sensors.onVolume = nil
        game.sensors.watchVolume(false)
    }

    override func woke(after nap: TimeInterval) { game.sensors.watchVolume(true) }

    // MARK: One memory after the other

    private func prop<V: UIView>(_ view: V, _ x: CGFloat, _ y: CGFloat) -> V {
        props.append(view)
        add(view, x, y)
        view.beat(1.25, 0.3)
        return view
    }

    private func show() {
        since = time
        (calm, held) = (0, 0)
        let low = below + 6
        switch move {
        case .press: button = prop(key("+", "key") { [unowned self] in self.remembered() }, W / 2, low)
        case .swipe: _ = prop(symbol("arrow.right", 54, paint.fill), W / 2, low)
        case .hold: button = prop(key("+", "key") {}, W / 2, low)
        case .number, .nothing: break
        case .stretch: _ = prop(symbol("arrow.left.and.right", 54, paint.fill), W / 2, low)
        case .volume where game.sensors.hasMotion: _ = prop(symbol("music.note", 54, paint.fill), W / 2, low)
        case .stand where game.sensors.hasMotion: _ = prop(symbol("iphone.landscape", 60, paint.fill), W / 2, low)
        // Without its sensor, a memory is a mere button
        case .volume, .stand: button = prop(key("+", "key") { [unowned self] in self.remembered() }, W / 2, low)
        case .leak:
            let hole = UIView().sized(26, 26)
            hole.backgroundColor = paint.ground
            hole.layer.borderColor = paint.ink.cgColor
            hole.layer.borderWidth = 3
            hole.layer.cornerRadius = 13
            hole.isUserInteractionEnabled = false
            _ = prop(hole, leak.x, leak.y).named("hole")
        case .pour:
            cuts.forEach { $0.isHidden = true }
            bar.set(100)
            flood.isHidden = false
            bringSubviewToFront(flood)
        }
    }

    private var leak: CGPoint { CGPoint(x: barLeft + barWidth * 0.8, y: barY) }

    private func remembered() {
        guard let next = Move(rawValue: move.rawValue + 1) else { return }
        for view in props { view.removeFromSuperview() }
        props = []
        button = nil
        number.transform = .identity
        forgetClues()
        tap(.medium)
        move = next
        filled = Double(next.rawValue) * 10
        show()
    }

    override func tick(_ dt: Double) {
        // The longer one hesitates, the plainer the drawing
        let t = time - since, size = CGFloat(1 + min(1, t / 8))
        let wave = CGFloat(sin(t * 5)), base = Double(move.rawValue) * 10
        switch move {
        case .press, .pour: break
        case .swipe: props.first?.transform = .init(translationX: wave * 14 * size, y: 0)
        case .hold:
            if button?.isHighlighted == true {
                held += dt
                bar.set(base + min(1, held / 1.2) * 10)
                if held >= 1.2 { remembered() }
            } else if held > 0 {
                held = 0
                bar.set(base)
            } else {
                props.first?.transform = .init(scaleX: 1 - (1 + wave) * 0.03 * size, y: 1 - (1 + wave) * 0.03 * size)
            }
        case .number: number.transform = .init(scaleX: 1 + (1 + wave) * 0.05 * size, y: 1 + (1 + wave) * 0.05 * size)
        case .stretch: props.first?.transform = .init(scaleX: 1 + (1 + wave) * 0.15 * size, y: 1)
        case .volume: props.first?.transform = .init(translationX: 0, y: wave * 7 * size)
        case .stand:
            if game.sensors.hasMotion { props.first?.transform = .init(rotationAngle: (1 + wave) * .pi / 4) }
            if isStanding { remembered() }
        case .nothing:
            // Only the bar moves, by itself, as long as it is left alone
            calm += dt
            bar.set(base + min(1, calm / 3) * 10)
            if calm >= 3 { remembered() }
        case .leak:
            let isOn = finger.map { $0.distance(to: leak) < 48 } ?? false
            held = isOn ? held + dt : 0
            props.first?.transform = .init(scaleX: 1 + CGFloat(held) * 0.7, y: 1 + CGFloat(held) * 0.7)
            drip += dt
            if !isOn && drip > 0.22 { drip = 0; drop() }
            if held > 0.9 { remembered() }
        }
    }

    private func drop() {
        let drop = UIView().sized(9, 9)
        drop.backgroundColor = paint.fill
        drop.layer.cornerRadius = 4.5
        drop.isUserInteractionEnabled = false
        add(drop, leak.x, leak.y + 16)
        UIView.animate(withDuration: 0.7, delay: 0, options: .curveEaseIn, animations: { drop.center.y = self.H + 20 }, completion: { _ in drop.removeFromSuperview() })
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard move == .stand else { standing = nil; return }
        let standing = standing ?? Standing(motion)
        self.standing = standing
        isStanding = standing.share(motion) > 0.9
    }

    // MARK: Fingers

    override func touched(_ p: CGPoint) {
        guard move == .nothing else { return }
        if calm > 0.3 { shake() }
        calm = 0
    }

    override func down(_ p: CGPoint) {
        (from, finger) = (p, p)
        guard move == .number else { return }
        if number.frame.insetBy(dx: -30, dy: -24).contains(p) { remembered() } else { number.hop() }
    }

    override func move(_ p: CGPoint) {
        finger = p
        guard move == .pour, let from else { return }
        let far = whole.insetBy(dx: -10, dy: -10), share = min(1, abs(p.y - from.y) / 170)
        func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * share }
        let small = bar.frame
        flood.frame = CGRect(x: between(small.minX, far.minX), y: between(small.minY, far.minY), width: between(small.width, far.width), height: between(small.height, far.height))
        if share >= 1 { filled = 100 }
    }

    override func up(_ p: CGPoint) {
        defer { from = nil; finger = nil }
        guard let from else { return }
        if move == .swipe, p.x - from.x > 40, abs(p.y - from.y) < p.x - from.x { remembered() }
        if move == .pour { UIView.animate(withDuration: 0.2) { self.flood.frame = self.bar.frame } }
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) { if question == nil { stretched(pinch.scale) } }

    func stretched(_ scale: CGFloat) { if move == .stretch && scale > 1.5 { remembered() } }

    // MARK: The end of the game

    /// Every colour of the game passes over the screen, and the hundred stays.
    override func overflowScreen() {
        let look = game.progress.look, middle = CGPoint(x: whole.midX, y: whole.midY)
        clipsToBounds = false
        number.layer.zPosition = 95
        number.textColor = look == .full ? paint.ink : paint.onFill
        number.set("100")
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0) {
            self.number.center = middle
            self.number.transform = .init(scaleX: 1.9, y: 1.9)
        }
        for wave in 0..<14 {
            let own = look.paint(wave + 1), band = UIView().sized(whole.width, 2)
            band.backgroundColor = look == .full ? own.ground : look == .mono && wave % 2 == 0 ? paint.pale : own.fill
            band.center = middle
            band.isHidden = true
            band.layer.zPosition = 91
            addSubview(band)
            let wait = 0.1 + Double(wave) * 0.15
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                guard let self, self.superview != nil else { return }
                band.isHidden = false
                Sounds.shared.play(.step, share: 0.7, degree: wave % 7)
                self.tap()
                UIView.animate(withDuration: 0.32, delay: 0, options: .curveEaseIn) { band.bounds.size.height = self.whole.height + 4 }
            }
        }
    }
}

/// Two balls that mirror each other, and two holes that only take them together: a wall sets them right.
final class Level101: Level {
    private static let radius: CGFloat = 17
    private struct Ball { let view: UIView; var at: CGPoint }
    /// Where each ball is: how far from the mirror, and how low. The left one, then the right one.
    private var balls: [Ball] = []
    private var room = CGSize.zero
    private var top: CGFloat = 0
    private let gap: CGFloat = 14
    private var holes: [UIView] = []
    private var last: CGPoint?
    private var side = 0
    private var isIn = false
    private var hole: CGPoint { CGPoint(x: room.width * 0.6, y: room.height * 0.42) }

    override func build() {
        top = barY + 34
        room = CGSize(width: barWidth / 2 - gap, height: H - 24 - top)
        for side in 0...1 {
            let box = UIView().sized(room.width, room.height)
            box.layer.borderColor = paint.line.cgColor
            box.layer.borderWidth = 3
            box.layer.cornerRadius = Level101.radius + 3
            box.isUserInteractionEnabled = false
            let middle = place(CGPoint(x: room.width / 2, y: room.height / 2), side)
            add(box, middle.x, middle.y)
            let ring = UIView().sized(46, 46)
            ring.layer.borderColor = paint.ink.cgColor
            ring.layer.borderWidth = 3
            ring.layer.cornerRadius = 23
            ring.isUserInteractionEnabled = false
            holes.append(add(ring, place(hole, side).x, place(hole, side).y))
        }
        let mirror = Shape(stroke: paint.mid, width: 3)
        mirror.shape.lineDashPattern = [2, 9]
        mirror.draw { $0.move(to: CGPoint(x: self.W / 2, y: self.top)); $0.addLine(to: CGPoint(x: self.W / 2, y: self.H - 24)) }
        add(mirror, 0, 0)
        for (side, share) in [CGPoint(x: 0.26, y: 0.24), CGPoint(x: 0.76, y: 0.74)].enumerated() {
            let view = UIView().sized(Level101.radius * 2, Level101.radius * 2).named("ball\(side)")
            view.backgroundColor = paint.fill
            view.layer.cornerRadius = Level101.radius
            view.isUserInteractionEnabled = false
            let at = CGPoint(x: room.width * share.x, y: room.height * share.y), shown = place(at, side)
            balls.append(Ball(view: add(view, shown.x, shown.y), at: at))
        }
    }

    private func place(_ p: CGPoint, _ side: Int) -> CGPoint { CGPoint(x: W / 2 + (gap + p.x) * (side == 0 ? -1 : 1), y: top + p.y) }

    override func down(_ p: CGPoint) {
        last = p
        side = p.x < W / 2 ? 0 : 1
        if !isIn { balls[side].view.beat(1.2) }
    }

    override func move(_ p: CGPoint) {
        guard let last, !isIn else { return }
        self.last = p
        let away = (p.x - last.x) * (side == 0 ? -1 : 1), edge = Level101.radius + 3
        for index in balls.indices {
            balls[index].at.x = (balls[index].at.x + away).clamped(edge, room.width - edge)
            balls[index].at.y = (balls[index].at.y + p.y - last.y).clamped(edge, room.height - edge)
            balls[index].view.center = place(balls[index].at, index)
        }
        let near = balls.map { $0.at.distance(to: hole) < 15 }
        for (ring, isNear) in zip(holes, near) { ring.layer.borderWidth = isNear ? 8 : 3 }
        filled = near.contains(true) ? 50 : 0
        guard near == [true, true] else { return }
        isIn = true
        tap(.medium)
        for (index, ball) in balls.enumerated() {
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0) {
                ball.view.center = self.place(self.hole, index)
                ball.view.transform = .init(scaleX: 1.35, y: 1.35)
            }
        }
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    override func up(_ p: CGPoint) { last = nil }
}

/// The bar is behind a fence, and is seen by its gaps alone, as in those pictures that move under a grid: slid along,
/// the fence makes it flow and fill. The right way fills it, the other one empties it, too far empties it again; held
/// full for an instant, the fence comes down.
final class Level102: Level {
    /// How far the fence goes to fill the bar, and how far it can go either way.
    static let full: CGFloat = 240, range: ClosedRange<CGFloat> = -52...390
    /// How full the bar looks at first, and how far from full the fence may be for it to look so.
    private static let start: CGFloat = 0.16, ease: CGFloat = 15
    /// The fence is heavy: a finger in a hurry leaves it behind, and its gaps never flicker.
    private static let fastest: CGFloat = 460
    private static let holding = 0.6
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
        let before = Int((Level102.range.upperBound + 20) / pitch) + 1, boards = before + Int((W - Level102.range.lowerBound + 20) / pitch) + 2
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
            if abs(self.goal - Level102.full) < Level102.ease * 1.7 { self.goal = Level102.full }
        }
        fence.onStep = { [unowned self] way in
            let next = self.goal + way * Level102.full / 10, isPassing = (self.goal - Level102.full) * (next - Level102.full) < 0
            self.rested = 0
            self.head(for: isPassing || abs(next - Level102.full) < 1 ? Level102.full : next)
        }
        lay()
    }

    private func head(for x: CGFloat) {
        guard !isOpen else { return }
        let to = x.clamped(Level102.range.lowerBound, Level102.range.upperBound)
        if to != x && to != goal { tap() }
        goal = to
        fence.accessibilityValue = "\(Int((Level102.level(goal) * 100).rounded())) %"
    }

    /// How full the bar is, from 0 to 1, with the fence there.
    static func level(_ shift: CGFloat) -> CGFloat {
        let slope = (1 - start) / (full - ease), away = abs(shift - full)
        return (1 - max(0, away - ease) * slope).clamped(0, 1)
    }

    /// How high the water is drawn at this place of the bar, from 0 to 1, with the fence there.
    private func height(_ x: CGFloat, _ shift: CGFloat, _ isBehind: Bool) -> CGFloat {
        let level = Level102.level(shift), edge = level * (barWidth + Level102.front)
        let share = ((edge - x) / Level102.front).clamped(0, 1), body = share * share * (3 - 2 * share)
        // One wave goes by every two boards; they die down in a bar that is full
        let swell = min(1, (1 - level) * 5), turn = (x / Level102.wave - shift / pitch / 2) * 2 * .pi
        let ripple = isBehind ? sin(turn + 2.4) * 0.13 + 0.05 : sin(turn) * 0.15 - 0.13
        return (body * (1 + ripple * swell)).clamped(0, 1)
    }

    override func tick(_ dt: Double) {
        guard !isOpen else { return }
        let step = Level102.fastest * CGFloat(dt)
        shift += (goal - shift).clamped(-step, step)
        rested = fence.isHeld ? 0 : rested + dt
        let isFull = abs(shift - Level102.full) <= Level102.ease
        // Sways by itself: enough for the bar to shimmer
        if !fence.isHeld && !isFull && rested > 0.6 && abs(goal - shift) < 9 {
            let calm = CGFloat(min(1, (rested - 0.6) / 1.2)), rest = goal + CGFloat(sin((rested - 0.6) * 1.9)) * 7 * calm
            shift = rest
        }
        held = isFull ? held + dt : max(0, held - dt)
        lay()
        // The last hundredth is for the fence to come down
        filled = min(99, Double(Level102.level(abs(goal - shift) < 9 && !fence.isHeld ? goal : shift) * 100))
        if held > Level102.holding { open() }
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

private extension UIBezierPath {
    func addEllipse(_ rect: CGRect) { append(UIBezierPath(ovalIn: rect)) }
}
