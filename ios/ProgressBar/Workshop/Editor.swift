import UIKit

/// The level being made, saved at each change, and the way back.
final class Draft {
    private(set) var item: Shelf.Item
    private let shelf: Shelf
    private var past: [Recipe] = []
    var selected: Int?
    var recipe: Recipe { item.recipe }
    var canUndo: Bool { !past.isEmpty }

    init(_ item: Shelf.Item, on shelf: Shelf = .shared) {
        self.item = item
        self.shelf = shelf
    }

    /// A level changed has to be won again.
    func change(_ how: (inout Recipe) -> Void) {
        var recipe = item.recipe
        how(&recipe)
        guard recipe != item.recipe, recipe.isSound else { return }
        past = past.suffix(99) + [item.recipe]
        set(recipe)
    }

    func undo() { if let last = past.popLast() { set(last) } }

    private func set(_ recipe: Recipe) {
        item.recipe = recipe
        item.isWon = false
        if recipe.thing(selected) == nil { selected = nil }
        shelf.save(item)
    }

    func won() {
        item.isWon = true
        shelf.save(item)
    }

    func delete() { shelf.remove(item.id) }

    func change(thing id: Int, _ how: (inout Thing) -> Void) {
        change { recipe in recipe.things.firstIndex { $0.id == id }.map { how(&recipe.things[$0]) } }
    }

    /// "Button 2": things are told apart by their rank among those of their kind.
    func name(_ id: Int?) -> String {
        guard let thing = recipe.thing(id) else { return "?" }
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

    init(_ game: Game, _ draft: Draft) {
        self.draft = draft
        super.init(game, place: draft.recipe.colour)
    }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        stage = EditorStage(draft, paint, CGSize(width: W, height: H))
        let scale = min((W - 148) / W, (H - 76) / H)
        stage.transform = CGAffineTransform(scaleX: scale, y: scale)
        add(stage, W - 8 - W * scale / 2, 8 + H * scale / 2)
        stage.onChange = { [unowned self] in self.refresh() }
        details.frame = CGRect(x: 132, y: H - 60, width: W - 140, height: 52)
        details.showsHorizontalScrollIndicator = false
        details.contentInsetAdjustmentBehavior = .never
        addSubview(details)
        refresh()
    }

    /// Drawn again from the level, after any change.
    func refresh() {
        stage.refresh()
        tools.forEach { $0.removeFromSuperview() }
        let add = UIMenu(children: Thing.Kind.allCases.map { kind in
            Choose.item(text("w_\(kind.rawValue)"), sign: Editor.sign(kind)) { [unowned self] in
                self.draft.change { self.draft.selected = $0.add(kind) }
                self.refresh()
            }
        })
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
            self.add(chip.sized(116, Chip.high), 8 + 58, 8 + Chip.high / 2 + CGFloat(index) * gap)
        }
        tools = chips
        showDetails()
    }

    static func sign(_ kind: Thing.Kind) -> String {
        switch kind {
        case .bar: return "minus"
        case .number: return "number"
        case .words: return "textformat"
        case .button: return "hand.tap"
        case .box: return "square.fill"
        case .disc: return "circle.fill"
        case .sign: return "star.fill"
        }
    }

    private func undo() {
        draft.undo()
        // Its colour may be another one
        game.show(Editor(game, draft))
    }

    private func play() {
        guard draft.recipe.rules.contains(where: { $0.then.contains { $0.kind == .win } }) else {
            ask(text("w_no_win"), [key("OK", "ok") { [unowned self] in self.dismissQuestion() }])
            return
        }
        let game = game, draft = draft
        game.show(MadeLevel(game, draft.recipe) { isWon in
            if isWon { draft.won() }
            let editor = Editor(game, draft)
            game.show(editor)
            if isWon { editor.ask(text("w_won"), [editor.key("OK", "ok") { [unowned editor] in editor.dismissQuestion() }]) }
        })
    }

    private func levelMenu() -> UIMenu {
        let recipe = draft.recipe
        let colours = UIMenu(title: text("w_colour"), image: UIImage(systemName: "paintpalette"), children: (1...7).map { place in
            let colour = game.progress.look.paint(place)
            let swatch = UIImage(systemName: "circle.fill")?.withTintColor(game.progress.look == .full ? colour.ground : colour.fill, renderingMode: .alwaysOriginal)
            return UIAction(title: "\(place)", image: swatch, state: recipe.colour == place ? .on : .off) { [unowned self] _ in
                self.draft.change { $0.colour = place }
                self.game.show(Editor(self.game, self.draft))
            }
        })
        let words = Choose.words(recipe.clue) { [unowned self] clue in self.draft.change { $0.clue = clue }; self.refresh() }
        let clue = UIMenu(title: recipe.clue.isEmpty ? text("w_clue") : "\(text("w_clue")) : \(Words.read(recipe.clue))", image: UIImage(systemName: "questionmark"), children: words.children)
        let delete = Choose.item(text("w_delete_level"), sign: "trash", isBad: true) { [unowned self] in
            self.ask(text("w_delete_sure"), [
                self.key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
                self.key(text("w_delete"), "delete") { [unowned self] in self.draft.delete(); self.game.show(Workshop(self.game)) }
            ])
        }
        return UIMenu(children: [colours, clue, Choose.apart([delete])])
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
        defer { details.contentSize = CGSize(width: x, height: 52) }
        guard let id = draft.selected, let thing = draft.recipe.thing(id) else {
            put(Text(text("w_select"), Fonts.medium(14), paint.ink).fit())
            return
        }
        func change(_ how: @escaping (inout Thing) -> Void) { draft.change(thing: id, how); refresh() }
        put(Text(draft.name(id), Fonts.heavy(16), paint.ink).fit())
        if thing.counts {
            let some = thing.kind == .bar ? [0, 10, 25, 50, 75, 100] : [0, 1, 5, 10, 50, 100]
            put(Chip("\(text("w_start")) \(thing.value)", paint, menu: Choose.amount(thing.value, some, on: game) { new in
                change { $0.value = thing.kind == .bar ? new.clamped(0, 100) : new }
            }).named("value"))
        }
        if thing.kind == .words || thing.kind == .button {
            put(Chip(thing.words.isEmpty ? text("w_write") : Words.read(thing.words), paint, sign: "textformat", menu: Choose.words(thing.words) { new in change { $0.words = new } }).named("words"))
        }
        if thing.kind == .sign {
            put(Chip(text("w_sign_which"), paint, menu: UIMenu(children: Thing.signs.map { sign in
                Choose.item("", sign: sign + ".fill", isOn: sign == thing.words) { change { $0.words = sign } }
            })).named("sign"))
        }
        put(Chip(text("w_colour"), paint, menu: Editor.tints(thing.tint) { tint in change { $0.tint = tint } }).named("tint"))
        put(Chip("\(thing.turn)°", paint, sign: "rotate.right", menu: UIMenu(children: [0, 15, 30, 45, 90, 135, 180, 270].map { turn in
            Choose.item("\(turn)°", isOn: turn == thing.turn) { change { $0.turn = turn } }
        })).named("turn"))
        put(toggle(text("w_loose"), "hand.draw", thing.isLoose) { change { $0.isLoose.toggle() } }.named("loose"))
        put(toggle(text("w_hidden"), "eye.slash", thing.isHidden) { change { $0.isHidden.toggle() } }.named("hidden"))
        let twin = Chip("", paint, sign: "plus.square.on.square") { [unowned self] in
            self.draft.change { recipe in
                let new = recipe.add(thing.kind)
                var copy = Thing(id: new, kind: thing.kind)
                (copy.x, copy.y, copy.w, copy.h) = (min(1000, thing.x + 30), min(1000, thing.y + 50), thing.w, thing.h)
                (copy.turn, copy.value, copy.words, copy.tint) = (thing.turn, thing.value, thing.words, thing.tint)
                (copy.isHidden, copy.isLoose) = (thing.isHidden, thing.isLoose)
                recipe.things[recipe.things.count - 1] = copy
                self.draft.selected = new
            }
            self.refresh()
        }.named("twin")
        twin.accessibilityLabel = text("w_twin")
        twin.isEnabled = draft.recipe.things.count < Recipe.mostThings
        put(twin)
        let bin = Chip("", paint, sign: "trash") { [unowned self] in self.draft.change { $0.remove(id) }; self.refresh() }.named("remove")
        bin.accessibilityLabel = text("w_delete")
        put(bin)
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
    private let draft: Draft, paint: Paint, canvas: CGSize
    private var views: [ThingView] = []
    private let frameSign = UIView(), corner = UIView(), middle = UIView()
    private enum Hold { case moving(CGPoint), sizing }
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
        named("stage")
    }

    required init?(coder: NSCoder) { nil }

    func refresh() {
        views.forEach { $0.removeFromSuperview() }
        var recipe = draft.recipe
        if let live, let index = recipe.things.firstIndex(where: { $0.id == live.id }) { recipe.things[index] = live }
        views = ThingView.picture(recipe, paint, canvas, ghost: true)
        views.forEach(addSubview)
        for view in views { view.onActivate = { [unowned self] in self.draft.selected = view.thing.id; self.onChange?() } }
        let selected = views.first { $0.thing.id == draft.selected }
        for view in [frameSign, corner] { view.isHidden = selected == nil; addSubview(view) }
        guard let selected else { return }
        frameSign.transform = .identity
        frameSign.sized(selected.bounds.width + 12, selected.bounds.height + 12)
        frameSign.center = selected.center
        frameSign.transform = selected.transform
        corner.center = convert(CGPoint(x: frameSign.bounds.maxX, y: frameSign.bounds.maxY), from: frameSign)
    }

    private func thing(at p: CGPoint) -> Int? {
        func has(_ view: ThingView) -> Bool {
            let room = view.bounds
            return room.insetBy(dx: min(0, (room.width - 56) / 2), dy: min(0, (room.height - 56) / 2)).contains(view.convert(p, from: self))
        }
        // The one selected first: it may lie under another
        if let now = views.first(where: { $0.thing.id == draft.selected }), has(now) { return now.thing.id }
        return views.last(where: has)?.thing.id
    }

    func begin(_ p: CGPoint) {
        if draft.selected != nil, p.distance(to: corner.center) < 34 {
            hold = .sizing
            live = draft.recipe.thing(draft.selected)
            return
        }
        draft.selected = thing(at: p)
        live = draft.recipe.thing(draft.selected)
        hold = live.map { .moving(p - centre($0)) }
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
            if isMiddle { if middle.superview == nil { insertSubview(middle, at: 0) } } else { middle.removeFromSuperview() }
        case .sizing:
            let from = p - centre(thing), turn = -CGFloat(thing.turn) * .pi / 180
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
