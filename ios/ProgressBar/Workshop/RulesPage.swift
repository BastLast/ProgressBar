import UIKit

/// The rules of a level, each as a sentence made of menus: when this, if that, then so.
final class RulesPage: Screen {
    private let draft: Draft
    private let scroll = UIScrollView()
    private var undo: Chip!

    /// Opened on its last rule, when that one has just been made.
    private let atEnd: Bool

    init(_ game: Game, _ draft: Draft, atEnd: Bool = false) {
        self.draft = draft
        self.atEnd = atEnd
        super.init(game, place: draft.recipe.colour, look: .colour)
    }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        scroll.frame = CGRect(x: 0, y: 56, width: W, height: H - 56)
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.named("rules_list")
        addSubview(scroll)
        let back = add(Chip("", paint, sign: "chevron.left") { [unowned self] in self.game.show(Editor(self.game, self.draft)) }.named("back"), margin + 22, 28)
        back.accessibilityLabel = text("back")
        title(text("w_rules"), 24, W / 2, 28)
        undo = add(Chip(text("w_undo"), paint, sign: "arrow.uturn.backward") { [unowned self] in self.draft.undo(); self.refresh() }.named("undo"), 0, 28)
        undo.at(margin + 52 + undo.bounds.width / 2, 28)
        let start = Chip(text("w_try"), paint, sign: "play.fill", isStrong: true) { [unowned self] in
            Editor.play(self.draft, from: self) { [game = self.game, draft = self.draft] in RulesPage(game, draft) }
        }.named("try")
        add(start, W - margin - start.bounds.width / 2, 28)
        refresh()
        if atEnd { showEnd(animated: false) } else { scroll.contentOffset.y = draft.place.clamped(0, max(0, scroll.contentSize.height - scroll.bounds.height)) }
    }

    override func closed() { draft.place = scroll.contentOffset.y }

    /// Brought into sight, and pointed at.
    private func show(rule index: Int) {
        guard let card = scroll.subviews.first(where: { $0.accessibilityIdentifier == "rule\(index + 1)" }) else { return }
        scroll.scrollRectToVisible(card.frame, animated: true)
        card.beat(1.03, 0.3)
    }

    private func showEnd(animated: Bool) {
        scroll.setContentOffset(CGPoint(x: 0, y: max(0, scroll.contentSize.height - scroll.bounds.height)), animated: animated)
        // The one that was just made
        if let last = scroll.subviews.last(where: { $0.accessibilityIdentifier?.hasPrefix("rule") == true }) { last.beat(1.03, 0.3) }
    }

    /// Asks first when, as a sentence begins.
    private func newRule() -> Chip {
        let chip = Chip(text("w_new_rule"), paint, sign: "plus", isStrong: draft.recipe.rules.isEmpty, menu: whens(nil, onlyStates: false) { [unowned self] when in
            self.change { $0.rules.append(Rule(when: when, goesOn: when.kind == .always, then: [self.draft.usualStep(for: when.kind)])) }
            self.showEnd(animated: true)
        }).named("new_rule")
        chip.isEnabled = draft.recipe.rules.count < Recipe.mostRules
        return chip
    }

    private func change(_ how: @escaping (inout Recipe) -> Void) {
        draft.change(how)
        refresh()
    }

    private func refresh() {
        undo.isEnabled = draft.canUndo
        let left = scroll.contentOffset
        scroll.subviews.forEach { $0.removeFromSuperview() }
        var y: CGFloat = 4
        for index in draft.recipe.rules.indices {
            let card = card(index)
            scroll.addSubview(card)
            card.at(W / 2, y + card.bounds.height / 2)
            y += card.bounds.height + 10
        }
        // Where the next one goes
        let new = newRule()
        scroll.addSubview(new)
        new.at(W / 2, y + 6 + Chip.high / 2)
        y += Chip.high + 16
        scroll.contentSize = CGSize(width: W, height: y + 10)
        scroll.contentOffset = CGPoint(x: 0, y: left.y.clamped(0, max(0, scroll.contentSize.height - scroll.bounds.height)))
    }

    // MARK: A rule

    private func card(_ index: Int) -> UIView {
        let rule = draft.recipe.rules[index], width = W - 2 * margin
        let card = UIView().named("rule\(index + 1)")
        card.layer.borderColor = paint.line.cgColor
        card.layer.borderWidth = 1
        card.layer.cornerRadius = 18
        func set(_ how: @escaping (inout Rule) -> Void) { change { how(&$0.rules[index]) } }

        var lines: [[UIView]] = []
        // When
        var first: [UIView] = (rule.when.kind == .every ? [] : [say("w_when")]) + chips(rule.when, onlyStates: false, goesOn: rule.goesOn) { new in
            set { $0.when = new; if !new.kind.isState { $0.goesOn = false }; if new.kind == .always { ($0.goesOn, $0.wait, $0.nth, $0.isSingle, $0.isLucky) = (true, 0, 1, false, false) } }
        }
        // How often
        func often(_ nth: Int, _ isSingle: Bool, _ isLucky: Bool) -> String {
            isSingle ? text("w_first_only") : isLucky ? String(format: text("w_one_chance"), nth) : nth == 1 ? text("w_once") : String(format: text("w_one_in"), nth)
        }
        func way(_ nth: Int, _ isSingle: Bool, _ isLucky: Bool) -> UIAction {
            Choose.item(often(nth, isSingle, isLucky), isOn: !rule.goesOn && rule.nth == nth && rule.isSingle == isSingle && rule.isLucky == isLucky) {
                set { ($0.nth, $0.isSingle, $0.isLucky, $0.goesOn) = (nth, isSingle, isLucky, false) }
            }
        }
        var ways = [way(1, false, false), way(1, true, false)]
        if rule.when.kind.isState { ways.append(Choose.item(text("w_as_long"), isOn: rule.goesOn) { set { ($0.nth, $0.isSingle, $0.isLucky, $0.goesOn, $0.wait) = (1, false, false, true, 0) } }) }
        let counted = [UIMenu(title: text("w_count_times"), children: [2, 3, 4, 5, 7, 10].map { way($0, false, false) }), UIMenu(title: text("w_by_chance"), children: [2, 3, 5, 10].map { way($0, false, true) })]
        if ![.always, .every, .start].contains(rule.when.kind) { first.append(Chip(rule.goesOn ? text("w_as_long") : often(rule.nth, rule.isSingle, rule.isLucky), paint, menu: UIMenu(children: [Choose.apart(ways)] + counted)).named("often")) }
        if rule.ifs.count < Recipe.mostSteps {
            first.append(Chip(text("w_if"), paint, sign: "plus", menu: whens(nil, onlyStates: true, about: rule.when, orNot: { new in set { $0.ifs.append(Condition(when: new, isNot: true)) } }) { new in
                set { $0.ifs.append(Condition(when: new)) }
            }).named("add_if"))
        }
        lines.append(first)
        // If
        for (place, condition) in rule.ifs.enumerated() {
            let sign = Chip(text(condition.isNot ? "w_if_not" : "w_if"), paint, menu: UIMenu(children: [
                Choose.item(text("w_if"), isOn: !condition.isNot) { set { $0.ifs[place].isNot = false } },
                Choose.item(text("w_if_not"), isOn: condition.isNot) { set { $0.ifs[place].isNot = true } }
            ]))
            let gone = cross { set { $0.ifs.remove(at: place); if $0.ifs.isEmpty { $0.orElse = [] } } }
            lines.append([sign] + chips(condition.when, onlyStates: true, about: rule.when) { new in set { $0.ifs[place].when = new } } + [gone])
        }
        // Then, which may be later: all of it
        func delay() -> Chip {
            let tenths = Int((rule.wait * 10).rounded())
            return Chip(Choose.write(tenths, " s", true), paint, sign: "clock",
                        menu: Choose.amount(tenths, [0, 2, 5, 10, 20, 30, 50], unit: " s", tenths: true, on: game) { new in set { $0.wait = Double(new.clamped(0, 600)) / 10 } }).named("delay")
        }
        func pause(_ place: Int, _ step: Step) -> Chip {
            Chip("+ " + Choose.write(step.after, " s", true), paint, sign: "clock",
                 menu: Choose.amount(step.after, [0, 2, 5, 10, 20, 30, 50], unit: " s", tenths: true, on: game) { new in set { $0.then[place].after = new.clamped(0, 600) } }).named("pause")
        }
        for (place, step) in rule.then.enumerated() {
            let start: UIView = place == 0 ? say("w_then") : say("w_and")
            let remove = rule.then.count > 1 ? { set { $0.then.remove(at: place) } } : nil
            lines.append((rule.goesOn ? [start] : [start, place == 0 ? delay() : pause(place, step)]) + chips(step, goesOn: rule.goesOn, about: rule.when, remove: remove) { new in set { $0.then[place] = new } })
        }
        var last: [UIView] = []
        if rule.then.count < Recipe.mostSteps {
            last.append(Chip("", paint, sign: "plus", menu: steps(nil, about: rule.when) { new in set { $0.then.append(new) } }).named("add_step"))
            last[0].accessibilityLabel = text("w_add")
        }
        let twin = Chip("", paint, sign: "plus.square.on.square") { [unowned self] in self.change { $0.rules.insert(rule, at: index + 1) }; self.show(rule: index + 1) }
        twin.accessibilityLabel = text("w_twin")
        twin.isEnabled = draft.recipe.rules.count < Recipe.mostRules
        let bin = Chip("", paint, sign: "trash") { [unowned self] in
            // Shrinks away, before those below come up
            self.scroll.isUserInteractionEnabled = false
            UIView.animate(withDuration: 0.16, animations: { card.alpha = 0; card.transform = CGAffineTransform(scaleX: 0.94, y: 0.94) }, completion: { [weak self] _ in
                self?.scroll.isUserInteractionEnabled = true
                self?.change { $0.rules.remove(at: index) }
            })
        }.named("remove_rule")
        bin.accessibilityLabel = text("w_delete")
        lines[lines.count - 1] += last
        // Otherwise
        if !rule.ifs.isEmpty {
            for (place, step) in rule.orElse.enumerated() {
                lines.append([say(place == 0 ? "w_else" : "w_and")] + chips(step, goesOn: rule.goesOn, about: rule.when, remove: { set { $0.orElse.remove(at: place) } }) { new in set { $0.orElse[place] = new } })
            }
            if rule.orElse.count < Recipe.mostSteps {
                let more = Chip(rule.orElse.isEmpty ? text("w_else") : "", paint, sign: "plus", menu: steps(nil, about: rule.when) { new in set { $0.orElse.append(new) } }).named("add_else")
                more.accessibilityLabel = text("w_else")
                lines[lines.count - 1].append(more)
            }
        }
        // In the corner, where the sentence does not go
        for (view, x) in [(twin, width - 88), (bin, width - 36)] { card.addSubview(view); view.at(x, 10 + Chip.high / 2) }

        var y: CGFloat = 10
        for (index, line) in lines.enumerated() {
            var x: CGFloat = 14
            for view in line {
                // A long sentence goes on below
                if x > 14, x + view.bounds.width > width - (index == 0 && y == 10 ? 122 : 14) { x = 40; y += Chip.high + 6 }
                card.addSubview(view)
                view.at(x + view.bounds.width / 2, y + Chip.high / 2)
                x += view.bounds.width + 8
            }
            y += Chip.high + 6
        }
        func note(_ string: String) {
            let words = Text(string, Fonts.medium(13), paint.ink).fit(width - 28)
            words.textAlignment = .left
            card.addSubview(words)
            words.at(14 + words.bounds.width / 2, y + words.bounds.height / 2)
            y += words.bounds.height + 6
        }
        // Two ways to win are seldom meant
        let wins = draft.recipe.rules.filter { $0.steps.contains { $0.kind == .win } }.count
        if wins > 1, rule.steps.contains(where: { $0.kind == .win }) { note(String(format: text("w_ways_to_win"), wins)) }
        // What not every phone can feel is told at once, not to who receives the level
        for kind in [rule.when.kind] + rule.ifs.map(\.when.kind) + (rule.steps.contains { $0.kind == .readNorth } ? [.north] : []) {
            guard let warning = RulesPage.warning(kind) else { continue }
            note("⚠︎ " + warning)
        }
        return card.sized(width, y + 6)
    }

    static func warning(_ kind: When.Kind) -> String? {
        if When.onlyAndroid.contains(kind) { return text("w_only_android") }
        return When.rare.contains(kind) ? text("w_rare_\(kind.rawValue)") : nil
    }

    /// Takes one line away.
    private func cross(_ action: @escaping () -> Void) -> Chip {
        let chip = Chip("", paint, sign: "xmark", action)
        chip.backgroundColor = .clear
        chip.accessibilityLabel = text("w_delete")
        return chip
    }

    private func say(_ key: String) -> Text { Text(text(key), Fonts.heavy(16), paint.ink).fit() }

    // MARK: Menus

    /// What is meant, when nothing says it. `about` is the trigger of the rule, where there is one already.
    private func guess(_ suits: (Thing) -> Bool, isTouched: Bool = false, isMoved: Bool = false, isHidden: Bool? = nil, _ about: When? = nil) -> Int? {
        let things = draft.recipe.things.filter(suits)
        func first(_ fits: (Thing) -> Bool) -> Int? { things.first { fits($0) && $0.id == draft.selected }?.id ?? things.first(where: fits)?.id }
        let spoken = [about?.thing, about?.other].compactMap { $0 }
        if let isHidden, let id = first({ $0.isHidden == isHidden && !(isHidden == false && $0.counts) }) { return id }
        if isTouched {
            // A finger is for buttons, hardly ever for bars
            return things.first { spoken.contains($0.id) && !$0.counts }?.id ?? first { $0.kind == .button } ?? first { !$0.counts && $0.kind != .words } ?? things.first?.id
        }
        if isMoved {
            // Of two that meet, the one the player brought
            return things.first { spoken.contains($0.id) && $0.loose != .no }?.id ?? things.first { spoken.contains($0.id) && !$0.counts }?.id
                ?? first { $0.loose != .no } ?? first { !$0.counts && $0.kind != .words } ?? things.first?.id
        }
        return things.first { spoken.contains($0.id) }?.id ?? first { _ in true }
    }

    /// A new one, which can be placed later; a character is chosen by its picture first.
    private func make(_ kind: Thing.Kind, _ done: @escaping (Int) -> Void) {
        guard kind == .actor else {
            var id: Int?
            draft.change { id = $0.add(kind) }
            id.map(done)
            return
        }
        Gallery.actors(on: self, draft.recipe.colour) { [unowned self] name in
            self.draft.add(actor: name)
            self.draft.selected.map(done)
        }
    }

    private func other(than id: Int?, needsCount: Bool) -> Int? { draft.recipe.things.first { $0.id != id && (!needsCount || $0.counts) }?.id ?? id }

    private static func usual(_ kind: Step.Kind) -> Int {
        switch kind {
        case .add, .take, .widen, .heighten: return 10
        case .set: return 0
        case .random: return 6
        case .turn: return 90
        case .roll, .slide: return 300
        case .drift, .lean: return 100
        default: return 50
        }
    }

    private func things(_ now: Int?, _ suits: (Thing) -> Bool, _ done: @escaping (Int) -> Void) -> Chip {
        let known = draft.recipe.things.filter(suits).map { thing in
            Choose.item(draft.name(thing.id), sign: Editor.sign(of: thing), picture: Editor.portrait(of: thing, paint), isOn: thing.id == now) { done(thing.id) }
        }
        // What is missing is made from here, and can be placed later
        let kinds = Thing.Kind.allCases.filter { suits(Thing(id: 0, kind: $0)) }
        let new = UIMenu(title: text("w_add"), image: UIImage(systemName: "plus"), children: draft.recipe.things.count >= Recipe.mostThings ? [] : kinds.map { kind in
            Choose.item(text("w_\(kind.rawValue)") + (kind == .actor ? "…" : ""), sign: Editor.sign(kind)) { [unowned self] in self.make(kind, done) }
        })
        let current = draft.recipe.thing(now)
        return Chip(draft.name(now), paint, sign: current?.kind == .sign ? Editor.sign(of: current) : nil, picture: Editor.portrait(of: current, paint), menu: UIMenu(children: [Choose.apart(known), new]))
    }

    /// What most levels are made of comes first, all the rest one step further.
    /// A whole phrase where nothing else says what it is about: in a menu.
    static func pick(_ kind: When.Kind) -> String { other("w_pick_\(kind.rawValue)", "w_when_\(kind.rawValue)") }
    static func pick(_ kind: Step.Kind) -> String { other("w_pick_do_\(kind.rawValue)", "w_do_\(kind.rawValue)") }
    /// "Every 2 s" begins its sentence, where the others follow "when".
    private static func start(_ kind: When.Kind) -> String { let words = text("w_when_\(kind.rawValue)"); return kind == .every ? words.prefix(1).uppercased() + words.dropFirst() : words }
    /// A mood is a word of its own: "sleeps", "put to sleep".
    private static func feels(_ mood: Thing.Mood?) -> String { text("w_when_mood_\((mood ?? .calm).rawValue)") }
    private static func makes(_ mood: Thing.Mood?) -> String { text("w_do_mood_\((mood ?? .calm).rawValue)") }
    private static func other(_ key: String, _ usual: String) -> String { let words = text(key); return words == key ? text(usual) : words }

    private func whens(_ now: When?, onlyStates: Bool, about: When? = nil, orNot: ((When) -> Void)? = nil, _ done: @escaping (When) -> Void) -> UIMenu {
        func moods(_ done: @escaping (When) -> Void) -> [UIAction] {
            guard let id = now?.kind == .mood ? now?.thing : guess(When.Kind.mood.suits, about) else { return [] }
            return Editor.moods(now?.mood, of: draft.recipe.thing(id), paint, { text("w_mood_\($0.rawValue)") }) { mood in done(When(kind: .mood, thing: id, mood: mood)) }
        }
        func one(_ kind: When.Kind, _ done: @escaping (When) -> Void) -> UIAction {
            let isTouched = [.press, .release, .elsewhere, .held, .over].contains(kind), thing = guess(kind.suits, isTouched: isTouched, about)
            return Choose.item(Self.pick(kind), subtitle: When.onlyAndroid.contains(kind) ? text("w_only_android") : When.rare.contains(kind) ? text("w_not_all") : nil, isOn: kind == now?.kind, isOff: kind.takesThing && thing == nil || When.onlyAndroid.contains(kind)) { [unowned self] in
                var new = When(kind: kind)
                if kind.takesThing {
                    // From a bar that fills to a finger that presses, it is rarely the same thing
                    let kept = now?.kind.needsCount == kind.needsCount ? self.draft.recipe.thing(now?.thing) : nil
                    new.thing = kept?.id ?? thing
                }
                if kind.takesOther { new.other = self.other(than: new.thing, needsCount: kind.needsCount) }
                if kind.takesAmount { new.amount = kind.isInSeconds ? 20 : kind == .atLeast ? (self.draft.recipe.thing(new.thing)?.kind == .number ? 10 : 100) : 0 }
                done(new)
            }
        }
        func groups(onlyStates: Bool, _ done: @escaping (When) -> Void) -> [UIMenuElement] {
            When.groups.compactMap { group in
                let kinds = group.kinds.filter { $0.isState || !onlyStates }, items = group.name == "actor" ? moods(done) : kinds.map { one($0, done) }
                return items.isEmpty ? nil : UIMenu(title: text("w_group_\(group.name)"), children: items)
            }
        }
        // No more than a phone shows at once: what most levels need, then everything, by sort
        let usual: [When.Kind] = onlyStates ? [.atLeast] : [.press, .atLeast]
        var menu: [UIMenuElement] = (now?.kind == .mood ? [Choose.apart(moods(done))] : []) + usual.map { one($0, done) } + groups(onlyStates: onlyStates, done)
        if let orNot {
            menu.append(UIMenu(title: text("w_if_not"), image: UIImage(systemName: "nosign"), children: groups(onlyStates: true, orNot)))
        }
        return UIMenu(children: menu)
    }

    private func chips(_ when: When, onlyStates: Bool, goesOn: Bool = false, about: When? = nil, _ done: @escaping (When) -> Void) -> [UIView] {
        func set(_ how: (inout When) -> Void) { var new = when; how(&new); done(new) }
        let feeler = when.kind.takesMood ? Editor.portrait(of: draft.recipe.thing(when.thing), paint, when.mood) : nil
        var all: [UIView] = [Chip(when.kind.takesMood ? Self.feels(when.mood) : onlyStates || goesOn ? Self.other("w_if_\(when.kind.rawValue)", "w_when_\(when.kind.rawValue)") : Self.start(when.kind), paint, picture: feeler, widest: 330, menu: whens(when, onlyStates: onlyStates, about: about, done))]
        if when.kind.takesThing {
            // "The bar reaches", but "the finger presses the button"
            let thing = things(when.thing, when.kind.suits) { id in set { $0.thing = id } }
            all.insert(thing, at: [.press, .release, .elsewhere, .held, .over].contains(when.kind) ? 1 : 0)
        }
        if when.kind.takesOther { all.append(things(when.other, when.kind.suits) { id in set { $0.other = id } }) }
        if when.kind.isInSeconds {
            all.append(Chip(Choose.write(when.amount, " s", true), paint, menu: Choose.amount(when.amount, [5, 10, 20, 30, 50, 100], unit: " s", tenths: true, on: game) { new in set { $0.amount = new.clamped(0, 1000) } }))
        } else if when.kind.takesAmount {
            all.append(Chip("\(when.amount)", paint, menu: Choose.amount(when.amount, draft.recipe.thing(when.thing)?.kind == .bar ? [0, 10, 25, 50, 75, 100] : [0, 1, 2, 3, 5, 7, 10, 20], on: game) { new in set { $0.amount = new } }))
        }
        return all
    }

    private func steps(_ now: Step?, about: When? = nil, _ done: @escaping (Step) -> Void) -> UIMenu {
        let groups: [(name: String, kinds: [Step.Kind])] = [
            ("count", [.add, .take, .set, .copy, .measure, .random]),
            ("move", [.home, .jump, .left, .right, .up, .down, .goTo, .toward, .stick, .follow, .drift, .roll, .slide, .lean]),
            ("look", [.show, .hide, .toggle, .write, .paint, .turn, .turnTo, .widen, .heighten]),
            ("actor", [.mood]),
            ("read", [.readLight, .readTilt, .readNorth, .readTurn, .readSeconds, .readAway]),
            ("feel", [.fail, .sound, .buzz])
        ]
        func one(_ kind: Step.Kind) -> UIAction {
            let isMove = [.home, .left, .right, .up, .down, .jump, .goTo, .toward, .stick, .follow, .drift, .roll, .slide, .lean].contains(kind)
            let writes = kind == .write, thing = writes ? draft.recipe.things.first { $0.kind == .words || $0.kind == .button }?.id : guess(kind.suits, isMoved: isMove, isHidden: kind == .show ? true : nil, about)
            return Choose.item(Self.pick(kind), isOn: kind == now?.kind, isOff: kind.takesThing && thing == nil) { [unowned self] in
                var new = Step(kind: kind)
                if kind.takesThing {
                    // From counting to moving, it is rarely the same thing
                    let isAlike = now.map { $0.kind.takesThing && kind != .show && $0.kind.needsCount == kind.needsCount } ?? false, kept = isAlike ? now?.thing.flatMap(self.draft.recipe.thing) : nil
                    new.thing = !writes && kept.map(kind.suits) == true ? kept?.id : thing
                }
                if kind.takesOther { new.other = self.other(than: new.thing, needsCount: kind.otherCounts) }
                if kind.takesAmount { new.amount = [.add, .take].contains(kind) && self.draft.recipe.thing(new.thing)?.kind == .number ? 1 : Self.usual(kind) }
                if writes { new.words = "bravo" }
                done(new)
            }
        }
        func moods() -> [UIAction] {
            guard let id = now?.kind == .mood ? now?.thing : guess(Step.Kind.mood.suits, about) else { return [] }
            return Editor.moods(now?.mood, of: draft.recipe.thing(id), paint, { Self.makes($0).trimmingCharacters(in: [":", "："]) }) { mood in done(Step(kind: .mood, thing: id, mood: mood)) }
        }
        // Nobody thinks of setting to nothing what is to be emptied
        let empty = guess(\.counts, about).map { id in Choose.item(text("w_pick_empty")) { done(Step(kind: .set, thing: id)) } }
        let all: [UIMenuElement] = (now?.kind == .mood ? [Choose.apart(moods())] : []) + [one(.win), one(.reset)] + groups.compactMap { group in
            let items = group.name == "actor" ? moods() : (group.name == "count" ? empty.map { [$0] } ?? [] : []) + group.kinds.map(one)
            return items.isEmpty ? nil : UIMenu(title: text("w_steps_\(group.name)"), children: items)
        }
        return UIMenu(children: all)
    }

    private func chips(_ step: Step, goesOn: Bool, about: When?, remove: (() -> Void)?, _ done: @escaping (Step) -> Void) -> [UIView] {
        func set(_ how: (inout Step) -> Void) { var new = step; how(&new); done(new) }
        let isBar = draft.recipe.thing(step.thing)?.kind == .bar, isEmptying = step.kind == .set && step.amount == 0
        let feeler = step.kind.takesMood ? Editor.portrait(of: draft.recipe.thing(step.thing), paint, step.mood) : nil
        var all: [UIView] = [Chip(isEmptying ? text(isBar ? "w_empty_bar" : "w_empty") : step.kind.takesMood ? Self.makes(step.mood) : text("w_do_\(step.kind.rawValue)"), paint, picture: feeler, isStrong: step.kind == .nothing, menu: steps(step, about: about, done))]
        if step.kind.takesThing { all.insert(things(step.thing, step.kind.suits) { id in set { $0.thing = id } }, at: step.kind.comesAfter ? 0 : 1) }
        if step.kind.takesOther { all.append(things(step.other, { !step.kind.otherCounts || $0.counts }) { id in set { $0.other = id } }) }
        if step.kind.takesAmount && !isEmptying {
            let moves = [.left, .right, .up, .down, .toward, .widen, .heighten].contains(step.kind), unit = (moves ? " px" : "") + (goesOn && ![.set, .random, .drift, .lean].contains(step.kind) ? " /s" : ""), some = step.kind.needsCount ? [0, 1, 2, 5, 10, 20, 50, 100] : [10, 20, 50, 100, 200, 400]
            let sign = step.kind == .add && step.amount >= 0 ? "+" : step.kind == .take ? "−" : ""
            all.append(Chip("\(sign)\(step.amount)\(unit)", paint, menu: Choose.amount(step.amount, some, unit: unit, on: game) { new in set { $0.amount = new } }))
        }
        if step.kind == .write {
            all.append(Chip(step.words.isEmpty ? "…" : Words.read(step.words), paint, sign: "textformat") { [unowned self] in
                WordPad.open(on: self, step.words) { new in set { $0.words = new } }
            })
        }
        if step.kind == .sound {
            all.append(Chip(text("w_tune_\(step.tune.rawValue)"), paint, menu: UIMenu(children: Step.Tune.allCases.map { tune in
                Choose.item(text("w_tune_\(tune.rawValue)"), isOn: tune == step.tune) { set { $0.tune = tune } }
            })))
        }
        if step.kind == .paint { all.append(Chip(text("w_tint_\(step.tint.rawValue)"), paint, menu: Editor.tints(step.tint) { new in set { $0.tint = new } })) }
        if let remove { all.append(cross(remove)) }
        return all
    }
}
