import UIKit

/// A level: one progress bar, and its own way of filling it. `build` draws what is its own, `tick` makes it live.
class Level: Screen {
    let id: Int
    let place: Int
    let bar: Bar
    let number: Text
    /// Where the bar is, and the middle of what is under it.
    let barY: CGFloat, barLeft: CGFloat, barWidth: CGFloat, below: CGFloat
    private let colourWon: UIColor?
    private let curtain = UIView()
    private(set) var isWon = false
    /// Whether it has just been lost, in the HARDCORE mode: it is about to start again.
    private(set) var isFallen = false
    var isEnded: Bool { isWon || isFallen }
    private var isFirstWin = true
    /// How long the level has been played, questions and naps apart.
    private(set) var time = 0.0
    private var lastMistake = -1.0
    /// Whether it is played against the clock, as part of a run.
    let inRun: Bool
    private let clock: Text
    /// Whether it is the level of the game, or its version of the HARDCORE mode.
    let mode: Mode
    /// Whether it starts again after a fall: nothing then comes in, all is already there.
    let startsOver: Bool

    required init(_ game: Game, id: Int, from colour: UIColor? = nil, mode: Mode = .base, startsOver: Bool = false) {
        self.id = id
        self.mode = mode
        self.startsOver = startsOver
        place = (Levels.order.firstIndex(of: id) ?? 0) + 1
        colourWon = colour
        let look = game.progress.look, paint = mode.isHard ? Hardcore.paint(place, look) : look.paint(place), size = Screen.canvas(for: game.size)
        inRun = !mode.isHard && game.run.isPlaying(id)
        clock = Text("", .monospacedDigitSystemFont(ofSize: 13, weight: .heavy), paint.ink)
        bar = Bar(paint)
        number = Text(String(place), Fonts.heavy(100), paint.ink, kern: -4)
        number.accessibilityTraits = .header
        number.accessibilityIdentifier = "number"
        bar.accessibilityIdentifier = "bar"
        barY = (size.height * 0.428).rounded()
        barLeft = size.width * 0.07
        barWidth = size.width * 0.86
        below = barY + (size.height - barY) / 2
        super.init(game, place: place, paint: paint)
        add(bar.sized(barWidth, 16), W / 2, barY)
        add(number.fit(), W / 2, barY / 2 + 2)
    }

    required init?(coder: NSCoder) { nil }

    /// Where a number in the top left corner starts: past the camera, for the phone that has it there.
    var cornerLeft: CGFloat {
        let insets = game.view.window?.safeAreaInsets ?? .zero
        guard let camera = CameraHole.cutout(in: game.size, insets: insets, onTheLeft: insets.left > insets.right) else { return barLeft }
        let isInTheCorner = camera.middle.x < game.size.width / 2 && camera.middle.y < game.size.height / 4
        return isInTheCorner ? max(barLeft, (camera.middle.x + camera.size.width / 2) / max(0.1, game.size.width / W) + 12) : barLeft
    }

    // MARK: What a level is made of

    func build() {}
    func tick(_ dt: Double) {}
    /// A finger on what is neither a key nor a grip.
    func down(_ p: CGPoint) {}
    func move(_ p: CGPoint) {}
    func up(_ p: CGPoint) {}
    /// Any finger landing anywhere on the screen, even on a key.
    func touched(_ p: CGPoint) {}
    func moved(_ motion: Motion, _ dt: Double) {}
    var usesCompass: Bool { false }
    /// How loud a noise may be, from 0 to 1: none that would tell the solution, nor spoil what the phone is feeling.
    func loudness(of sound: Sounds.Name) -> Float { 1 }
    /// Which text tells the clue of this rank, from 1.
    func hint(_ rank: Int) -> String { "hint_\(id)_\(rank)" }
    /// How far the clues stay from the end of the bar, for who is there.
    var cluesAway: CGFloat { 0 }
    /// How long someone searches before being offered a clue.
    var patience: Double { 60 }
    /// Whether it takes something the player may not have at hand: it can then be passed over soon, and for free.
    var needsAnObject: Bool { false }
    /// Whether reading a clue is help: not where asking for it is the level.
    var isClueHelp: Bool { true }
    /// How long the win lasts before the next level.
    var ending: Double { 0.56 }
    /// How low the clues may come: down to the bar, where there is nothing else above it.
    var clueFloor: CGFloat { bar.isHidden || bar.frame.minY < 40 ? barY : min(barY, bar.frame.minY) }
    /// What covers the screen once the level is won: the bar, unless it is hidden.
    var overflow: CGRect { bar.frame }

    // MARK: Its hard version

    var isHard: Bool { mode.isHard }
    /// A number of the level, as it is in the game and as it is in the HARDCORE mode.
    func hard<T>(_ base: T, _ hard: T) -> T { isHard ? hard : base }
    /// Seconds to win the hard version, once its fuse is lit.
    var fuse: Double { Hardcore.fuse }
    /// A level where one counts in one's head has none: it would tell the time. What ends such a level is its own rule.
    var hasFuse: Bool { true }
    /// What leaving the hard version does, once it was touched.
    enum WhenLeft { case falls, burns, waits }
    /// Leaving is a fall; but where leaving is the level or its tool, the fuse only burns meanwhile, or waits.
    var whenLeft: WhenLeft { .falls }
    /// Whether the phone trembles at a fall: not where the hand is listening to it.
    var isFallFelt: Bool { true }
    /// Where the level writes down what it has to remember: those of the two modes never mix.
    var progress: Progress { isHard ? game.hard.progress : game.progress }

    /// The fault of a hard level: it starts again at once. The level is over from here on: whatever else goes wrong in
    /// the same instant does not count. Does nothing in the game itself.
    func fall() { drop(counts: time > Hardcore.grace) }

    // MARK: The bar

    /// How full the bar is; reaching 100 wins the level.
    var filled: Double = 0 {
        didSet {
            if isEnded { filled = oldValue; return }
            filled = filled.clamped(0, 100)
            if filled - oldValue >= 5 { swell() }
            sing(from: oldValue)
            bar.set(filled)
            if filled >= 99.99 { win() }
        }
    }

    /// The last note heard: a bar that hesitates around one does not repeat it.
    private var note = 0

    /// Climbs with the bar: a clear step always sings, what fills little by little only when it reaches a new note.
    private func sing(from before: Double) {
        let degree = Sounds.degree(filled), isStep = filled - before >= 5
        if filled * 7 / 100 <= Double(note - 1) { note = degree }
        // What a level opens with is no step, and the end is for `win`
        guard time > 0, filled < 99.99, filled > before, isStep || degree > note else { if time == 0 { note = degree }; return }
        note = degree
        step(degree, isStep ? 1 : 0.6)
    }

    /// What a step sounds like, where the level has a noise of its own for it.
    func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.step, share: share, degree: degree) }

    /// Empties the bar with a shake, so a mistake is felt as one.
    func fail() {
        guard !isEnded else { return }
        if isHard { fall(); return }
        if filled > 0 { shake() }
        filled = 0
    }

    /// What a mistake is: every one shakes something, and counts once even when it shakes two.
    func shake(_ view: UIView? = nil) {
        if !isEnded && question == nil && time != lastMistake {
            lastMistake = time
            if !isHard { game.achievements.mistake() }
            Sounds.shared.play(.fail)
        }
        (view ?? bar).shakeSideways()
        tap(.medium)
    }

    func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        lastTap = time
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private var lastTap = -1.0
    /// Whether a step of the bar is felt: not where the hand has something else to feel, nor where the phone would feel itself.
    var isStepFelt: Bool { true }

    /// The bar thickens for an instant when it takes a step.
    private func swell() {
        if isStepFelt && time > 0 && lastTap != time { tap() }
        let swell = CAKeyframeAnimation(keyPath: "transform.scale.y")
        swell.values = [1, 2.2, 1]
        swell.duration = 0.2
        bar.layer.add(swell, forKey: "swell")
    }

    // MARK: Time

    private var waiting: [(at: Double, action: () -> Void)] = []

    /// Does something later, unless the level is won meanwhile.
    func after(_ seconds: Double, _ action: @escaping () -> Void) { waiting.append((time + seconds, action)) }
    func forget() { waiting.removeAll() }

    private var idles: [(view: UIView, move: (Double) -> CGAffineTransform)] = []

    /// A slow movement of a view, to hint at the gesture.
    func idle(_ view: UIView, _ move: @escaping (Double) -> CGAffineTransform) { idles.append((view, move)) }

    private var wonFor = 0.0
    private var step = 0

    override func advance(_ dt: Double) {
        if isWon {
            wonFor += dt
            if step == 0 && wonFor >= 0.26 { step = 1; overflowScreen() }
            if step == 1 && wonFor >= ending + (isTokenBack ? 1 : isHeatNew ? 0.55 : 0) { step = 2; goOn(or: isHard ? nil : game.progress.afterWinning(id, isFirst: isFirstWin), from: paint.fill) }
            return
        }
        if inRun {
            game.run.tick(dt)
            clock.set(Run.write(game.run.elapsed))
        }
        if mode == .climb { game.hard.tick(dt) }
        if isFallen { rest(dt); return }
        if !isHard && watchSearch(dt) || question != nil { return }
        time += dt
        burn(dt)
        if isFallen { return }
        // Early in the game, and never later on: the menu sees to it for who is further
        if !isHard && !inRun && (2...5).contains(place) && time > 0.5 { offerGameCentre(); if question != nil { return } }
        if time > 0.35 { for idle in idles { idle.view.transform = idle.move(time - 0.35) } }
        let due = waiting.filter { $0.at <= time }
        waiting.removeAll { $0.at <= time }
        for one in due where !isEnded { one.action() }
        if !isEnded { tick(dt) }
        if isHard { if !isEnded { showHardWayOut() }; return }
        if time > 0.5 { showCluesAgain() }
        if needsAnObject && time > 15 && helpSign == nil && clues == nil && !isWon { showWayOut() }
        if time > (inRun ? min(15, patience) : max(3, patience - searchedBefore)) && helpSign == nil && !isWon { offerHelp() }
    }

    /// The run goes on with its next level, whatever would follow otherwise.
    private func goOn(or id: Int?, from colour: UIColor? = nil) {
        switch mode {
        case .climb: game.climb(from: isHeatNew ? nextFill : colour)
        case .practice:
            game.show(LevelChoice(game, isPractice: true))
            if let colour { game.screen.reveal(from: colour) }
        case .base: if inRun { game.playRun(from: colour) } else { game.play(id, from: colour) }
        }
    }

    // MARK: Coming and going

    override func opened() {
        Sounds.shared.level = { [weak self] in self?.loudness(of: $0) ?? 1 }
        Sounds.shared.isLow = isHard
        if isHard {
            layFuse()
        } else {
            _ = searchedBefore
            game.achievements.open(id)
        }
        // What the drawing shows, for who hears the screen rather than see it
        let scene = text("scene\(id)")
        if scene != "scene\(id)" {
            let drawing = UIView(frame: CGRect(x: barLeft, y: barY + 20, width: barWidth, height: H - barY - 30))
            drawing.isUserInteractionEnabled = false
            drawing.isAccessibilityElement = true
            drawing.accessibilityTraits = .image
            drawing.accessibilityLabel = scene
            insertSubview(drawing, at: 0)
        }
        build()
        bar.layoutIfNeeded()
        // The way back to the menu, but where finding the way back is the level
        if id != 33 {
            let back = add(BackSign(self), 28, 32)
            back.layer.zPosition = 70
            // To the list, for who chose the level there
            back.onPress = { [unowned self] in
                switch self.mode {
                case .climb: self.game.menu()
                case .practice: self.game.show(LevelChoice(self.game, isPractice: true))
                case .base: self.inRun ? self.game.menu() : self.game.back()
                }
            }
        }
        if inRun {
            // Small, on the ground of the screen: whatever the level draws, it can be read
            clock.set(Run.write(game.run.elapsed))
            clock.backgroundColor = paint.ground
            clock.textAlignment = .center
            clock.isAccessibilityElement = false
            // Beside the way back, where no level writes its number
            add(clock.sized(78, 18).named("clock"), 102, 14).layer.zPosition = 60
        }
        curtain.isUserInteractionEnabled = false
        curtain.isHidden = true
        curtain.layer.zPosition = 90
        addSubview(curtain)
        // The colour of the level just won shrinks back into a bar, then the rest comes in
        if let colourWon {
            curtain.backgroundColor = colourWon
            curtain.isHidden = false
            curtain.frame = whole
            clipsToBounds = false
            UIView.animate(withDuration: 0.26, delay: 0, options: .curveEaseOut, animations: {
                self.curtain.frame = CGRect(x: self.barLeft, y: self.bar.center.y, width: self.barWidth, height: 0)
            }, completion: { _ in
                guard !self.isWon else { return }
                self.curtain.isHidden = true
                self.clipsToBounds = true
            })
        }
        for view in subviews where !startsOver && view !== curtain && view !== bar && !(view is BackSign) && !(view is Fuse) && view.alpha == 1 {
            view.alpha = 0
            UIView.animate(withDuration: 0.32, delay: 0, options: .allowUserInteraction) { view.alpha = 1 }
        }
        game.sensors.onMotion = { [weak self] in self?.feel($0, $1) }
        game.sensors.startMotion(compass: usesCompass)
        if usesMotion { UIApplication.shared.isIdleTimerDisabled = true }
    }

    override func closed() {
        leftAlone()
        Sounds.shared.isLow = false
        Sounds.shared.level = nil
        flushSearch()
        if inRun { game.run.save() }
        game.sensors.onMotion = nil
        game.sensors.stopMotion()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The full bar is the reward of the game: it is given time to be seen, then overflows.
    private func win() {
        isWon = true
        if inRun { game.run.leave(id, isPassedOver: false) }
        dismissQuestion()
        helpSign?.removeFromSuperview()
        clues?.removeFromSuperview()
        flushSearch()
        Sounds.shared.play(.win)
        tap(.heavy)
        bar.set(100)
        number.beat(1.15, 0.26)
        if isHard { winHard(); return }
        // Then the token comes back
        isTokenBack = game.progress.skipped[id] == .token
        if isTokenBack { DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in self?.showToken() } }
        game.achievements.win(id, hinted: isHinted, searched: game.progress.searched(id))
        isFirstWin = !game.progress.won.contains(id)
        game.progress.win(id)
    }

    private var isTokenBack = false

    /// Over the colour of the win.
    private func showToken() {
        Sounds.shared.play(.token)
        let words = Text(text("code_good"), Fonts.heavy(36), paint.onFill).fit(W - 110)
        add(words, W / 2, H / 2).layer.zPosition = 92
        words.pop()
    }

    /// The bar covers the screen, by the curtain or as the level draws it.
    func overflowScreen() {
        curtain.backgroundColor = paint.fill
        curtain.frame = overflow
        curtain.layer.cornerRadius = 8
        curtain.isHidden = false
        bringSubviewToFront(curtain)
        clipsToBounds = false
        UIView.animate(withDuration: 0.26, delay: 0, options: .curveEaseIn) {
            self.curtain.frame = self.whole
            self.curtain.layer.cornerRadius = 0
        }
        if isHeatNew { showNextHeat() }
    }

    // MARK: Motion

    private var lastMotion: TimeInterval?
    private var lastForce = SIMD3<Double>()

    private func feel(_ motion: Motion, _ now: TimeInterval) {
        let dt = lastMotion.map { (now - $0).clamped(0, 0.05) } ?? 0
        lastMotion = now
        let change = motion.force - lastForce
        lastForce = lastForce + change * 0.2
        if (change * change).sum() > 0.003 { still = 0 }
        faceDown = motion.up.z < -0.5
        if usesMotion && !isEnded && question == nil && time > 0.3 { moved(motion, dt) }
    }

    // MARK: Fingers

    private var finger: UITouch?

    override func felt(_ touches: Set<UITouch>) {
        still = 0
        calm = 0
        guard !isEnded, question == nil else { return }
        for touch in touches where touch.phase == .began { touched(touch.location(in: self)) }
        // Not the finger on the way back, nor one that the system takes away
        if isHard, touches.contains(where: { $0.phase == .ended && !wayBack.contains($0.location(in: self)) }) { begin() }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard finger == nil, question == nil, !isEnded, let touch = touches.first else { return }
        finger = touch
        down(touch.location(in: self))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger), !isEnded else { return }
        move(finger.location(in: self))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        if !isEnded { up(finger.location(in: self)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }

    // MARK: Help

    private(set) var helpSign: HelpSign?
    private(set) var clues: UIView?
    private(set) var rank = 0

    /// A player who has searched for a while is offered a clue, then the way out.
    func offerHelp() {
        guard helpSign == nil else { return }
        let sign = HelpSign(paint)
        sign.onPress = { [unowned self] in self.askForClue() }
        // Small and in a corner: it says that it has come
        after(0.4) { [weak sign] in sign?.hop(12, 0.5) }
        add(sign, barLeft + barWidth - 28, 34)
        sign.layer.zPosition = 80
        helpSign = sign
        sign.alpha = 0
        UIView.animate(withDuration: 0.32, delay: 0, options: .allowUserInteraction) { sign.alpha = 1 }
    }

    /// The way out alone, beside the sign that gives the clue.
    private func showWayOut() {
        offerHelp()
        let skip = SkipSign(self, room: 172)
        add(skip, barLeft + barWidth - 60 - skip.bounds.width / 2, 34).layer.zPosition = 80
        clues = skip
        skip.alpha = 0
        UIView.animate(withDuration: 0.32, delay: 0, options: .allowUserInteraction) { skip.alpha = 1 }
    }

    private var isBack = false, isQuiet = false

    /// Who comes back to a level finds the clues read there as they were left.
    private func showCluesAgain() {
        guard !isBack else { return }
        isBack = true
        let read = game.progress.cluesRead(id)
        guard isClueHelp, !inRun, !isWon, rank == 0, read > 0, !game.progress.won.contains(id) else { return }
        offerHelp()
        rank = min(read, Levels.hints(id)) - 1
        isQuiet = true
        help()
        isQuiet = false
    }

    /// Whether a clue was read since the level opened.
    private var isHinted = false
    /// How long it was searched the other times: who comes back to a level does not wait for the clues all over again.
    private lazy var searchedBefore = game.progress.won.contains(id) ? 0 : game.progress.searched(id)

    /// Starts the clues afresh, where what there is to do has changed.
    func forgetClues() {
        clues?.removeFromSuperview()
        helpSign?.removeFromSuperview()
        clues = nil
        helpSign = nil
        rank = 0
    }

    /// The player is teased before each clue; only a yes counts as having read it. One read already is shown again at once.
    private func askForClue() {
        guard isClueHelp, rank >= progress.cluesRead(id) else { help(); return }
        endEditing(true)
        ask(text(rank == 0 ? "hint_sure" : "hint_sure_again"), [
            key(text("keep_searching"), "stay") { [unowned self] in self.dismissQuestion() },
            key(text("hint_yes"), "hint_yes") { [unowned self] in self.dismissQuestion(); self.help() }
        ])
    }

    /// Shows the next clue.
    func help() {
        rank += 1
        isHinted = isHinted || isClueHelp
        if isClueHelp && !isQuiet && !isHard { game.achievements.readHint() }
        progress.read(rank, of: id)
        if !isQuiet { Sounds.shared.play(.hint) }
        clues?.removeFromSuperview()
        helpSign?.isHidden = true
        let box = Clues(), right = barLeft + barWidth - cluesAway, width: CGFloat = cluesAway > 0 ? 184 : 232
        // The ones before stay in sight, paler: each clue follows from the last. Not where the bar is too high for both
        var y: CGFloat = 0
        let texts = (1...rank).map { one in
            let clue = Text(text(hint(one)), Fonts.medium(14), paint.ink)
            clue.textAlignment = .right
            return clue.fit(width).named(one == rank ? "clue" : "clue_before")
        }
        let high = texts.reduce(10 + 44) { $0 + $1.bounds.height + 4 }
        for (one, clue) in zip(1...rank, texts) where one == rank || high < clueFloor {
            if one < rank { clue.alpha = 0.55 }
            box.addSubview(clue)
            clue.at(width - clue.bounds.width / 2, y + clue.bounds.height / 2)
            y += clue.bounds.height + 4
        }
        let skip = SkipSign(self, room: width)
        let isMore = Levels.hints(id) > rank, isLow = isMore && 10 + y + 40 + skip.bounds.height > clueFloor
        if isMore {
            let more = Link(text("more_help"), paint, size: 14, side: 0, height: 40).named("more")
            more.onPress = { [unowned self] in self.askForClue() }
            box.addSubview(more)
            // Beside the way out where there is no room above it
            more.at(width - more.bounds.width / 2 - (isLow ? skip.bounds.width + 20 : 0), y + (isLow ? skip.bounds.height / 2 : 20))
            if !isLow { y += 40 }
        }
        box.addSubview(skip)
        skip.at(width - skip.bounds.width / 2, y + skip.bounds.height / 2)
        box.sized(width, y + skip.bounds.height)
        // Legible over any scene: what is behind steps back
        let wide = (box.subviews.map { width - $0.frame.minX }.max() ?? width) + 10, back = UIView().sized(wide + 10, y + skip.bounds.height - 4)
        back.backgroundColor = paint.ground.withAlphaComponent(0.82)
        back.layer.cornerRadius = 14
        back.isUserInteractionEnabled = false
        box.insertSubview(back.at(width + 10 - back.bounds.width / 2, back.bounds.height / 2 - 4), at: 0)
        box.layer.zPosition = 80
        add(box, right - width / 2, 10 + box.bounds.height / 2)
        clues = box
        box.alpha = 0
        UIView.animate(withDuration: 0.32, delay: 0, options: .allowUserInteraction) { box.alpha = 1 }
        UIAccessibility.post(notification: .layoutChanged, argument: box.subviews.first { $0.accessibilityIdentifier == "clue" })
    }

    // MARK: Passing over

    fileprivate func askSkip(_ sign: UIView) {
        let progress = game.progress
        if isHard {
            ask(String(format: text("hard_skip"), game.hard.cost(id, isMissing: isMissing)), skipKeys())
            return
        }
        if inRun {
            ask(String(format: text("run_skip"), String(Run.write(Run.penalty).dropLast(2))), skipKeys())
            return
        }
        guard needsAnObject || progress.canSkip(id) else {
            sign.shakeSideways()
            tap(.medium)
            // The way to the first level that holds one
            var keys = [key(text("keep_searching"), "stay") { [unowned self] in self.dismissQuestion() }]
            if let place = Levels.order.firstIndex(where: { progress.skipped[$0] == .token && !progress.won.contains($0) }) {
                keys.append(key(String(format: text("go_to_level"), place + 1), "go_to_level") { [game] in game.play(Levels.order[place]) })
            }
            ask(text("no_token"), keys)
            return
        }
        let isBehind = progress.skipped[id] != nil || progress.won.contains(id)
        ask(isBehind ? text("skip") : offer, skipKeys())
    }

    /// What passing over the level costs.
    private var offer: String {
        let progress = game.progress
        return progress.skipCosts(id) && !needsAnObject ? String(format: text("skip_for_a_token"), progress.tokens) : text("skip_for_free")
    }

    private func skipKeys() -> [Key] {
        [key(text("keep_searching"), "stay") { [unowned self] in self.dismissQuestion() },
         key(text("skip_yes"), "leave") { [unowned self] in self.skip() }]
    }

    private func skip() {
        if isHard {
            isFallen = true
            dismissQuestion()
            Sounds.shared.play(.skip)
            game.hard.passOver(id, isMissing: isMissing)
            game.climb()
            return
        }
        let progress = game.progress
        guard progress.skip(id, isFree: needsAnObject) else { return }
        if inRun { game.run.leave(id, isPassedOver: true) }
        dismissQuestion()
        Sounds.shared.play(.skip)
        goOn(or: progress.after(id))
    }

    // MARK: The HARDCORE mode, whatever the level

    private lazy var burner = Fuse(paint)
    private lazy var fallSign = FallSign(paint)
    /// Seconds burnt, and since the fall.
    private var burnt = 0.0, restFor = 0.0
    /// Whether it was touched, or moved: until then it can be left for nothing.
    private var isBegun = false
    private var wayBack: CGRect { id == 33 ? .null : CGRect(x: 0, y: 4, width: 56, height: 56) }
    private lazy var fuseLasts = fuse * (UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning ? Hardcore.patient : 1)

    /// An achievement won in the middle of a level; there is none in the HARDCORE mode.
    func earn(_ achievement: Achievement) { if !isHard { game.achievements.earn(achievement) } }

    private func layFuse() {
        add(burner.sized(barWidth, 7), W / 2, 0).layer.zPosition = 65
        burner.isHidden = !hasFuse
        // It was left without being lost: by now the rest may have burnt too
        if mode == .climb { burnt = game.hard.takeBurnt(id, whileAway: whenLeft == .burns) }
        burn(0)
        guard mode == .climb else { return }
        fallSign.layer.zPosition = 60
        addSubview(fallSign)
        fallSign.set(game.hard.total, left: 63, 17)
    }

    private func burn(_ dt: Double) {
        guard isHard else { return }
        if time > Hardcore.grace && hasFuse { burnt += dt }
        // At the very top of the window, which a tablet has above its canvas
        burner.center = CGPoint(x: W / 2, y: whole.minY + 6)
        burner.set(1 - burnt / fuseLasts, dt)
        if filled > 0 { begin() }
        if burnt >= fuseLasts && dt > 0 { drop(counts: true) }
    }

    private func begin() {
        guard !isBegun, time > Hardcore.grace else { return }
        isBegun = true
        if mode == .climb && whenLeft == .falls { game.hard.begin(id) }
    }

    private func drop(counts: Bool) {
        guard isHard, !isEnded else { return }
        isFallen = true
        dismissQuestion()
        bar.drain()
        guard counts else { return }
        let sign = BreakSign(paint, over: whole, at: CGPoint(x: W / 2, y: barY))
        sign.layer.zPosition = 58
        addSubview(sign)
        sign.snap()
        Sounds.shared.playFall()
        if isFallFelt { tap(.heavy) }
        let sink = CAKeyframeAnimation(keyPath: "transform.translation.y")
        sink.values = [0, 10, 10, 0]
        sink.keyTimes = [0, 0.25, 0.5, 1]
        sink.duration = 0.4
        sink.isAdditive = true
        if !UIAccessibility.isReduceMotionEnabled { number.layer.add(sink, forKey: "sink") }
        guard mode == .climb else { return }
        game.hard.fall(id)
        fallSign.set(game.hard.total, left: 63, 17)
        fallSign.beat(1.3, 0.3)
        UIAccessibility.post(notification: .announcement, argument: fallSign.accessibilityLabel)
    }

    private func rest(_ dt: Double) {
        restFor += dt
        if restFor >= Hardcore.rest { game.play(id, mode: mode, startsOver: true) }
    }

    /// Off the screen, or the game off it.
    func leftAlone() {
        guard isHard, !isEnded, time > 0 else { return }
        guard whenLeft == .falls else {
            if mode == .climb { game.hard.keep(id, burnt: burnt) }
            return
        }
        guard isBegun else { return }
        isFallen = true
        if mode == .climb { game.hard.fall(id) }
    }

    func cameBack() {
        guard isHard, !isEnded, whenLeft != .falls else { return }
        if mode == .climb { burnt = game.hard.takeBurnt(id, whileAway: whenLeft == .burns) }
    }

    /// Whether what it takes is not at hand, rather than too hard.
    private var isMissing: Bool { needsAnObject && (game.hard.falls[id] ?? 0) < Hardcore.cap }

    /// After too many falls, or soon where something may be lacking.
    private func showHardWayOut() {
        guard mode == .climb, clues == nil, (game.hard.falls[id] ?? 0) >= Hardcore.cap && time > 0.5 || needsAnObject && time > Hardcore.missingAfter else { return }
        let skip = SkipSign(self, room: 172)
        add(skip, barLeft + barWidth - skip.bounds.width / 2, 34).layer.zPosition = 80
        clues = skip
        skip.alpha = 0
        UIView.animate(withDuration: 0.32, delay: 0, options: .allowUserInteraction) { skip.alpha = 1 }
    }

    private func winHard() {
        burner.isHidden = true
        if mode == .climb { game.hard.win(id) }
    }

    /// Whether the next level of the climb burns hotter.
    private var isHeatNew: Bool { mode == .climb && place < Levels.order.count && Hardcore.heat(place) != Hardcore.heat(place + 1) && game.progress.look != .mono }
    private var nextFill: UIColor { Hardcore.paint(place + 1, game.progress.look).fill }

    /// Over the colour of the win, that of the levels to come: the only reward on the way.
    private func showNextHeat() {
        let next = UIView(frame: CGRect(x: whole.minX, y: bar.center.y, width: whole.width, height: 0))
        next.backgroundColor = nextFill
        next.isUserInteractionEnabled = false
        next.layer.zPosition = 91
        next.layer.opacity = UIAccessibility.isReduceMotionEnabled ? 0 : 1
        addSubview(next)
        UIView.animate(withDuration: 0.4, delay: 0.3, options: .curveEaseInOut) {
            next.frame = self.whole
            next.layer.opacity = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard self?.window != nil else { return }
            Sounds.shared.play(.token)
            self?.tap(.heavy)
        }
    }

    /// Since a touch or a movement, since a touch, and what is not saved yet.
    private var still = 0.0, calm = 0.0, unsaved = 0.0
    private(set) var faceDown = false

    /// Counts the time spent searching, a phone forgotten on a table apart, and asks who is stuck.
    private func watchSearch(_ dt: Double) -> Bool {
        still += dt
        calm += dt
        guard question == nil else { return false }
        if still < 60 { unsaved += dt }
        if unsaved >= 5 { flushSearch() }
        // At a quiet moment, on a screen that can be seen
        guard calm > 2, unsaved == 0, !faceDown, !game.sensors.isNear, game.progress.shouldAsk(id) else { return false }
        endEditing(true)
        game.progress.asked(id)
        ask(text("stuck") + "\n" + offer, skipKeys())
        return true
    }

    private func flushSearch() {
        if unsaved > 0 && !isHard { game.progress.search(id, for: unsaved) }
        unsaved = 0
    }
}

/// Lets through the touches that fall between its texts.
private final class Clues: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit === self ? nil : hit
    }
}

final class HelpSign: UIControl {
    var onPress: (() -> Void)?
    let sign: Text

    init(_ paint: Paint) {
        sign = Text("?", Fonts.heavy(26), paint.ink).fit()
        super.init(frame: .zero)
        sized(56, 56)
        addSubview(sign)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = text("help")
        named("help")
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() { super.layoutSubviews(); sign.at(bounds.midX, bounds.midY) }
    @objc private func pressed() { onPress?() }
    override func accessibilityActivate() -> Bool { onPress?(); return true }
}

/// The way out. What it costs is told by the question that follows.
private final class SkipSign: UIControl {
    private unowned let level: Level

    init(_ level: Level, room: CGFloat) {
        self.level = level
        super.init(frame: .zero)
        let words = Text(text("skip"), Fonts.medium(14), level.paint.ink)
        words.numberOfLines = 1
        words.adjustsFontSizeToFitWidth = true
        words.minimumScaleFactor = 0.6
        words.fit(room)
        sized(words.bounds.width, 44)
        addSubview(words)
        words.at(words.bounds.width / 2, 22)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = text("skip")
        named("skip")
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    @objc private func pressed() { level.askSkip(self) }
}

/// A level played by swiping, anywhere on the screen.
class SwipeLevel: Level {
    private var from: CGPoint?
    /// How far the finger has pulled, from where it was put down; 0 without a finger.
    private(set) var pull: CGFloat = 0

    func swiped(_ toTheRight: Bool) {}

    override func down(_ p: CGPoint) { from = p }
    override func move(_ p: CGPoint) { if let from { pull = p.x - from.x } }

    override func up(_ p: CGPoint) {
        guard let from else { return }
        self.from = nil
        pull = 0
        let x = p.x - from.x
        if abs(x) > abs(p.y - from.y), abs(x) > 40 { swiped(x > 0) }
    }
}
