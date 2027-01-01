import UIKit

/// The whole game in one bar: ten gestures learnt long ago, then the bar is the player's to pour over the screen. Each is
/// shown as the level it was learnt in, in small.
///
/// HARDCORE: ten memories of that mode, by its rules: see `HardFinale`. One fuse for all.
final class GrandFinale: Level {
    enum Move: Int, CaseIterable { case press, swipe, hold, number, stretch, volume, stand, nothing, leak, pour }

    private(set) var move = Move.press
    private var since = 0.0
    private var props: [UIView] = []
    private var cuts: [UIView] = []
    private var button: Key?
    private var from: CGPoint?, finger: CGPoint?
    private var calm = 0.0, held = 0.0
    private var standing: Standing?
    private var isStanding = false
    private let flood = UIView()
    override var fuse: Double { 110 }
    /// What is asked for, in the HARDCORE mode, and its picture, or that of the level remembered.
    private(set) lazy var memories = HardFinale(fall: { [unowned self] in self.fall() }, tap: { [unowned self] in self.tap() })
    private var picture: Picture!
    private var age: CGFloat = 0, rolled: CGFloat = 0, spread: CGFloat = 0

    override var usesMotion: Bool { true }
    override var patience: Double { since + super.patience }
    override var ending: Double { 3 }
    override var overflow: CGRect { flood.frame }

    /// The clue of the level the gesture comes from.
    override func hint(_ rank: Int) -> String {
        rank == 1 ? super.hint(1) : ["hint_1_1", "hint_4_2", "hint_12_2", "hint_19_2", "hint_22_2", "hint_17_2", "hint_11_2", "hint_20_2", "hint_41_2", "hint_87_2"][move.rawValue]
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
        picture = Picture(self, CGRect(x: -W / 2, y: -26, width: W, height: H - barY + 26), behind: false) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        if isHard { return }
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinched)))
        game.sensors.onVolume = { [weak self] _, _ in if self?.move == .volume { self?.remembered() } }
        game.sensors.watchVolume(true)
        show()
    }

    override func closed() {
        super.closed()
        if isHard { return }
        game.sensors.onVolume = nil
        game.sensors.watchVolume(false)
    }

    override func woke(after nap: TimeInterval) { if !isHard { game.sensors.watchVolume(true) } }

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
        (rolled, spread) = (0, 0)
        let low = below + 6
        switch move {
        case .press: button = prop(key("+", "key") { [unowned self] in self.remembered() }, W / 2, low)
        case .hold: button = prop(key("+", "key") {}, W / 2, barY + HardFinale.y)
        // Without its sensor, a memory is a mere button
        case .volume where !game.sensors.hasMotion, .stand where !game.sensors.hasMotion: button = prop(key("+", "key") { [unowned self] in self.remembered() }, W / 2, low)
        case .swipe, .number, .stretch, .volume, .stand, .nothing: break
        case .leak:
            // Where it is, for who looks for it
            let hole = UIView().sized(26, 26)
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

    /// The level it comes from, in small.
    private func paint(_ crayon: Crayon) {
        if isHard { memories.paint(crayon); return }
        let y = HardFinale.y, t = CGFloat(time - since), beat = max(0, sin(age * 5)) * (0.3 + 0.7 * ((t - 3) / 4).clamped(0, 1))
        switch move {
        case .swipe: crayon.smallLane(0, y, -1, rolled + (rolled > 0 ? 0 : beat * 0.08), 0)
        case .hold: crayon.petrolButton(0, y, min(1, CGFloat(held) / 1.2), button?.isHighlighted == true ? 1 : 0)
        case .stretch:
            let half = 34 + 100 * spread + beat * 10
            crayon.smallAccordion(0, y, half)
            for side in [-1, 1] as [CGFloat] { chevron(crayon, side * (half + 66 + beat * 6), y, side > 0 ? 0 : 180) }
        case .volume where game.sensors.hasMotion:
            crayon.smallRadio(0, y, 0.3 + beat * 0.4, 0)
            chevron(crayon, 150, y - 6 - beat * 10, -90)
        case .stand where game.sensors.hasMotion: crayon.smallRocket(0, y, (1 - cos(t * 2.4)) / 2)
        case .nothing: crayon.plainKey(0, y, "+", crayon.fill.faded(0.6), 1)
        case .leak: crayon.smallLeak(leak.x - W / 2, 176, held > 0 ? 1 : 0, CGFloat(held) / 0.9)
        case .press, .number, .volume, .stand, .pour: break
        }
    }

    private func chevron(_ crayon: Crayon, _ x: CGFloat, _ y: CGFloat, _ turn: CGFloat) {
        crayon.at(x, y, turn: turn) { crayon.trace(crayon.through(-5, -11, 6, 0, -5, 11, isClosed: false), paint.ink, 5) }
    }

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
        age += CGFloat(dt)
        picture.redraw()
        if isHard { climb(dt); return }
        // The longer one hesitates, the plainer the drawing
        let t = time - since, size = CGFloat(1 + min(1, t / 8))
        let wave = CGFloat(sin(t * 5)), base = Double(move.rawValue) * 10
        switch move {
        case .press, .pour: break
        case .swipe:
            if rolled > 0 { rolled = min(1, rolled + CGFloat(dt) / 0.25) }
            if rolled == 1 { remembered() }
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
        case .stretch, .volume: break
        case .stand: if isStanding { remembered() }
        case .nothing:
            // Only the bar moves, by itself, as long as it is left alone
            calm += dt
            bar.set(base + min(1, calm / 3) * 10)
            if calm >= 3 { remembered() }
        case .leak:
            let isOn = finger.map { $0.distance(to: leak) < 48 } ?? false
            held = isOn ? held + dt : 0
            if held > 0.9 { remembered() }
        }
    }

    /// In the HARDCORE mode, which has no clue and no sensor.
    private func climb(_ dt: Double) {
        guard memories.step(CGFloat(dt)) else {
            if memories.memory != .pull { bar.set(Double(memories.index) * 10 + Double(min(1, memories.done)) * 10); return }
            let up = barY - 8 - whole.minY, low = whole.maxY - barY - 8
            flood.frame = CGRect(x: bar.frame.minX, y: barY - 8 - up * memories.sides[0], width: barWidth, height: 16 + up * memories.sides[0] + low * memories.sides[1])
            return
        }
        if memories.memory == .pull && memories.done >= 0.999 { filled = 100; return }
        filled = Double(memories.index) * 10
        guard memories.memory == .pull else { return }
        cuts.forEach { $0.isHidden = true }
        bar.set(100)
        clipsToBounds = false
        flood.isHidden = false
        bringSubviewToFront(flood)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        guard move == .stand, !isHard else { standing = nil; return }
        let standing = standing ?? Standing(motion)
        self.standing = standing
        isStanding = standing.share(motion) > 0.9
    }

    // MARK: Fingers

    override func touched(_ p: CGPoint) {
        guard move == .nothing, !isHard else { return }
        if calm > 0.3 { shake() }
        calm = 0
    }

    private func seen(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x - W / 2, y: p.y - barY) }

    override func down(_ p: CGPoint) {
        if isHard { memories.down(seen(p)); return }
        (from, finger) = (p, p)
        guard move == .number else { return }
        if number.frame.insetBy(dx: -30, dy: -24).contains(p) { remembered() } else { number.hop() }
    }

    override func move(_ p: CGPoint) {
        if isHard { memories.move(seen(p)); return }
        finger = p
        guard move == .pour, let from else { return }
        let far = whole.insetBy(dx: -10, dy: -10), share = min(1, abs(p.y - from.y) / 170)
        func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * share }
        let small = bar.frame
        flood.frame = CGRect(x: between(small.minX, far.minX), y: between(small.minY, far.minY), width: between(small.width, far.width), height: between(small.height, far.height))
        if share >= 1 { filled = 100 }
    }

    override func up(_ p: CGPoint) {
        if isHard { memories.up(seen(p)); return }
        defer { from = nil; finger = nil }
        guard let from else { return }
        if move == .swipe, p.x - from.x > 40, abs(p.y - from.y) < p.x - from.x { rolled = max(rolled, 0.01) }
        if move == .pour { UIView.animate(withDuration: 0.2) { self.flood.frame = self.bar.frame } }
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) { if question == nil { stretched(pinch.scale) } }

    func stretched(_ scale: CGFloat) {
        guard move == .stretch && !isHard else { return }
        spread = ((scale - 1) / 0.5).clamped(0, 1)
        if scale > 1.5 { remembered() }
    }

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
