import UIKit

/// A screen of the game. It is drawn on a canvas at least 760 wide and 400 high, enlarged to the size of the
/// device: the same level is as comfortable on a small iPhone as on a large iPad. It is always wider than high, and
/// lies in the middle of a window that is not: an iPad held upright, or sharing its screen.
class Screen: UIView {
    let paint: Paint
    /// The size of the canvas.
    let W: CGFloat, H: CGFloat
    /// How much the canvas is enlarged on this device.
    fileprivate(set) var zoom: CGFloat = 1
    unowned let game: Game

    /// The place of the level whose colour this screen wears; 0 is the menu.
    init(_ game: Game, place: Int = 0, look: Look? = nil, paint: Paint? = nil) {
        self.game = game
        self.paint = paint ?? (look ?? game.progress.look).paint(place)
        let canvas = Screen.canvas(for: game.size)
        W = canvas.width
        H = canvas.height
        super.init(frame: CGRect(origin: .zero, size: canvas))
        backgroundColor = self.paint.ground
        isMultipleTouchEnabled = true
        isOpaque = true
        clipsToBounds = true
    }

    required init?(coder: NSCoder) { nil }

    static func canvas(for size: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0 else { return CGSize(width: 840, height: 400) }
        let scale = min(size.width / 760, size.height / 400)
        return CGSize(width: min(920, size.width / scale), height: min(570, size.height / scale))
    }

    /// The whole window, seen from the canvas.
    var whole: CGRect { superview.map { convert($0.bounds, from: $0) } ?? bounds }

    /// What to leave free on each side for a camera in the screen: on both, as the phone may be turned round.
    var margin: CGFloat {
        let insets = game.view.safeAreaInsets
        return max(8, max(insets.left, insets.right) / max(0.1, game.size.width / W) - 4)
    }

    /// A finger beside the canvas is on the level too: some are played from the edges of the screen.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { true }

    /// Called at each frame while the screen is shown.
    func advance(_ dt: Double) {}
    /// The colour of a level just won, which covers everything, closes into a line and lets this screen be seen.
    func reveal(from colour: UIColor, at y: CGFloat? = nil) {
        let curtain = UIView(frame: whole)
        curtain.backgroundColor = colour
        curtain.isUserInteractionEnabled = false
        curtain.layer.zPosition = 95
        addSubview(curtain)
        clipsToBounds = false
        UIView.animate(withDuration: 0.32, delay: 0, options: .curveEaseOut, animations: {
            curtain.frame = CGRect(x: self.W * 0.07, y: y ?? self.H / 2, width: self.W * 0.86, height: 0)
        }, completion: { [weak self] _ in
            curtain.removeFromSuperview()
            self?.clipsToBounds = true
        })
    }

    /// Called once in place.
    func opened() {}
    func closed() {}
    /// Every touch, wherever it falls.
    func felt(_ touches: Set<UITouch>) {}
    func woke(after nap: TimeInterval) {}
    func slept() {}
    /// Whether it is played with the way the phone is held.
    var usesMotion: Bool { false }
    /// The edges of the screen it is played with, where the system must wait.
    var edges: UIRectEdge { [] }

    @discardableResult
    func add<V: UIView>(_ view: V, _ x: CGFloat, _ y: CGFloat) -> V {
        addSubview(view)
        return view.at(x, y)
    }

    @discardableResult
    func title(_ string: String, _ size: CGFloat, _ x: CGFloat, _ y: CGFloat, width: CGFloat = 1000, on: UIView? = nil) -> Text {
        let title = Text(string, Fonts.heavy(size), paint.ink, kern: size >= 40 ? -size * 0.04 : 0).fit(width)
        (on ?? self).addSubview(title)
        return title.at(x, y)
    }

    @discardableResult
    func words(_ string: String, _ size: CGFloat, _ x: CGFloat, _ y: CGFloat, width: CGFloat = 1000, on: UIView? = nil) -> Text {
        let words = Text(string, Fonts.medium(size), paint.ink).fit(width)
        (on ?? self).addSubview(words)
        return words.at(x, y)
    }

    /// Side by side, shrunk together when a language is too long for the screen.
    @discardableResult
    func row(_ views: [UIView], gap: CGFloat, y: CGFloat, width: CGFloat? = nil, on: UIView? = nil) -> UIView {
        let box = UIView(), all = views.reduce(0) { $0 + $1.bounds.width } + gap * CGFloat(views.count - 1)
        let high = views.map(\.bounds.height).max() ?? 0
        box.sized(all, high)
        var x: CGFloat = 0
        for view in views {
            box.addSubview(view)
            view.at(x + view.bounds.width / 2, high / 2)
            x += view.bounds.width + gap
        }
        let room = width ?? W - 110
        if all > room { box.transform = CGAffineTransform(scaleX: room / all, y: room / all) }
        (on ?? self).addSubview(box)
        return box.at((on?.bounds.width ?? W) / 2, y)
    }

    func key(_ title: String, _ name: String, _ action: @escaping () -> Void) -> Key {
        let key = Key(title, paint).named(name)
        key.onPress = action
        return key
    }

    /// The two cards of the menu and of the end screen, side by side.
    func cards(y: CGFloat, first: [UIView] = []) -> UIView { row(first + [achievements(), crownicles()], gap: 16, y: y) }

    /// What comes next for who knows all the levels.
    func hardcore() -> UIView {
        let card = card(symbol("flame.fill", 24, Hardcore.paint(1, game.progress.look).fill), Hardcore.name, text("hard_short") + " ›", paint.ink) { [game] in
            game.hard.isOn = true
            game.menu()
        }
        card.layer.borderWidth = 1
        card.layer.borderColor = paint.line.cgColor
        return card.named("hardcore")
    }

    /// Painted as the keys are, not to be missed: it turns Game Center on if need be, then shows the list.
    private func achievements() -> UIView {
        let done = Achievement.allCases.filter { game.achievements.steps($0) == $0.steps }.count
        let words = text("achievements").replacingOccurrences(of: "›", with: "\(done)/\(Achievement.allCases.count) ›")
        let sign: String
        if #available(iOS 16, *) { sign = "trophy.fill" } else { sign = "rosette" }
        let card = card(symbol(sign, 24, paint.onFill), "Game Center", words, paint.onFill) { [unowned self] in
            self.game.achievements.isOn ? self.game.achievements.list(from: self.game, self.listed) : self.game.achievements.turnOn(from: self.game) { [weak self] connected in
                if connected, let self { self.game.achievements.list(from: self.game, self.listed) } else { self?.listed(false) }
            }
        }
        card.backgroundColor = paint.fill
        return card.named("cup")
    }

    /// The one time Game Center is proposed. Nothing of Apple starts before a yes.
    func offerGameCentre() {
        guard game.achievements.isToOffer, question == nil else { return }
        game.achievements.offered()
        ask(text("game_center_offer"), [
            key(text("game_center_no"), "offer_no") { [unowned self] in self.dismissQuestion() },
            key(text("game_center_yes"), "offer_yes") { [unowned self] in
                self.dismissQuestion()
                self.game.achievements.turnOn(from: self.game) { [weak self] in self?.listed($0) }
            }
        ])
    }

    func listed(_ isConnected: Bool) {
        guard !isConnected, superview != nil else { return }
        ask(text("game_center_silent"), [key("OK", "ok") { [unowned self] in self.dismissQuestion() }])
    }

    private func crownicles() -> UIView {
        let card = card(UIImageView(image: UIImage(named: "crownicles")).sized(36, 36), text("same_author"), text("crownicles"), paint.ink) {
            URL(string: text("crownicles_url")).map { UIApplication.shared.open($0) }
        }
        card.layer.borderWidth = 1
        card.layer.borderColor = paint.line.cgColor
        card.accessibilityTraits = .link
        return card.named("crownicles")
    }

    func card(_ image: UIView, _ above: String, _ below: String, _ color: UIColor, _ action: @escaping () -> Void) -> UIView {
        let card = Card(), top = Text(above, Fonts.medium(12), color).fit(), bottom = Text(below, Fonts.heavy(15), color).fit()
        let width = max(top.bounds.width, bottom.bounds.width)
        [image, top, bottom].forEach(card.addSubview)
        card.layer.cornerRadius = 12
        card.sized(58 + width + 18, 54)
        image.at(28, 27)
        top.at(58 + top.bounds.width / 2, 17)
        bottom.at(58 + bottom.bounds.width / 2, 35)
        card.isAccessibilityElement = true
        card.accessibilityTraits = .button
        card.accessibilityLabel = below
        card.onPress = action
        return card
    }

    // MARK: A question drawn over the screen

    private(set) var question: UIView?
    private weak var questionText: Text?

    /// Says something else in the question that is shown, in the same place.
    func reword(_ words: String) {
        guard let label = questionText else { return }
        let middle = label.center
        label.set(words)
        label.fit(420).center = middle
    }


    /// A card with a few words and keys. While it is there, nothing else on the screen reacts.
    func ask(_ words: String, field: UITextField? = nil, atTop: Bool = false, _ keys: [Key]) {
        dismissQuestion()
        let veil = UIView(frame: bounds)
        veil.backgroundColor = paint.ground.withAlphaComponent(0.88)
        let card = UIView()
        card.backgroundColor = paint.ground
        card.layer.borderColor = paint.ink.cgColor
        card.layer.borderWidth = 2
        card.layer.cornerRadius = 26
        let width: CGFloat = 480
        let label = Text(words, Fonts.heavy(20), paint.ink).fit(width - 60)
        let extra: CGFloat = field == nil ? 0 : 66
        card.sized(width, label.bounds.height + extra + 64 + (atTop ? 50 : 76))
        card.addSubview(label)
        let margin: CGFloat = atTop ? 16 : 26
        label.at(width / 2, margin + label.bounds.height / 2)
        if let field {
            card.addSubview(field)
            field.sized(width - 80, 50).at(width / 2, margin + label.bounds.height + 12 + 25)
        }
        row(keys, gap: 20, y: card.bounds.height - margin - 32, width: width - 40, on: card)
        veil.addSubview(card)
        card.at(W / 2, atTop ? card.bounds.height / 2 + 10 : H / 2)
        veil.accessibilityViewIsModal = true
        // Above the signs of the corners, below the colour of a win
        veil.layer.zPosition = 85
        addSubview(veil)
        veil.alpha = 0
        card.transform = CGAffineTransform(translationX: 0, y: 24)
        UIView.animate(withDuration: 0.2) { veil.alpha = 1; card.transform = .identity }
        question = veil
        questionText = label
        UIAccessibility.post(notification: .screenChanged, argument: label)
    }

    func dismissQuestion() {
        question?.endEditing(true)
        question?.removeFromSuperview()
        question = nil
    }
}

private final class Card: UIControl {
    var onPress: (() -> Void)? { didSet {
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }  }
    @objc private func pressed() { onPress?() }
    override func accessibilityActivate() -> Bool { onPress?(); return true }
    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
}

/// What the screens share, and the one of them that is shown.
final class Game: UIViewController {
    let progress: Progress
    let sensors: Sensors
    let achievements: Achievements
    let run: Run
    let hard: Hard
    private(set) var screen: Screen!
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var leftAt: Date?

    init(progress: Progress, sensors: Sensors, achievements: Achievements? = nil, hard: Hard? = nil) {
        self.progress = progress
        self.achievements = achievements ?? Achievements(progress: progress)
        self.sensors = sensors
        run = Run(store: progress.store, progress: progress)
        self.hard = hard ?? Hard(base: progress)
        self.achievements.rankedTime = { [run] in run.rankedTime }
        self.hard.earn = { [achievements = self.achievements] in achievements.earn($0) }
        self.achievements.rankedClimb = { [hard = self.hard] in hard.ranked }
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    var size: CGSize { view.bounds.size }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let centre = NotificationCenter.default
        centre.addObserver(self, selector: #selector(slept), name: UIApplication.didEnterBackgroundNotification, object: nil)
        centre.addObserver(self, selector: #selector(woke), name: UIApplication.didBecomeActiveNotification, object: nil)
        centre.addObserver(self, selector: #selector(keyboardCame), name: UIResponder.keyboardDidShowNotification, object: nil)
    }

    /// The system may bring its keyboard back with the game, for a field that left the screen since: over keys, it would stay.
    /// Nobody having asked for it, it only goes with a field that takes it over, and lets it go.
    @objc private func keyboardCame() {
        guard presentedViewController == nil, let screen, !screen.isTyping else { return }
        view.window?.endEditing(true)
        let taker = UITextField()
        taker.inputView = UIView()
        view.addSubview(taker)
        taker.becomeFirstResponder()
        taker.resignFirstResponder()
        taker.removeFromSuperview()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard screen == nil, link == nil else { return }
        #if DEBUG
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        #endif
        startFrames()
        first()
    }

    /// The button of a level that is on the icon of the game was pressed: perhaps before the game was even there.
    func pressedOnIcon(_ worth: Int = 100) {
        // Once won, it still wins the level played again, but takes nobody there from another screen
        let isClimbing = hard.left == 83
        guard screen == nil || screen is AppShortcut || !progress.won.contains(83) || run.isPlaying(83) || isClimbing else { AppShortcut.leaveIcon(); return }
        if screen == nil { iconPressed = worth; return }
        if !(screen is AppShortcut) { play(83, mode: isClimbing ? .climb : .base) }
        (screen as? AppShortcut)?.pressed = worth
    }

    private var iconPressed: Int?

    /// Kept while the game is open: who plays a level again finds the list where it was.
    var listLeft: LevelChoice.Place?

    private func first() {
        #if DEBUG
        if Debug.start(self) { return }
        #endif
        if let iconPressed { play(83, mode: hard.left == 83 ? .climb : .base); pressedOnIcon(iconPressed); return }
        show(Splash(self))
    }

    private func startFrames() {
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func step(_ link: CADisplayLink) {
        let dt = last == 0 ? 0 : min(0.05, link.timestamp - last)
        last = link.timestamp
        if UIApplication.shared.applicationState == .active {
            screen?.advance(dt)
            settle(dt)
        }
    }

    // MARK: Going from one screen to another

    func show(_ next: Screen) {
        screen?.endEditing(true)
        screen?.closed()
        screen?.removeFromSuperview()
        screen = next
        if !(next is Level) { isFromTheList = next is LevelChoice }
        view.addSubview(next)
        fit()
        setNeedsStatusBarAppearanceUpdate()
        setNeedsUpdateOfHomeIndicatorAutoHidden()
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
        settled = 0
        updateSides()
        next.opened()
        // What was achieved on the screen before
        achievements.send()
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }

    func menu() {
        run.putAside()
        show(Menu(self))
    }

    /// Whether the levels are those of someone who came by the list.
    private var isFromTheList = false

    /// Where a level was opened from: the list, or the menu.
    func back() { isFromTheList ? show(LevelChoice(self)) : menu() }

    /// A level by its id, or the end when there is none left.
    func play(_ id: Int?, from colour: UIColor? = nil, mode: Mode = .base, startsOver: Bool = false) {
        guard let id, let type = Levels.type(id) else { show(TheEnd(self)); return }
        show(type.init(self, id: id, from: colour, mode: mode, startsOver: startsOver))
    }

    /// The next level of the climb, or its end.
    func climb(from colour: UIColor? = nil) {
        run.putAside()
        guard let id = hard.goOn() else {
            show(HardEnd(self))
            if let colour { screen.reveal(from: colour) }
            return
        }
        play(id, from: colour, mode: .climb)
    }

    /// The next level of the run, or the time made once there is none left.
    func playRun(from colour: UIColor? = nil) {
        guard let id = run.goOn() else { show(Speedrun(self, isOver: true)); return }
        play(id, from: colour)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if turnsAnyWay != turnedAnyWay {
            turnedAnyWay = turnsAnyWay
            // The other screen of the phone: the way it is held from now on is the one the level starts from
            settled = 0
            sensors.startAgain()
            updateSides()
        }
        fit()
    }

    /// The canvas keeps the size it was drawn with, and is only enlarged differently if the window changes.
    private func fit() {
        guard let screen, size.width > 0 else { return }
        let zoom = min(size.width / screen.W, size.height / screen.H)
        if abs(zoom - screen.zoom) > 0.01 {
            screen.zoom = zoom
            screen.sharpenAll()
        }
        screen.transform = CGAffineTransform(scaleX: screen.zoom, y: screen.zoom)
        screen.center = CGPoint(x: size.width / 2, y: size.height / 2)
        view.backgroundColor = screen.paint.ground
    }

    // MARK: What the system asks

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { screen?.edges ?? [] }

    /// Since the screen changed, or the game was found again. Asked to keep to one side too soon, an iPhone stays
    /// upright around a game that lies on its side, with its bar and its keyboard on the wrong edge.
    private var settled = 0.0 {
        didSet { if (settled > Game.settling) != (oldValue > Game.settling) { updateSides() } }
    }
    private static let settling = 1.5

    private func settle(_ dt: Double) { if settled <= Game.settling { settled += dt } }

    /// Whether the screen must not turn with the phone: only where turning it is the level.
    private var keepsItsSide: Bool { screen?.usesMotion == true && settled > Game.settling }

    /// An iPad, or an iPhone unfolded: its large screen turns any way too, whatever the sides asked for.
    private var turnsAnyWay: Bool {
        traitCollection.userInterfaceIdiom == .pad || traitCollection.horizontalSizeClass == .regular && traitCollection.verticalSizeClass == .regular
    }

    /// As it was at the last layout: folding the phone changes it.
    private var turnedAnyWay = false

    private func updateSides() {
        if #available(iOS 16, *) { setNeedsUpdateOfSupportedInterfaceOrientations() }
        if #available(iOS 26, *) { setNeedsUpdateOfPrefersInterfaceOrientationLocked() }
    }

    /// A level played by turning the phone should not turn with it; where the system lets it, `Motion.held` copes.
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        // There an iPad no longer keeps to one side: the canvas makes do with any
        if #available(iOS 26, *), turnsAnyWay { return .all }
        guard keepsItsSide, let now = view.window?.windowScene?.interfaceOrientation else { return .landscape }
        return now == .landscapeLeft ? .landscapeLeft : now == .landscapeRight ? .landscapeRight : .landscape
    }

    @available(iOS 26, *)
    override var prefersInterfaceOrientationLocked: Bool {
        // Never on the small screen of an iPhone, which would then take itself for upright: allowing a single side is enough there
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "upright") { return screen is Level }
        #endif
        return turnsAnyWay && keepsItsSide
    }

    @objc private func slept() {
        settled = 0
        leftAt = Date()
        run.save()
        (screen as? Level)?.leftAlone()
        screen?.slept()
    }

    @objc private func woke() {
        // Shown by the way back in, it would stay
        setNeedsUpdateOfHomeIndicatorAutoHidden()
        settled = 0
        last = 0
        if let leftAt {
            (screen as? Level)?.cameBack()
            screen?.woke(after: Date().timeIntervalSince(leftAt))
        }
        leftAt = nil
    }
}

/// Tells the screen of every touch, wherever it falls.
final class GameWindow: UIWindow {
    override func sendEvent(_ event: UIEvent) {
        if event.type == .touches, let screen = (rootViewController as? Game)?.screen, let touches = event.allTouches {
            screen.felt(touches)
        }
        super.sendEvent(event)
    }
}

private extension UIView {
    /// Whether one of its fields has the keyboard.
    var isTyping: Bool { isFirstResponder || subviews.contains { $0.isTyping } }
}
