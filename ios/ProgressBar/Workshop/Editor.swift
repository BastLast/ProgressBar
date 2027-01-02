import UIKit

/// The level being made, saved at each change, and the way back.
final class Draft {
    private(set) var item: Shelf.Item
    private let shelf: Shelf
    private var past: [Recipe] = []
    var selected: Int?
    /// Where the list of rules was left.
    var place: CGFloat = 0
    var recipe: Recipe { item.recipes[0] }
    var canUndo: Bool { !past.isEmpty }

    init(_ item: Shelf.Item, on shelf: Shelf = .shared) {
        self.item = item
        self.shelf = shelf
    }

    /// A level changed has to be won again.
    func change(_ how: (inout Recipe) -> Void) {
        var recipe = recipe
        how(&recipe)
        if let now = shelf.items.first(where: { $0.id == item.id }) { item = now }
        guard recipe != self.recipe, recipe.isSound else { return }
        past = past.suffix(99) + [self.recipe]
        set(recipe)
    }

    func undo() { if let last = past.popLast() { set(last) } }

    private func set(_ recipe: Recipe) {
        // Its colour and its clue change nothing to how it is won
        if recipe.things != self.recipe.things || recipe.rules != self.recipe.rules { item.isWon = false }
        // The code already given stays that of the level as it was
        if !item.shares.isEmpty { item.isChanged = true }
        item.recipes = [recipe]
        if recipe.thing(selected) == nil { selected = nil }
        shelf.save(item)
    }

    func won() {
        // It may have been shared meanwhile
        item = shelf.items.first { $0.id == item.id } ?? item
        item.isWon = true
        shelf.save(item)
    }

    func delete() { shelf.remove(item.id) }

    func change(thing id: Int, _ how: (inout Thing) -> Void) {
        change { recipe in recipe.things.firstIndex { $0.id == id }.map { how(&recipe.things[$0]) } }
    }

    /// One more character, which becomes the one selected.
    func add(actor name: String) {
        change { recipe in
            selected = recipe.add(.actor)
            recipe.things[recipe.things.count - 1].words = name
        }
    }

    /// What is asked for most often, whole: it goes about, and sends home what the player brings.
    func addEnemy() {
        change { recipe in
            let id = recipe.add(.sign)
            guard let index = recipe.things.firstIndex(where: { $0.id == id }) else { return }
            (recipe.things[index].words, recipe.things[index].tint, recipe.things[index].roam) = ("ladybug", .ink, .across)
            selected = id
            guard recipe.rules.count < Recipe.mostRules, let prey = recipe.things.first(where: { $0.loose != .no }) else { return }
            recipe.rules.append(Rule(when: When(kind: .touching, thing: id, other: prey.id), then: [Step(kind: .home, thing: prey.id), Step(kind: .fail)]))
        }
    }

    /// What a new rule does before its maker says: something that shows.
    func usualStep(for kind: When.Kind) -> Step {
        let wins = recipe.rules.contains { $0.steps.contains { $0.kind == .win } }
        if !wins && [.atLeast, .touching].contains(kind) { return Step(kind: .win) }
        // Asked aloud rather than guessed: what is filled in by itself is believed to be meant
        return Step(kind: .nothing)
    }

    /// "Button 2": things are told apart by their rank among those of their kind.
    func name(_ id: Int?) -> String {
        guard let thing = recipe.thing(id) else { return "?" }
        // A number may have a name, which only its maker reads
        if thing.kind == .number, !thing.words.isEmpty { return Words.read(thing.words) }
        if thing.kind == .sign || thing.kind == .actor {
            let alike = recipe.things.filter { $0.kind == thing.kind && $0.words == thing.words }, rank = (alike.firstIndex { $0.id == thing.id } ?? 0) + 1
            return text("w_\(thing.kind.rawValue)_\(thing.words)") + (alike.count > 1 ? " \(rank)" : "")
        }
        // Told by what is written on them, as the player sees them
        if [.button, .words].contains(thing.kind), !thing.words.isEmpty, recipe.things.filter({ $0.kind == thing.kind && $0.words == thing.words }).count == 1 {
            return text("w_\(thing.kind.rawValue)") + " " + String(format: text("w_quote"), Words.read(thing.words))
        }
        let alike = recipe.things.filter { $0.kind == thing.kind }, rank = (alike.firstIndex { $0.id == thing.id } ?? 0) + 1
        return text("w_\(thing.kind.rawValue)") + (alike.count > 1 ? " \(rank)" : "")
    }
}

/// Where a level is made: the screen as it will be, a little smaller, with what can be done to it around.
final class Editor: Screen {
    private let draft: Draft
    private var stage: EditorStage!
    private var tools: [UIView] = []
    private let details = UIScrollView()
    /// Whose details were last shown.
    private var shown: Int?

    init(_ game: Game, _ draft: Draft) {
        self.draft = draft
        super.init(game, place: draft.recipe.colour, look: .colour)
    }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        stage = EditorStage(draft, paint, CGSize(width: W, height: H))
        let side = margin, scale = min((W - 2 * side - 132) / W, (H - 76) / H)
        stage.transform = CGAffineTransform(scaleX: scale, y: scale)
        add(stage, W - side - W * scale / 2, 8 + H * scale / 2)
        stage.onChange = { [unowned self] in self.refresh() }
        stage.onClue = { [unowned self] in self.writeClue() }
        details.frame = CGRect(x: side + 128, y: H - 58, width: W - 2 * side - 128, height: 52)
        details.showsHorizontalScrollIndicator = false
        details.contentInsetAdjustmentBehavior = .never
        addSubview(details)
        refresh()
    }

    /// Drawn again from the level, after any change.
    func refresh() {
        stage.refresh()
        tools.forEach { $0.removeFromSuperview() }
        // The characters first: a list may be longer than a phone is high
        let actor = Choose.item(text("w_actor") + "…", sign: Editor.sign(.actor)) { [unowned self] in self.pickActor(nil) }
        let add = UIMenu(children: [Choose.apart([actor])] + Thing.Kind.allCases.filter { $0 != .actor }.map { kind -> UIMenuElement in
            Choose.item(text("w_\(kind.rawValue)"), sign: Editor.sign(kind)) { [unowned self] in
                self.draft.change { self.draft.selected = $0.add(kind) }
                self.refresh()
                self.stage.arrive()
            }
        } + [Choose.apart([Choose.item(text("w_enemy"), sign: "ladybug.fill", subtitle: text("w_enemy_does")) { [unowned self] in
            self.draft.addEnemy()
            self.refresh()
            self.stage.arrive()
        }])])
        let count = draft.recipe.rules.count
        let chips = [
            Chip("", paint, sign: "chevron.left") { [game] in game.show(Workshop(game)) }.named("back"),
            Chip(text("w_add"), paint, sign: "plus", menu: add).named("add"),
            Chip(text("w_rules") + " \(count)", paint, sign: "list.bullet") { [unowned self] in self.game.show(RulesPage(self.game, self.draft)) }.named("rules"),
            Chip(text("w_level"), paint, sign: "slider.horizontal.3", menu: levelMenu()).named("level"),
            Chip(text("w_undo"), paint, sign: "arrow.uturn.backward") { [unowned self] in self.undo() }.named("undo"),
            Chip(text("w_try"), paint, sign: "play.fill", isStrong: true) { [unowned self] in self.play() }.named("try")
        ]
        chips[0].accessibilityLabel = text("back")
        chips[1].isEnabled = draft.recipe.things.count < Recipe.mostThings
        chips[4].isEnabled = draft.canUndo
        let gap = (H - 16 - Chip.high) / CGFloat(chips.count - 1)
        for (index, chip) in chips.enumerated() {
            self.add(chip.sized(116, Chip.high), margin + 58, 8 + Chip.high / 2 + CGFloat(index) * gap)
        }
        tools = chips
        showDetails()
    }

    static func sign(named sign: String) -> String { UIImage(systemName: sign + ".fill") == nil ? sign : sign + ".fill" }
    static func sign(of thing: Thing?) -> String? { thing.map { $0.kind == .sign ? sign(named: $0.words) : sign($0.kind) } }

    static func sign(_ kind: Thing.Kind) -> String {
        switch kind {
        case .bar: return "rectangle.split.2x1"
        case .number: return "number"
        case .words: return "textformat"
        case .button: return "hand.tap"
        case .box: return "square.fill"
        case .disc: return "circle.fill"
        case .sign: return "star.fill"
        case .actor: return "pawprint.fill"
        }
    }

    /// What a thing looks like, where its name alone would not tell.
    static func portrait(of thing: Thing?, _ paint: Paint, _ mood: Thing.Mood? = nil) -> UIImage? {
        thing.flatMap { $0.kind == .actor ? Thing.portrait($0.words, mood ?? $0.mood, paint) : nil }
    }

    /// Each with its picture, and the word for it.
    static func moods(_ now: Thing.Mood?, of thing: Thing?, _ paint: Paint, _ name: (Thing.Mood) -> String, _ done: @escaping (Thing.Mood) -> Void) -> [UIAction] {
        Thing.Mood.allCases.map { mood in
            Choose.item(name(mood), picture: Thing.portrait(thing?.words ?? Thing.actors[0], mood, paint), isOn: mood == now) { done(mood) }
        }
    }

    /// Chosen by its picture, for a new one or in the place of another.
    private func pickActor(_ id: Int?) {
        Gallery.actors(on: self, draft.recipe.colour, now: draft.recipe.thing(id)?.words) { [unowned self] name in
            if let id { self.draft.change(thing: id) { $0.words = name } } else { self.draft.add(actor: name) }
            self.refresh()
            self.stage.arrive()
        }
    }

    private func undo() {
        draft.undo()
        // Its colour may be another one
        game.show(Editor(game, draft))
    }

    private func play() { Editor.play(draft, from: self) { [game, draft] in Editor(game, draft) } }

    /// Tries the level, then goes back to where it was tried from.
    static func play(_ draft: Draft, from screen: Screen, isSure: Bool = false, _ back: @escaping () -> Screen) {
        let game = screen.game
        if !isSure, draft.recipe.rules.contains(where: { $0.steps.contains { $0.kind == .nothing } }) {
            screen.ask(text("w_unfinished"), [
                screen.key(text("w_rules"), "see_rules") { game.show(RulesPage(game, draft)) },
                screen.key(text("w_play_anyway"), "anyway") { [unowned screen] in screen.dismissQuestion(); play(draft, from: screen, isSure: true, back) }
            ])
            return
        }
        guard draft.recipe.rules.contains(where: { $0.steps.contains { $0.kind == .win } }) else {
            // The rule nearly always meant, offered rather than explained
            let bar = draft.recipe.things.first { $0.kind == .bar }
            screen.ask(text(bar == nil ? "w_no_win" : "w_no_win_bar"), [screen.key(text(bar == nil ? "OK" : "back"), "ok") { [unowned screen] in screen.dismissQuestion() }]
                + (bar == nil ? [] : [screen.key(text("w_add"), "add_win") {
                    draft.change { $0.rules.append(Rule(when: When(kind: .atLeast, thing: bar?.id, amount: 100), then: [Step(kind: .win)])) }
                    play(draft, from: screen, back)
                }]))
            return
        }
        game.show(MadeLevel(game, draft.recipe) { isWon in
            if isWon { draft.won(); game.achievements.wonOwn(draft.item) } else { game.achievements.lostOwn() }
            let next = back()
            game.show(next)
            guard isWon else { return }
            next.reveal(from: Look.colour.paint(draft.recipe.colour).fill)
            next.ask(text("w_won"), [next.key("OK", "ok") { [unowned next] in next.dismissQuestion() }]
                + (Post.shared == nil ? [] : [next.key(text("w_share"), "share") { [unowned next] in next.dismissQuestion(); next.share(draft.item) }]))
        })
    }

    private func writeClue() {
        WordPad.open(on: self, draft.recipe.clue) { [unowned self] clue in self.draft.change { $0.clue = clue }; self.refresh() }
    }

    private func levelMenu() -> UIMenu {
        let recipe = draft.recipe
        let colours = UIMenu(title: text("w_colour"), image: UIImage(systemName: "paintpalette"), children: (1...7).map { place in
            let swatch = UIImage(systemName: "circle.fill")?.withTintColor(Look.colour.paint(place).fill, renderingMode: .alwaysOriginal)
            return UIAction(title: text("w_colour_\(place)"), image: swatch, state: recipe.colour == place ? .on : .off) { [unowned self] _ in
                self.draft.change { $0.colour = place }
                self.game.show(Editor(self.game, self.draft))
            }
        })
        let clue = Choose.item(text("w_clue"), sign: "questionmark", subtitle: recipe.clue.isEmpty ? text("w_no_clue") : Words.read(recipe.clue)) { [unowned self] in self.writeClue() }
        let decor = Choose.item(text("w_decor") + "…", sign: "photo", subtitle: text("w_decor_\(recipe.decor.isEmpty ? "none" : recipe.decor)")) { [unowned self] in
            Gallery.decors(on: self, recipe) { [unowned self] name in self.draft.change { $0.decor = name }; self.refresh() }
        }
        let delete = Choose.item(text("w_delete_level"), sign: "trash", isBad: true) { [unowned self] in
            self.ask(text("w_delete_sure"), [
                self.key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
                self.key(text("w_delete"), "delete") { [unowned self] in self.draft.delete(); self.game.show(Workshop(self.game)) }
            ])
        }
        let share = Post.shared == nil ? [] : [Choose.item(text("w_share"), sign: "square.and.arrow.up", subtitle: draft.item.isWon ? nil : text("w_not_won")) { [unowned self] in self.share(self.draft.item) }]
        return UIMenu(children: [clue, colours, decor] + share + [Choose.apart([delete])])
    }

    // MARK: What is selected

    private func showDetails() {
        details.subviews.forEach { $0.removeFromSuperview() }
        var x: CGFloat = 0
        func put(_ view: UIView) {
            details.addSubview(view)
            view.at(x + view.bounds.width / 2, 26)
            x += view.bounds.width + 8
        }
        defer {
            details.contentSize = CGSize(width: x, height: 52)
            if shown != draft.selected { details.contentOffset = .zero }
            shown = draft.selected
        }
        guard let id = draft.selected, let thing = draft.recipe.thing(id) else {
            put(Text(text(draft.recipe.things.isEmpty ? "w_add_first" : "w_select"), Fonts.medium(14), paint.ink).fit())
            return
        }
        func change(_ how: @escaping (inout Thing) -> Void) { draft.change(thing: id, how); refresh() }
        put(Text(draft.name(id), Fonts.heavy(16), paint.ink).fit())
        // What the thing does, from the thing itself
        let isTarget = thing.kind == .button, kinds: [When.Kind] = (thing.counts ? [.atLeast, .atMost] : []) + (isTarget ? [] : [.touching]) + [.press, .held, .release, .elsewhere, .over] + (isTarget ? [.touching] : [])
        put(Chip(text("w_rule"), paint, sign: "plus", isStrong: true, menu: UIMenu(title: draft.name(id), children: kinds.filter { $0 != .touching || draft.recipe.things.count > 1 }.map { kind -> UIMenuElement in
            // Its name in full, on the side where the sentence has it
            let words = text("w_when_\(kind.rawValue)"), name = draft.name(id)
            return Choose.item([.atLeast, .atMost, .touching].contains(kind) ? "\(name) \(words)…" : "\(words) \(name)", sign: "bolt") { [unowned self] in
                var when = When(kind: kind, thing: id, amount: kind == .atLeast ? (thing.kind == .bar ? 100 : 10) : 0)
                if kind.takesOther { when.other = self.draft.recipe.things.first { $0.id != id }?.id }
                self.draft.change { $0.rules.append(Rule(when: when, then: [self.draft.usualStep(for: kind)])) }
                self.game.show(RulesPage(self.game, self.draft, atEnd: true))
            }
        })).named("thing_rule"))
        if thing.counts {
            let some = thing.kind == .bar ? [0, 10, 25, 50, 75, 100] : [0, 1, 5, 10, 50, 100]
            put(Chip("\(text("w_start")) \(thing.value)", paint, menu: Choose.amount(thing.value, some, on: game) { new in
                change { $0.value = thing.kind == .bar ? new.clamped(0, 100) : new }
            }).named("value"))
        }
        if thing.kind == .number {
            put(Chip(thing.words.isEmpty ? text("w_name") : Words.read(thing.words), paint, sign: "tag") { [unowned self] in
                WordPad.open(on: self, thing.words) { new in change { $0.words = new } }
            }.named("name"))
        }
        if thing.kind == .words || thing.kind == .button {
            put(Chip(thing.words.isEmpty ? text("w_write") : Words.read(thing.words), paint, sign: "textformat") { [unowned self] in
                WordPad.open(on: self, thing.words) { new in change { $0.words = new } }
            }.named("words"))
        }
        if thing.kind == .sign {
            put(Chip(text("w_sign_which"), paint, menu: UIMenu(children: Thing.signs.map { sign in
                Choose.item(text("w_sign_\(sign)"), sign: Editor.sign(named: sign), isOn: sign == thing.words) { change { $0.words = sign } }
            })).named("sign"))
        }
        if thing.kind == .actor {
            put(Chip(text("w_sign_which"), paint, picture: Editor.portrait(of: thing, paint)) { [unowned self] in self.pickActor(id) }.named("actor"))
            put(Chip(text("w_mood_\(thing.mood.rawValue)"), paint, sign: "theatermasks", isStrong: thing.mood != .calm, menu: UIMenu(title: text("w_mood"), children: Editor.moods(thing.mood, of: thing, paint, { text("w_mood_\($0.rawValue)") }) { mood in change { $0.mood = mood } })).named("mood"))
        }
        let hide = Chip("", paint, sign: thing.isHidden ? "eye.slash.fill" : "eye", isStrong: thing.isHidden) { change { $0.isHidden.toggle() } }.named("hidden")
        hide.accessibilityLabel = text("w_hidden")
        hide.accessibilityTraits = thing.isHidden ? [.button, .selected] : .button
        put(hide)
        let twin = Chip("", paint, sign: "plus.square.on.square") { [unowned self] in
            self.draft.change { recipe in
                let new = recipe.add(thing.kind)
                var copy = Thing(id: new, kind: thing.kind)
                (copy.x, copy.y, copy.w, copy.h) = (min(1000, thing.x + 30), min(1000, thing.y + 50), thing.w, thing.h)
                (copy.turn, copy.value, copy.words, copy.tint, copy.mood) = (thing.turn, thing.value, thing.words, thing.tint, thing.mood)
                (copy.isHidden, copy.loose, copy.isMirrored, copy.roam, copy.pace) = (thing.isHidden, thing.loose, thing.isMirrored, thing.roam, thing.pace)
                recipe.things[recipe.things.count - 1] = copy
                self.draft.selected = new
            }
            self.refresh()
            self.stage.arrive()
        }.named("twin")
        twin.accessibilityLabel = text("w_twin")
        twin.isEnabled = draft.recipe.things.count < Recipe.mostThings
        put(twin)
        let bin = Chip("", paint, sign: "trash") { [unowned self] in
            let name = self.draft.name(id), before = self.draft.recipe.rules.count
            self.draft.change { $0.remove(id) }
            self.refresh()
            let gone = before - self.draft.recipe.rules.count
            guard gone > 0 else { return }
            self.ask(String(format: text("w_rules_gone"), name, gone), [
                self.key(text("w_undo"), "undo_remove") { [unowned self] in self.undo() },
                self.key("OK", "ok") { [unowned self] in self.dismissQuestion() }
            ])
        }.named("remove")
        bin.accessibilityLabel = text("w_delete")
        put(bin)
        let roams = Thing.Roam.allCases.map { way in Choose.item(text("w_roam_\(way.rawValue)"), isOn: way == thing.roam) { change { $0.roam = way } } }
        let paces = [(100, "small"), (250, "middle"), (500, "large")].map { pace, name in Choose.item(text("w_pace_\(name)"), isOn: pace == thing.pace, isOff: thing.roam == .no) { change { $0.pace = pace } } }
        put(Chip(text("w_roam_\(thing.roam.rawValue)"), paint, sign: "wind", isStrong: thing.roam != .no, menu: UIMenu(children: [Choose.apart(roams), Choose.apart(paces)])).named("roam"))
        // A character has colours of its own
        if thing.kind != .actor { put(Chip(text("w_colour"), paint, menu: Editor.tints(thing.tint) { tint in change { $0.tint = tint } }).named("tint")) }
        put(Chip("\(thing.turn)°", paint, sign: "rotate.right", menu: UIMenu(children: [0, 15, 30, 45, 90, 135, 180, 270].map { turn in
            Choose.item("\(turn)°", isOn: turn == thing.turn) { change { $0.turn = turn } }
        })).named("turn"))
        let loose = UIMenu(children: Thing.Loose.allCases.map { way in Choose.item(text("w_loose_\(way.rawValue)"), isOn: way == thing.loose) { change { $0.loose = way } } })
        put(Chip(text("w_loose_\(thing.loose.rawValue)"), paint, sign: thing.loose == .no ? "hand.raised.slash" : "hand.draw", isStrong: thing.loose != .no, menu: loose).named("loose"))
        put(toggle(text("w_mirrored"), "arrow.left.and.right.righttriangle.left.righttriangle.right", thing.isMirrored) { change { $0.isMirrored.toggle() } }.named("mirrored"))
    }

    private func toggle(_ title: String, _ sign: String, _ isOn: Bool, _ action: @escaping () -> Void) -> Chip {
        let chip = Chip(title, paint, sign: isOn ? "checkmark" : sign, isStrong: isOn, action)
        chip.accessibilityTraits = isOn ? [.button, .selected] : .button
        return chip
    }

    static func tints(_ now: Thing.Tint, _ done: @escaping (Thing.Tint) -> Void) -> UIMenu {
        UIMenu(children: Thing.Tint.allCases.map { tint in Choose.item(text("w_tint_\(tint.rawValue)"), isOn: tint == now) { done(tint) } })
    }
}

/// The level, still: a finger selects a thing, takes it along, or pulls its corner.
final class EditorStage: UIView {
    var onChange: (() -> Void)?
    /// The sign of the clue was pressed.
    var onClue: (() -> Void)?
    private let draft: Draft, paint: Paint, canvas: CGSize
    private var views: [ThingView] = []
    private var backdrop: (name: String, view: UIView?) = ("", nil)
    private let frameSign = UIView(), corner = UIView(), middle = UIView()
    private enum Hold { case moving(CGPoint), sizing(CGPoint) }
    private var hold: Hold?
    /// As it is under the finger, before it is let go.
    private var live: Thing?

    init(_ draft: Draft, _ paint: Paint, _ canvas: CGSize) {
        self.draft = draft
        self.paint = paint
        self.canvas = canvas
        super.init(frame: CGRect(origin: .zero, size: canvas))
        backgroundColor = paint.ground
        layer.borderColor = paint.line.cgColor
        layer.borderWidth = 2
        layer.cornerRadius = 14
        clipsToBounds = true
        frameSign.layer.borderColor = paint.ink.cgColor
        frameSign.layer.borderWidth = 2
        frameSign.layer.cornerRadius = 6
        corner.backgroundColor = paint.ink
        corner.sized(22, 22).layer.cornerRadius = 11
        middle.backgroundColor = paint.line
        middle.sized(2, canvas.height).at(canvas.width / 2, canvas.height / 2)
        for view in [frameSign, corner, middle] { view.isUserInteractionEnabled = false }
        // What the game itself puts in the corners
        for (sign, x) in [("chevron.left", 28), ("arrow.counterclockwise", 76), ("questionmark", canvas.width - 34)] as [(String, CGFloat)] {
            let view = symbol(sign, 22, paint.track)
            addSubview(view)
            view.at(x, 33)
        }
        named("stage")
    }

    required init?(coder: NSCoder) { nil }

    func refresh() {
        views.forEach { $0.removeFromSuperview() }
        var recipe = draft.recipe
        if backdrop.name != recipe.decor {
            backdrop.view?.removeFromSuperview()
            backdrop = (recipe.decor, recipe.backdrop(paint, canvas))
            backdrop.view.map { insertSubview($0, at: 0) }
        }
        if let live, let index = recipe.things.firstIndex(where: { $0.id == live.id }) { recipe.things[index] = live }
        views = ThingView.picture(recipe, paint, canvas, ghost: true)
        views.forEach(addSubview)
        if live == nil { for view in views { sway(view.layer, view.thing) } }
        for view in views {
            // Its number alone: a view that holds itself is never freed, and these are made again at each movement
            let id = view.thing.id
            view.onActivate = { [unowned self] in self.draft.selected = id; self.onChange?() }
            view.accessibilityLabel = draft.name(id)
            // For who cannot drag
            view.accessibilityCustomActions = [("w_do_left", -30, 0, 0), ("w_do_right", 30, 0, 0), ("w_do_up", 0, -50, 0), ("w_do_down", 0, 50, 0), ("w_do_widen", 0, 0, 20), ("w_narrow", 0, 0, -20)].map { name, x, y, w in
                UIAccessibilityCustomAction(name: text(name)) { [unowned self] _ in
                    self.draft.change(thing: id) {
                        $0.x = ($0.x + x).clamped(0, 1000)
                        $0.y = ($0.y + y).clamped(0, 1000)
                        $0.w = ($0.w + w).clamped(16, Int(self.canvas.width))
                        if $0.isSquare { $0.h = $0.w }
                    }
                    self.onChange?()
                    return true
                }
            }
        }
        let selected = views.first { $0.thing.id == draft.selected }
        for view in [frameSign, corner] { view.isHidden = selected == nil; addSubview(view) }
        guard let selected else { return }
        frameSign.transform = .identity
        frameSign.sized(selected.bounds.width + 12, selected.bounds.height + 12)
        frameSign.center = selected.center
        frameSign.transform = selected.transform
        corner.center = convert(CGPoint(x: frameSign.bounds.maxX, y: frameSign.bounds.maxY), from: frameSign)
        // Its frame goes along
        for layer in [frameSign.layer, corner.layer] { if live == nil { sway(layer, selected.thing) } else { layer.removeAllAnimations() } }
    }

    /// What goes about by itself does so here too, around its place.
    private func sway(_ layer: CALayer, _ thing: Thing) {
        ["sway.x", "sway.y"].forEach(layer.removeAnimation)
        guard thing.roam != .no else { return }
        let far = CGFloat(thing.reach(on: (canvas.width, canvas.height))), turns = (0...24).map { CGFloat($0) / 24 * 2 * .pi }
        func add(_ axis: String, _ values: [CGFloat]) {
            let sway = CAKeyframeAnimation(keyPath: "position.\(axis)")
            sway.values = values
            sway.duration = 4
            sway.repeatCount = .infinity
            sway.isAdditive = true
            layer.add(sway, forKey: "sway.\(axis)")
        }
        if thing.roam != .upAndDown { add("x", turns.map { sin($0) * far }) }
        if thing.roam != .across { add("y", turns.map { (thing.roam == .round ? -cos($0) : sin($0)) * far }) }
    }

    /// How far from its place what goes about is seen just now.
    private func drift(_ view: UIView?) -> CGPoint { view.map { ($0.layer.presentation()?.position ?? $0.layer.position) - $0.layer.position } ?? .zero }

    /// What was just added comes out of nothing.
    func arrive() {
        views.first { $0.thing.id == draft.selected }?.pop()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func thing(at p: CGPoint) -> Int? {
        func has(_ view: ThingView) -> Bool {
            let p = p - drift(view)
            let room = view.bounds
            return room.insetBy(dx: min(0, (room.width - 56) / 2), dy: min(0, (room.height - 56) / 2)).contains(view.convert(p, from: self))
        }
        // The one selected first: it may lie under another
        if let now = views.first(where: { $0.thing.id == draft.selected }), has(now) { return now.thing.id }
        return views.last(where: has)?.thing.id
    }

    func begin(_ p: CGPoint) {
        // The corner of something small is close to its middle, which moves it
        let away = drift(corner), corner = corner.center + away
        if let now = draft.recipe.thing(draft.selected), p.distance(to: corner) < min(34, p.distance(to: centre(now) + away)) {
            hold = .sizing(p - corner)
            live = now
            return
        }
        if p.distance(to: CGPoint(x: canvas.width - 34, y: 33)) < 36, thing(at: p) == nil { onClue?(); return }
        draft.selected = thing(at: p)
        live = draft.recipe.thing(draft.selected)
        let seen = drift(views.first { $0.thing.id == draft.selected })
        hold = live.map { .moving(p - centre($0) - seen) }
        onChange?()
    }

    private func centre(_ thing: Thing) -> CGPoint { CGPoint(x: CGFloat(thing.x) / 1000 * canvas.width, y: CGFloat(thing.y) / 1000 * canvas.height) }

    func pull(_ p: CGPoint) {
        guard var thing = live, let hold else { return }
        switch hold {
        case .moving(let grip):
            let to = p - grip
            thing.x = Int((to.x / canvas.width * 1000).rounded()).clamped(0, 1000)
            thing.y = Int((to.y / canvas.height * 1000).rounded()).clamped(0, 1000)
            // The middle holds it a little
            let isMiddle = abs(thing.x - 500) < 12
            if isMiddle { thing.x = 500 }
            // Felt, when it falls into place
            if isMiddle && live?.x != 500 { UISelectionFeedbackGenerator().selectionChanged() }
            if isMiddle { if middle.superview == nil { insertSubview(middle, at: backdrop.view == nil ? 0 : 1) } } else { middle.removeFromSuperview() }
        case .sizing(let grip):
            let from = p - grip - centre(thing), turn = -CGFloat(thing.turn) * .pi / 180
            let x = from.x * cos(turn) - from.y * sin(turn), y = from.x * sin(turn) + from.y * cos(turn)
            thing.w = Int((2 * x - 12).rounded()).clamped(16, Int(canvas.width))
            thing.h = Int((2 * y - 12).rounded()).clamped(8, Int(canvas.height))
            if thing.isSquare { thing.w = max(thing.w, thing.h).clamped(16, Int(canvas.height)); thing.h = thing.w }
        }
        live = thing
        refresh()
    }

    func letGo() {
        middle.removeFromSuperview()
        let new = live
        live = nil
        hold = nil
        if let new { draft.change(thing: new.id) { $0 = new } }
        onChange?()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { touches.first.map { begin($0.location(in: self)) } }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { touches.first.map { pull($0.location(in: self)) } }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { letGo() }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { letGo() }
}
