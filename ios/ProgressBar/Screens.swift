import StoreKit
import UIKit

/// A bar that fills, and the game opens.
final class Splash: Screen {
    private var time = 0.0
    private lazy var bar = add(Bar(paint).sized(W - 128, 16), W / 2, H / 2)

    override func opened() { bar.fill(for: 0.5) }

    override func advance(_ dt: Double) {
        time += dt
        if time > 0.55 { game.menu() }
    }
}

final class Menu: Screen {
    private static var hasRisen = false
    private var time = 0.0

    override func advance(_ dt: Double) {
        time += dt
        guard time > 0.9, game.achievements.isToOffer else { return }
        // Who is still on the first levels is asked there
        let place = game.progress.current.flatMap { Levels.order.firstIndex(of: $0) }.map { $0 + 1 } ?? 100
        if place > 5 { offerGameCentre() }
    }

    override func opened() {
        let y = H / 2
        title("Progressbar", 88, W / 2, y - 118)
        let bar = add(Bar(paint).sized(420, 16), W / 2, y - 48).named("game")
        bar.accessibilityLabel = text("levels")
        let keys = [
            key(text("play"), "play") { [game] in game.play(game.progress.current) },
            key(text("levels"), "levels") { [game] in game.show(LevelChoice(game)) },
            key(text("explain"), "explain") { [game] in game.show(About(game)) },
            key(text("settings"), "settings") { [game] in game.show(Settings(game)) }
        ]
        let isRunOpen = game.run.isUnlocked
        // Nothing to choose from until a first level is behind: every number would be dim
        keys[1].isEnabled = !game.progress.won.isEmpty || !game.progress.skipped.isEmpty
        row(isRunOpen ? [keys[0], key("Speedrun", "speedrun") { [game] in game.show(Speedrun(game)) }] + keys[1...] : keys, gap: 16, y: y + 24)
        let workshop = card(symbol("hammer.fill", 24, paint.ink), text("w_make"), text("w_title") + " ›", paint.ink) { [game] in game.show(Workshop(game)) }.named("workshop")
        workshop.layer.borderWidth = 1
        workshop.layer.borderColor = paint.line.cgColor
        let card = cards(y: y + 122, first: game.hard.isUnlocked ? [workshop, challenges()] : [workshop])
        bar.fill(for: 0.7, to: game.progress.share * 100)
        // Only once, not each time the menu comes back
        guard !Menu.hasRisen else { return }
        Menu.hasRisen = true
        for (index, view) in (keys + [card]).enumerated() {
            let shown = view.alpha
            view.alpha = 0
            view.center.y += 36
            UIView.animate(withDuration: 0.28, delay: Double(index) * 0.07, options: [.curveEaseOut, .allowUserInteraction]) {
                view.alpha = shown
                view.center.y -= 36
            }
        }
    }
}

/// Where a run starts, goes on after a pause, and shows its time.
final class Speedrun: Screen {
    /// Whether a run has just ended.
    private let isOver: Bool

    init(_ game: Game, isOver: Bool = false) {
        self.isOver = isOver
        super.init(game)
        game.run.putAside()
    }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        let run = game.run, isUnderWay = run.next != nil
        let record = run.record.map { String(format: text("run_record"), Run.write($0)) }
        let title = title(isOver ? Run.write(run.elapsed) : "Speedrun", 64, W / 2, H / 2 - 92).named("run_title")
        let lines = isOver
            ? [run.isRecord ? text("run_new_record") : record, run.passed > 0 ? String(format: text("run_passed"), run.passed) : nil]
            : [text("run_rules"), record]
        words(lines.compactMap { $0 }.joined(separator: "\n"), 20, W / 2, H / 2 - 4, width: W - 130).named("run_text")
        var keys = [
            key(text(isUnderWay || isOver ? "run_restart" : "run_go"), "start") { [game] in game.play(game.run.start()) },
            key(text("back"), "back") { [game] in game.menu() }
        ]
        if isUnderWay {
            keys.insert(key(String(format: text("run_resume"), Run.write(run.elapsed)), "go_on") { [game] in game.playRun() }, at: 0)
        }
        row(keys, gap: 28, y: H / 2 + 92)
        let ranking = Link(text("run_ranking"), paint).named("ranking")
        ranking.onPress = { [unowned self] in self.game.achievements.ranking(from: self.game) { [weak self] in self?.listed($0) } }
        add(ranking, W / 2, H / 2 + 156)
        if isOver {
            Sounds.shared.play(.achievement)
            title.beat(1.15, 0.4)
        }
    }
}

/// A few words to press, for what is no key of the game.
final class Link: UIControl {
    var onPress: (() -> Void)?

    init(_ title: String, _ paint: Paint, size: CGFloat = 16, side: CGFloat = 16, height: CGFloat = 48) {
        let words = Text(title, Fonts.medium(size), paint.ink).fit()
        super.init(frame: .zero)
        sized(words.bounds.width + 2 * side, height)
        addSubview(words)
        words.at(bounds.midX, bounds.midY)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = title
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    @objc private func pressed() { onPress?() }
}

/// Every level, to play one again; those passed over are paler, over a bar still to fill, those not reached yet dim.
final class LevelChoice: Screen {
    /// Where the list was left, and which level was the next one then.
    struct Place { let share: CGFloat, current: Int? }

    private var scroll: UIScrollView!
    private lazy var current = isPractice ? nil : game.progress.current
    /// Those of the HARDCORE mode, to train for nothing.
    private let isPractice: Bool

    init(_ game: Game, isPractice: Bool = false) {
        self.isPractice = isPractice
        super.init(game, paint: isPractice ? Hardcore.paint(1, game.progress.look) : nil)
    }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        _ = current
        scroll = List(frame: bounds).named("scroll")
        let columns = 10, cell = CGSize(width: 68, height: min(76, (H - 16) / 6))
        scroll.showsVerticalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        addSubview(scroll)
        let rows = (Levels.order.count + columns - 1) / columns
        let high = CGFloat(rows) * cell.height, top = max(12, (H - high) / 2)
        scroll.contentSize = CGSize(width: W, height: high + 2 * top)
        for (index, id) in Levels.order.enumerated() {
            let look = game.progress.look, own = isPractice ? Hardcore.paint(index + 1, look) : look.paint(index + 1)
            let open = isPractice ? game.hard.canPractise(id) : game.progress.isOpen(id)
            let tile = Tile(String(index + 1), own.fill).sized(cell.width - 6, cell.height - 6).named("level\(index + 1)")
            // The ink of the full look is that of every level: the colour goes behind instead
            if look == .full && !isPractice { tile.backgroundColor = own.ground; tile.layer.cornerRadius = 16 }
            tile.isEnabled = open
            if !open { tile.accessibilityTraits = [.button, .notEnabled] }
            let isPassed = open && !isPractice && game.progress.skipped[id] != nil && !game.progress.won.contains(id)
            tile.alpha = isPassed ? 0.7 : open ? 1 : 0.25
            if isPassed { tile.leaveEmpty(own.fill) }
            // Where the player is
            if id == current {
                tile.layer.cornerRadius = 16
                tile.layer.borderWidth = 2
                tile.layer.borderColor = (game.progress.look == .full ? paint.ink : own.fill).cgColor
            }
            tile.onPress = { [game, isPractice] in game.play(id, mode: isPractice ? .practice : .base) }
            scroll.addSubview(tile)
            tile.at(W / 2 + (CGFloat(index % columns) - 4.5) * cell.width, top + (CGFloat(index / columns) + 0.5) * cell.height)
            tile.transform = CGAffineTransform(scaleX: 0.01, y: 0.01)
            UIView.animate(withDuration: 0.18, delay: Double(index % 50) * 0.01, options: .allowUserInteraction) { tile.transform = .identity }
        }
        if !isPractice, let left = game.listLeft, left.current == current {
            scroll.contentOffset.y = left.share * max(0, scroll.contentSize.height - H)
        } else if let current, let place = Levels.order.firstIndex(of: current) {
            let y = top + (CGFloat(place / columns) + 0.5) * cell.height - H / 2
            scroll.contentOffset.y = y.clamped(0, max(0, scroll.contentSize.height - H))
        }
        let back = add(BackSign(self), 34, 34)
        if isPractice { back.onPress = { [game] in game.show(HardPage(game)) } }
    }

    override func closed() {
        super.closed()
        if isPractice { return }
        let room = scroll.contentSize.height - H
        if room > 0 { game.listLeft = Place(share: (scroll.contentOffset.y / room).clamped(0, 1), current: current) }
    }
}

/// Its numbers cover nearly all of it: a finger that lands on one and moves scrolls, as anywhere else.
private final class List: UIScrollView {
    override func touchesShouldCancel(in view: UIView) -> Bool { true }
}

/// iPhones have no back button: a small arrow stands for it where a screen has no key to leave.
final class BackSign: UIControl {
    var onPress: (() -> Void)?

    init(_ screen: Screen) {
        super.init(frame: .zero)
        sized(56, 56)
        let sign = symbol("chevron.left", 20, screen.paint.ink)
        addSubview(sign)
        sign.at(28, 28)
        alpha = 0.6
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = text("back")
        named("back")
        onPress = { [unowned screen] in screen.game.menu() }
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    @objc private func pressed() { onPress?() }
}

/// Starts a made level over.
final class AgainSign: UIControl {
    var onPress: (() -> Void)?

    init(_ paint: Paint) {
        super.init(frame: .zero)
        sized(44, 56)
        let sign = symbol("arrow.counterclockwise", 17, paint.ink)
        addSubview(sign)
        sign.at(22, 28)
        alpha = 0.6
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = text("run_restart")
        named("again")
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    @objc private func pressed() { onPress?() }
    override func accessibilityActivate() -> Bool { onPress?(); return true }
}

private final class Tile: UIControl {
    var onPress: (() -> Void)?
    private let label: Text

    init(_ title: String, _ color: UIColor) {
        label = Text(title, Fonts.heavy(28), color).fit()
        super.init(frame: .zero)
        addSubview(label)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = title
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    required init?(coder: NSCoder) { nil }

    /// A small empty bar under the number: this one is still to be won.
    func leaveEmpty(_ color: UIColor) {
        let bar = UIView().sized(30, 7)
        bar.layer.cornerRadius = 3.5
        bar.layer.borderWidth = 1.5
        bar.layer.borderColor = color.cgColor
        bar.isUserInteractionEnabled = false
        addSubview(bar)
        bar.at(bounds.midX, bounds.midY + 22)
        accessibilityValue = "0 %"
    }

    override func layoutSubviews() { super.layoutSubviews(); label.at(bounds.midX, bounds.midY) }
    @objc private func pressed() { onPress?() }
}

final class About: Screen {
    override func opened() {
        let rules = Text(text("rules"), Fonts.medium(20), paint.ink).fit(W - 130)
        let high = 58 + 18 + rules.bounds.height + 24 + 64, top = (H - high) / 2
        title(text("explain"), 48, W / 2, top + 29)
        add(rules, W / 2, top + 76 + rules.bounds.height / 2)
        row([key(text("back"), "back") { [game] in game.menu() }], gap: 0, y: top + high - 32)
    }
}

/// Where the player chooses how the game looks, each look being shown as a small level painted with it; and
/// where a secret code gives a token.
final class Settings: Screen, UITextFieldDelegate {
    /// The place of the level whose colour the previews wear, which is not that of this screen.
    private static let previewed = 36
    private var count: Text!
    private var field: UITextField!

    override func opened() {
        let y = H / 2
        title(text("settings"), 36, W / 2, y - 164)
        showSwitches()
        row(Look.allCases.map(preview), gap: 16, y: y - 56)
        count = words("", 16, W / 2, y + 52)
        write()
        row([
            key(text("code"), "code") { [unowned self] in self.askCode() },
            key(text("back"), "back") { [game] in game.menu() }
        ], gap: 20, y: y + 112)
    }

    // MARK: Sound and Game Center

    private let sound = UISwitch(), gameCentre = UISwitch()

    /// On the sides of the title. The list of achievements is in the menu.
    private func showSwitches() {
        let y = H / 2 - 164
        for (toggle, name, isOn, end) in [(sound, text("sound"), Sounds.shared.isOn, -1), (gameCentre, "Game Center", game.achievements.isOn, 1)] as [(UISwitch, String, Bool, CGFloat)] {
            let words = Text(name, Fonts.medium(14), paint.ink).fit()
            toggle.isOn = isOn
            toggle.onTintColor = game.progress.look == .full ? paint.ink : paint.fill
            toggle.accessibilityLabel = name
            toggle.sizeToFit()
            let wide = toggle.bounds.width
            add(toggle, W / 2 + end * (292 - wide / 2), y)
            add(words, W / 2 + end * (292 - wide - 10 - words.bounds.width / 2), y)
            words.isAccessibilityElement = false
        }
        sound.named("sound").addTarget(self, action: #selector(soundSwitched), for: .valueChanged)
        gameCentre.named("gamecentre").addTarget(self, action: #selector(gameCentreSwitched), for: .valueChanged)
    }

    @objc private func soundSwitched() {
        Sounds.shared.isOn = sound.isOn
        Sounds.shared.play(.menu)
    }

    @objc private func gameCentreSwitched() {
        guard gameCentre.isOn else { game.achievements.turnOff(); return }
        // It waits where the player put it while Apple is being asked
        game.achievements.turnOn(from: game) { [weak self] in self?.connected($0) }
    }

    private func connected(_ isConnected: Bool) {
        guard superview != nil else { return }
        gameCentre.setOn(game.achievements.isOn, animated: true)
        if !isConnected { ask(text("game_center_silent"), [key("OK", "ok") { [unowned self] in self.dismissQuestion() }]) }
    }

    private func write() {
        count.set(String(format: text("tokens"), game.progress.tokens))
        count.named("tokens").fit(W - 110).at(W / 2, H / 2 + 52)
    }

    private func preview(_ look: Look) -> UIView {
        let own = look.paint(Settings.previewed), box = LookChoice()
        let card = UIView(frame: CGRect(x: 8, y: 8, width: 168, height: 112))
        card.isUserInteractionEnabled = false
        card.backgroundColor = own.ground
        card.layer.borderColor = own.line.cgColor
        card.layer.borderWidth = 1
        card.layer.cornerRadius = 18
        let number = Text("36", Fonts.heavy(34), own.ink, kern: -1.4).fit()
        card.addSubview(number)
        number.at(84, 26)
        let bar = Bar(own).sized(136, 8)
        card.addSubview(bar)
        bar.at(84, 54).set(60, animated: false)
        let button = UIView().sized(44, 26)
        button.backgroundColor = own.fill
        button.layer.cornerRadius = 8
        card.addSubview(button)
        button.at(84, 83)
        box.addSubview(card)
        let frame = UIView(frame: CGRect(x: 0, y: 0, width: 184, height: 128))
        frame.isUserInteractionEnabled = false
        frame.layer.cornerRadius = 26
        frame.layer.borderColor = paint.ink.cgColor
        frame.layer.borderWidth = look == game.progress.look ? 4 : 0
        box.addSubview(frame)
        let name = Text(look.label, Fonts.medium(16), paint.ink)
        name.numberOfLines = 1
        name.adjustsFontSizeToFitWidth = true
        name.fit(184)
        box.addSubview(name)
        box.sized(184, 156)
        name.at(92, 144)
        box.isAccessibilityElement = true
        box.accessibilityTraits = look == game.progress.look ? [.button, .selected] : .button
        box.accessibilityLabel = look.label
        box.named("look_\(look.rawValue)")
        box.onPress = { [game] in
            game.progress.look = look
            game.show(Settings(game))
        }
        return box
    }

    private func askCode() {
        field = UITextField()
        field.delegate = self
        field.font = Fonts.heavy(22)
        field.textColor = paint.ink
        field.tintColor = paint.ink
        field.textAlignment = .center
        field.layer.borderColor = paint.line.cgColor
        field.layer.borderWidth = 2
        field.layer.cornerRadius = 12
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.autocapitalizationType = .none
        field.returnKeyType = .done
        field.keyboardAppearance = .dark
        field.accessibilityLabel = text("code")
        // A new try is no longer wrong
        field.addTarget(self, action: #selector(typed), for: .editingChanged)
        field.accessibilityIdentifier = "field"
        // Above the keyboard, which covers more than half of the screen
        ask(text("code"), field: field, atTop: true, [
            key(text("back"), "close") { [unowned self] in self.dismissQuestion() },
            key("OK", "ok") { [unowned self] in self.check() }
        ])
        field.becomeFirstResponder()
    }

    @objc private func typed() { reword(text("code")) }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        check()
        return false
    }

    func play(_ surprise: Surprise) {
        Sounds.shared.play(.token)
        switch surprise {
        case .bananas: addSubview(BananaRain(over: self))
        case .crownicles:
            ask(text("code_crownicles"), [
                key(text("back"), "close") { [unowned self] in self.dismissQuestion() },
                key("crownicles.com", "site") { [unowned self] in
                    self.dismissQuestion()
                    if let site = URL(string: text("crownicles_url")) { UIApplication.shared.open(site) }
                }
            ])
        }
    }

    /// A wrong code is shaken, as a bar would be.
    private func check() {
        if let surprise = Surprise.of(field.text ?? "") {
            dismissQuestion()
            play(surprise)
            return
        }
        if Post.shared != nil, let code = Post.read(field.text ?? "") {
            receive(code) { [game] _ in game.show(Workshop(game)) }
            return
        }
        let answer = game.progress.enter(code: field.text ?? "")
        switch answer {
        case .wrong:
            field.shakeSideways()
            reword(text("code_wrong"))
            UIAccessibility.post(notification: .announcement, argument: text("code_wrong"))
            Sounds.shared.play(.fail)
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .used, .right:
            let used = answer == .used
            dismissQuestion()
            write()
            if !used { Sounds.shared.play(.token) }
            game.achievements.send()
            count.beat(1.3, 0.5)
            ask(text(used ? "code_used" : "code_good"), [key("OK", "ok") { [unowned self] in self.dismissQuestion() }])
        }
    }
}

private final class LookChoice: UIControl {
    var onPress: (() -> Void)? { didSet {
        addTarget(self, action: #selector(pressed), for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }  }
    @objc private func pressed() { onPress?() }
}

/// Shown once every level is done.
final class TheEnd: Screen {
    override func opened() {
        Sounds.shared.play(.achievement)
        let bars = UIView(), columns = 10, rows = (Levels.order.count + columns - 1) / columns
        let words = Text(text("the_end"), Fonts.heavy(24), paint.ink).fit(W - 110)
        bars.sized(CGFloat(columns) * 60, CGFloat(rows) * 11)
        let high = bars.bounds.height + 14 + words.bounds.height + 20 + 64 + 22 + 54, top = (H - high) / 2
        add(bars, W / 2, top + bars.bounds.height / 2)
        for index in Levels.order.indices {
            let bar = Bar(game.progress.look.paint(index + 1)).sized(52, 6)
            if game.progress.look == .full { bar.layer.borderWidth = 0; bar.backgroundColor = paint.track }
            bars.addSubview(bar)
            bar.at((CGFloat(index % columns) + 0.5) * 60, (CGFloat(index / columns) + 0.5) * 11)
            bar.isAccessibilityElement = false
            bar.layoutIfNeeded()
            bar.fill(for: 0.35, delay: Double(index) * 0.02)
        }
        var y = top + bars.bounds.height + 14
        add(words, W / 2, y + words.bounds.height / 2)
        y += words.bounds.height + 20
        var keys = [key(text("play_again"), "again") { [game] in game.show(LevelChoice(game)) }]
        keys.append(key("Speedrun", "speedrun") { [game] in game.show(Speedrun(game)) })
        // Known once the game is in the App Store
        if let id = Bundle.main.object(forInfoDictionaryKey: "AppStoreID") as? String, !id.isEmpty,
           let url = URL(string: "https://apps.apple.com/app/id\(id)?action=write-review") {
            keys.append(key(text("rate"), "rate") { UIApplication.shared.open(url) })
        }
        row(keys, gap: 28, y: y + 32)
        _ = cards(y: y + 64 + 22 + 27, first: [challenges()])
        add(BackSign(self), 34, 34)
        // Apple writes the question, and decides whether to ask it
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(Levels.order.count) * 0.02 + 0.95) { [weak self] in
            if let scene = self?.window?.windowScene { SKStoreReviewController.requestReview(in: scene) }
        }
    }
}
