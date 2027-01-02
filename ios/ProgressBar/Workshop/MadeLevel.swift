import UIKit

extension Thing {
    static func image(_ sign: String) -> UIImage? { UIImage(systemName: sign + ".fill") ?? UIImage(systemName: sign) ?? (sign == "arrowshape.right" ? UIImage(systemName: "arrow.right") : nil) }
}

extension Paint {
    func colour(_ tint: Thing.Tint) -> UIColor {
        switch tint {
        case .fill: return fill
        case .ink: return ink
        case .mid: return mid
        case .line: return line
        case .ground: return ground
        }
    }
}

/// One thing of a made level, drawn as it is at this instant.
final class ThingView: UIView {
    let thing: Thing
    private let paint: Paint
    private var content: UIView?
    private var shown: Machine.State?
    private var gait = Gait(), age = Crayon.awake
    var onActivate: (() -> Void)?

    init(_ thing: Thing, _ paint: Paint) {
        self.thing = thing
        self.paint = paint
        super.init(frame: .zero)
        sized(CGFloat(thing.w), CGFloat(thing.h))
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityTraits = thing.kind == .button ? .button : [.sign, .actor].contains(thing.kind) ? .image : .staticText
        named("thing\(thing.id)")
        switch thing.kind {
        case .bar: content = Bar(paint)
        case .number, .words, .button:
            let label = Text("", thing.kind == .words ? Fonts.medium(20) : Fonts.heavy(20), .clear)
            label.numberOfLines = 1
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.2
            label.baselineAdjustment = .alignCenters
            content = label
        case .sign:
            let image = UIImageView()
            image.contentMode = .scaleAspectFit
            content = image
        case .actor:
            content = Picture(paint, .zero) { [unowned self] in
                guard let now = self.shown else { return }
                Crayon(on: $0, time: self.age).actor(thing.words, now.mood, size: CGFloat(min(now.w, now.h)), self.gait)
            }
        case .box, .disc: break
        }
        if let content { content.isAccessibilityElement = false; addSubview(content) }
    }

    required init?(coder: NSCoder) { nil }

    override func accessibilityActivate() -> Bool { onActivate?(); return onActivate != nil }

    func show(_ state: Machine.State, on canvas: CGSize, ghost: Bool = false) {
        guard state != shown else { return }
        let isResized = shown?.w != state.w || shown?.h != state.h
        shown = state
        if isResized {
            sized(CGFloat(state.w), CGFloat(state.h))
            content?.frame = bounds.insetBy(dx: thing.kind == .button ? 10 : 0, dy: 0)
            let least = CGFloat(min(state.w, state.h))
            layer.cornerRadius = thing.kind == .button ? min(20, least / 2) : thing.kind == .box ? min(8, least / 2) : thing.kind == .disc ? least / 2 : 0
            if let label = content as? Text { label.font = label.font.withSize(CGFloat(state.h) * (thing.kind == .button ? 0.36 : 0.86)) }
            if let picture = content as? Picture {
                // An ear may stick out
                picture.area = CGRect(x: -least * 0.6, y: -least * 0.6, width: least * 1.2, height: least * 1.2)
                picture.sized(picture.area.width, picture.area.height).at(bounds.midX, bounds.midY)
            }
            (content as? UIImageView)?.preferredSymbolConfiguration = .init(pointSize: CGFloat(state.h) * 0.8, weight: .bold)
        }
        transform = CGAffineTransform(rotationAngle: CGFloat(state.turn) * .pi / 180).scaledBy(x: thing.isMirrored ? -1 : 1, y: 1)
        at(CGFloat(state.x) / 1000 * canvas.width, CGFloat(state.y) / 1000 * canvas.height)
        isHidden = state.isHidden && !ghost
        alpha = state.isHidden ? 0.3 : 1
        let colour = paint.colour(state.tint)
        switch thing.kind {
        case .bar:
            (content as? Bar)?.dye(colour)
            (content as? Bar)?.set(state.value)
            accessibilityLabel = text("w_bar")
            accessibilityValue = "\(Int(state.value)) %"
        case .number, .words, .button:
            let words = thing.kind == .number ? String(Int(state.value.rounded())) : Words.read(state.words), label = content as? Text
            label?.text = words
            label?.textColor = thing.kind == .button ? (state.tint == .fill ? paint.onFill : paint.ground) : colour
            accessibilityLabel = words
            if thing.kind == .button { backgroundColor = colour }
        case .sign:
            let image = content as? UIImageView
            image?.image = Thing.image(thing.words)
            image?.tintColor = colour
            accessibilityLabel = text("w_sign")
        case .actor:
            (content as? Picture)?.setNeedsDisplay()
            accessibilityLabel = text("w_actor_\(thing.words)") + ", " + text("w_mood_\(state.mood.rawValue)").lowercased()
        case .box, .disc:
            backgroundColor = colour
            accessibilityLabel = text("w_\(thing.kind.rawValue)")
        }
    }

    /// A character breathes, walks and looks around, one more instant.
    func live(_ machine: Machine, _ dt: Double) {
        guard thing.kind == .actor, let state = machine.states[thing.id], !state.isHidden else { return }
        func middle(_ id: Int) -> CGPoint { let frame = machine.frame(id); return CGPoint(x: frame.midX, y: frame.midY) }
        age += CGFloat(dt)
        gait.follow(state, at: middle(thing.id), isMirrored: thing.isMirrored, to: machine.world.finger ?? state.goal.map(middle), now: machine.time, dt)
        (content as? Picture)?.setNeedsDisplay()
    }

    /// A whole level, still, at the size of the canvas.
    static func picture(_ recipe: Recipe, _ paint: Paint, _ canvas: CGSize, ghost: Bool = false) -> [ThingView] {
        let roams = recipe.things
        var recipe = recipe
        for index in recipe.things.indices { recipe.things[index].roam = .no }
        let machine = Machine(recipe, canvas: canvas)
        return roams.compactMap { thing in
            let view = ThingView(thing, paint)
            machine.states[thing.id].map { view.show($0, on: canvas, ghost: ghost) }
            return view
        }
    }
}

/// Plays a made level. It is none of the hundred: it counts for no achievement, no token and no run.
final class MadeLevel: Screen {
    let recipe: Recipe
    let machine: Machine
    private let onEnd: (Bool) -> Void
    private let colourWon: UIColor?
    /// Which one of a chain.
    private let rank: (now: Int, of: Int)?
    private var views: [ThingView] = []
    private var backdrop: Picture?, age = Crayon.awake, drawn: CGFloat = 0
    private var isOver = false, wonFor = 0.0, waited = 0.0
    private var ear = KnockEar()
    private var lastShake = -1.0, lastTouch = -1.0, turned = 0.0, falling = 0.0, darkFor = 0.0
    private var lastMotion: TimeInterval?
    private var lastMinute: Int?
    private var torn: Set<Int> = []
    private var leader: UITouch?, isLifted = false
    private var lastTap = (time: -1.0, place: CGPoint.zero), spread: CGFloat?
    private var lastForce = SIMD3<Double>()
    private var fingers: [UITouch: (thing: Int?, from: CGPoint, grip: CGPoint)] = [:]

    /// `onEnd` is told whether it was won.
    init(_ game: Game, _ recipe: Recipe, from colour: UIColor? = nil, rank: (now: Int, of: Int)? = nil, onEnd: @escaping (Bool) -> Void) {
        colourWon = colour
        self.rank = rank
        self.recipe = recipe
        self.onEnd = onEnd
        machine = Machine(recipe, canvas: Screen.canvas(for: game.size))
        // Always in colour: in the other looks two of its tints are the same, and a level may play with them
        super.init(game, place: recipe.colour, look: .colour)
    }

    required init?(coder: NSCoder) { nil }

    private var usesVolume: Bool { recipe.uses([.volumeUp, .volumeDown, .loudest]) }
    /// Where a finger may come from the edge of the screen, the phone waits for a second one.
    override var edges: UIRectEdge {
        var edges: UIRectEdge = []
        for thing in recipe.things where thing.loose != .no || recipe.uses([.press, .held, .over]) {
            let y = CGFloat(thing.y) / 1000 * H, x = CGFloat(thing.x) / 1000 * W
            if y - CGFloat(thing.h) / 2 < 10 { edges.insert(.top) }
            if y + CGFloat(thing.h) / 2 > H - 10 { edges.insert(.bottom) }
            if x - CGFloat(thing.w) / 2 < 10 { edges.insert(.left) }
        }
        return edges
    }
    override var usesMotion: Bool { recipe.uses(When.ofMotion) || recipe.rolls }

    /// What a level needs and this device lacks, for a word of warning.
    static func lacks(_ recipe: Recipe, on sensors: Sensors) -> [When.Kind] {
        When.Kind.allCases.filter { kind in
            guard recipe.uses([kind]) else { return false }
            if When.onlyAndroid.contains(kind) { return true }
            if kind == .north { return !sensors.hasCompass }
            if kind == .near { return UIDevice.current.userInterfaceIdiom == .pad }
            return kind != .still && When.ofMotion.contains(kind) && !sensors.hasMotion
        } + (recipe.does([.readNorth]) && !sensors.hasCompass ? [.north] : []) + (recipe.rolls && !sensors.hasMotion ? [.tiltLeft] : [])
    }

    override func opened() {
        backdrop = recipe.backdrop(paint, CGSize(width: W, height: H)) { [unowned self] in self.age }
        backdrop.map(addSubview)
        views = ThingView.picture(recipe, paint, CGSize(width: W, height: H))
        for view in views {
            addSubview(view)
            let id = view.thing.id
            view.onActivate = { [unowned self] in
                // Who cannot hold a finger down presses once to hold, and once more to let go
                let holds = self.recipe.uses([.held])
                if self.machine.world.held.contains(id) { self.release(id) } else { self.press(id); if !holds { self.release(id) } }
            }
        }
        if let colourWon { reveal(from: colourWon, at: views.first { $0.thing.kind == .bar }?.center.y) }
        let back = add(BackSign(self), 28, 32)
        back.layer.zPosition = 70
        back.onPress = { [unowned self] in self.onEnd(self.isOver) }
        if !recipe.clue.isEmpty {
            let sign = HelpSign(paint)
            sign.onPress = { [unowned self] in
                self.ask(Words.read(self.recipe.clue), [self.key("OK", "ok") { [unowned self] in self.dismissQuestion() }])
            }
            add(sign, W - 34, 34).layer.zPosition = 70
        }
        // A level may be spoilt for good, by who made it or by who plays it
        let again = add(AgainSign(paint), 76, 32)
        again.layer.zPosition = 70
        again.onPress = { [unowned self] in self.restart() }
        if let rank {
            let words = Text("\(rank.now)/\(rank.of)", .monospacedDigitSystemFont(ofSize: 13, weight: .heavy), paint.ink).fit()
            words.alpha = 0.6
            words.isUserInteractionEnabled = false
            add(words, W / 2, 14).layer.zPosition = 60
        }
        // Comes in as the levels of the game do
        for view in views where !view.isHidden {
            let shown = view.alpha
            view.alpha = 0
            UIView.animate(withDuration: 0.32, delay: 0, options: .allowUserInteraction) { view.alpha = shown }
        }
        // What the speaker plays, the phone would feel as a knock; and nobody wants a win at full volume
        let isQuiet = recipe.uses([.knock]), isLoud = recipe.uses([.volumeUp, .loudest])
        Sounds.shared.level = { [weak self] in isQuiet && self?.isOver != true ? 0 : isLoud ? ($0 == .win ? 0.25 : 0) : 1 }
        game.sensors.onMotion = { [weak self] in self?.feel($0, $1) }
        if usesMotion {
            game.sensors.startMotion(compass: recipe.uses([.north]) || recipe.does([.readNorth]))
            UIApplication.shared.isIdleTimerDisabled = true
        }
        game.sensors.onVolume = { [weak self] step, highest in
            self?.machine.world.isLoudest = highest
            if self?.question == nil { self?.machine.post(step > 0 ? .volumeUp : .volumeDown) }
        }
        if usesVolume { game.sensors.watchVolume(true) }
        if recipe.uses([.plugged]) { game.sensors.watchBattery(true) }
        if recipe.uses([.near]) { game.sensors.watchProximity(true) }
    }

    override func closed() {
        Sounds.shared.level = nil
        game.sensors.onMotion = nil
        game.sensors.onVolume = nil
        game.sensors.stopMotion()
        game.sensors.watchVolume(false)
        game.sensors.watchBattery(false)
        game.sensors.watchProximity(false)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The same level from its beginning, without leaving it.
    private func restart() {
        guard !isOver, question == nil else { return }
        fingers = [:]
        machine.startAgain()
        for view in views where !view.isHidden { view.beat(1.06, 0.2) }
        buzz(.light)
    }

    override func woke(after nap: TimeInterval) {
        if usesVolume { game.sensors.watchVolume(true) }
        machine.world.away = nap
        machine.post(.comeBack)
    }

    override func slept() { darkFor = 0 }

    override func advance(_ dt: Double) {
        // As large as the screen, it is not drawn again at each frame
        age += CGFloat(dt)
        if age - drawn > 0.08 { drawn = age; backdrop?.setNeedsDisplay() }
        if isOver {
            let before = wonFor
            wonFor += dt
            // The joy of a character goes on meanwhile
            for view in views { view.live(machine, dt) }
            if before < 0.26 && wonFor >= 0.26 { overflow() }
            if before < 0.58 && wonFor >= 0.58 { onEnd(true) }
            return
        }
        guard question == nil else { return }
        // How the phone is held is to be known before the level opens
        waited += dt
        if usesMotion, game.sensors.hasMotion, lastMotion == nil, waited < 0.5 { return }
        machine.world.still += dt
        machine.world.isPlugged = game.sensors.isPlugged
        machine.world.isNear = game.sensors.isNear
        machine.world.brightness = game.sensors.brightness
        // Going to the background, the phone tries both modes to take its pictures: only a lasting change counts
        let isDark = window?.traitCollection.userInterfaceStyle == .dark
        darkFor = isDark == machine.world.isDark ? 0 : darkFor + dt
        if darkFor > 0.15 || machine.time == 0 { machine.world.isDark = isDark }
        machine.world.seconds = Calendar.current.component(.second, from: Date())
        let minute = Calendar.current.component(.minute, from: Date())
        if let last = lastMinute, last != minute { machine.post(.minute) }
        lastMinute = minute
        let before = machine.states
        machine.tick(dt)
        // A tap shorter than a frame was seen all the same
        if isLifted || fingers.isEmpty && machine.world.finger != nil { isLifted = false; point(nil) }
        sing(before)
        for effect in machine.effects { feel(effect) }
        machine.effects = []
        // Torn from the finger that held it
        for id in machine.dropped { for (touch, one) in fingers where one.thing == id { fingers[touch] = (nil, one.from, one.grip); release(id) } }
        torn = machine.dropped
        machine.dropped = []
        let canvas = CGSize(width: W, height: H)
        for view in views { machine.states[view.thing.id].map { view.show($0, on: canvas) }; view.live(machine, dt) }
        if machine.isWon { win() }
    }

    /// The bars sing as those of the game do.
    private func sing(_ before: [Int: Machine.State]) {
        for thing in recipe.things where thing.kind == .bar && machine.states[thing.id]?.isHidden == false {
            guard let old = before[thing.id]?.value, let new = machine.states[thing.id]?.value, new - old >= 5, new < 100 else { continue }
            Sounds.shared.play(.step, degree: Sounds.degree(new))
            return
        }
    }

    private func feel(_ effect: Machine.Effect) {
        switch effect {
        case .fail:
            Sounds.shared.play(.fail)
            views.forEach { $0.shakeSideways() }
            buzz()
        case .sound(let tune): play(tune)
        case .buzz: buzz()
        }
    }

    private func play(_ tune: Step.Tune) {
        switch tune {
        case .hint: Sounds.shared.play(.hint)
        case .step: Sounds.shared.play(.step)
        case .token: Sounds.shared.play(.token)
        case .knock: Sounds.shared.play(.knock)
        case .ring: Sounds.shared.play(.ring)
        case .click: Sounds.shared.play(.click)
        case .drop: Sounds.shared.play(.drop)
        case .slice: Sounds.shared.play(.slice)
        case .peel: Sounds.shared.play(.peel)
        case .net: Sounds.shared.play(.net)
        case .purr: Sounds.shared.play(.purrActive)
        }
    }

    private func buzz(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        // The phone would take it for a knock
        lastTouch = machine.time
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private func win() {
        isOver = true
        dismissQuestion()
        Sounds.shared.play(.win)
        buzz(.heavy)
        // As the game does: the bar swells, or all there is when there is none
        let bars = views.filter { $0.thing.kind == .bar && !$0.isHidden }
        for view in bars.isEmpty ? views.filter({ !$0.isHidden }) : bars { view.beat(1.12, 0.26) }
    }

    /// The colour of the level covers the screen: from its bar, or else as a disc from what made it won.
    private func overflow() {
        let curtain = UIView()
        curtain.backgroundColor = paint.fill
        curtain.layer.zPosition = 90
        addSubview(curtain)
        clipsToBounds = false
        if let bar = views.first(where: { $0.thing.kind == .bar && !$0.isHidden }) {
            curtain.frame = bar.frame
            curtain.layer.cornerRadius = min(bar.bounds.height / 2, 8)
            UIView.animate(withDuration: 0.26, delay: 0, options: .curveEaseIn) { curtain.frame = self.whole; curtain.layer.cornerRadius = 0 }
        } else {
            let from = views.first { $0.thing.id == machine.winner && !$0.isHidden }?.center ?? CGPoint(x: W / 2, y: H / 2)
            // Wide enough for the furthest corner
            let far = [CGPoint(x: whole.minX, y: whole.minY), CGPoint(x: whole.maxX, y: whole.minY), CGPoint(x: whole.minX, y: whole.maxY), CGPoint(x: whole.maxX, y: whole.maxY)].map(from.distance).max() ?? W
            curtain.sized(2 * far, 2 * far).at(from.x, from.y)
            curtain.layer.cornerRadius = far
            curtain.transform = CGAffineTransform(scaleX: 0.01, y: 0.01)
            UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn) { curtain.transform = .identity }
        }
    }

    // MARK: Motion

    private func feel(_ motion: Motion, _ now: TimeInterval) {
        let dt = lastMotion.map { (now - $0).clamped(0, 0.05) } ?? 0, time = machine.time
        lastMotion = now
        let change = motion.force - lastForce
        lastForce += change * 0.2
        if (change * change).sum() > 0.003 { machine.world.still = 0 }
        machine.world.up = motion.held
        machine.world.heading = motion.heading ?? machine.world.heading
        guard !isOver, question == nil, time > 0.3 else { return }
        let force = length(motion.force)
        if force > 1.8 && time - lastShake > 0.12 { lastShake = time; machine.post(.shake) }
        let wasFalling = falling
        falling = force < 0.5 ? falling + dt : 0
        if wasFalling <= 0.08 && falling > 0.08 { machine.post(.drop) }
        // An eighth of a turn at a time
        turned -= motion.spin * dt
        machine.world.turned -= motion.spin * dt * 180 / .pi
        if abs(turned) > .pi / 4 { machine.post(turned > 0 ? .turnRight : .turnLeft); turned = 0 }
        if ear.hear(motion, dt, at: time, isDeaf: time - lastTouch < 0.35) != nil { machine.post(.knock) }
    }

    // MARK: Fingers

    override func felt(_ touches: Set<UITouch>) { machine.world.still = 0; lastTouch = machine.time }

    /// What lies on top at this point; the small ones are as easy to touch as the others.
    func thing(at p: CGPoint) -> Int? {
        views.last { !$0.isHidden && isOn($0, p) }?.thing.id
    }

    private func isOn(_ view: ThingView, _ p: CGPoint) -> Bool {
        let room = view.bounds
        return room.insetBy(dx: min(0, (room.width - 44) / 2), dy: min(0, (room.height - 44) / 2)).contains(view.convert(p, from: self))
    }

    func press(_ id: Int?) {
        guard !isOver, question == nil else { return }
        machine.world.still = 0
        machine.post(.tap, id)
        guard let id else { return }
        machine.world.held.insert(id)
        machine.post(.press, id)
        guard let view = views.first(where: { $0.thing.id == id }), view.thing.kind == .button else { return }
        Sounds.shared.touched()
        view.beat(0.92, 0.18)
    }

    func release(_ id: Int?) {
        guard let id else { return }
        machine.world.held.remove(id)
        machine.post(.release, id)
    }

    /// One finger less on it: it is let go with the last one.
    private func lift(_ id: Int?) {
        if !fingers.values.contains(where: { $0.thing == id }) { release(id) }
    }

    /// Whether it was just taken out of the finger.
    func isTorn(_ id: Int) -> Bool { torn.contains(id) }

    func drag(_ id: Int?, to centre: CGPoint) {
        guard let id, !isOver, question == nil, let way = recipe.thing(id)?.loose, way != .no else { return }
        let now = machine.frame(id)
        machine.move(id, to: CGPoint(x: way == .upAndDown ? now.midX : centre.x, y: way == .across ? now.midY : centre.y))
    }

    /// Where the finger is, nil once it is lifted.
    func point(_ p: CGPoint?) {
        machine.world.finger = p
        machine.world.over = p.map { p in Set(views.filter { !$0.isHidden && isOn($0, p) }.map(\.thing.id)) } ?? []
        // Something small may be crossed between two frames
        for id in machine.world.over { machine.crossed(id) }
    }

    func swipe(_ from: CGPoint, _ to: CGPoint) {
        guard question == nil else { return }
        let x = to.x - from.x, y = to.y - from.y
        guard max(abs(x), abs(y)) > 40 else { return }
        machine.post(abs(x) > abs(y) ? (x > 0 ? .swipeRight : .swipeLeft) : y > 0 ? .swipeDown : .swipeUp)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Those that fall on a question end here too
        guard question == nil, !isOver else { return }
        for touch in touches {
            let p = touch.location(in: self), id = thing(at: p), frame = id.map(machine.frame) ?? .zero
            fingers[touch] = (id, p, CGPoint(x: p.x - frame.midX, y: p.y - frame.midY))
            press(id)
            // What follows the finger follows the first one
            if leader == nil { leader = touch }
            if leader === touch { point(p) }
            // Twice at the same place
            if machine.time - lastTap.time < 0.35, p.distance(to: lastTap.place) < 50 { machine.post(.doubleTap); lastTap.time = -1 } else { lastTap = (machine.time, p) }
        }
        spread = gap
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let one = fingers[touch] else { continue }
            drag(one.thing, to: touch.location(in: self) - one.grip)
            if leader === touch { point(touch.location(in: self)) }
        }
        if let spread, let gap {
            if gap > spread * 1.4 { machine.post(.pinchOut); self.spread = gap }
            if gap < spread / 1.4 { machine.post(.pinchIn); self.spread = gap }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let one = fingers.removeValue(forKey: touch) else { continue }
            lift(one.thing)
            // Dragging something is no swipe
            if (recipe.thing(one.thing)?.loose ?? .no) == .no { swipe(one.from, touch.location(in: self)) }
        }
        spread = gap
        if let leader, touches.contains(leader) { self.leader = nil; isLifted = true }
        // `advance` lifts it, once the rules have seen it
    }

    /// How far apart two fingers are.
    private var gap: CGFloat? {
        let places = fingers.keys.map { $0.location(in: self) }
        return places.count == 2 ? max(20, places[0].distance(to: places[1])) : nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { lift(fingers.removeValue(forKey: touch)?.thing) }
        if let leader, touches.contains(leader) { self.leader = nil; point(nil) }
    }
}
