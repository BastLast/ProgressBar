import UIKit

/// The whole game in one bar: ten gestures learnt long ago, then the bar is the player's to pour over the screen.
final class GrandFinale: Level {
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
