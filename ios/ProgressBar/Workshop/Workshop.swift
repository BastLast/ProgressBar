import UIKit

/// The levels and the chains one made, and those one received, won or not.
final class Workshop: Screen {
    private let scroll = UIScrollView()
    private var shelf: Shelf { .shared }

    /// Making levels is for who knows them all: a run has to be finished first. Playing those of others is for everyone.
    static func isOpen(_ game: Game) -> Bool { game.run.wasFinished || isTested }

    /// On TestFlight, and in the simulator.
    static let isTested: Bool = {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }()

    override func opened() {
        scroll.frame = bounds
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator = false
        scroll.delaysContentTouches = true
        addSubview(scroll)
        add(BackSign(self), 34, 34)
        if Post.shared != nil {
            let code = Chip(text("code"), paint, sign: "square.and.arrow.down") { [unowned self] in self.askCode() }.named("code")
            add(code, W - max(64, margin) - code.bounds.width / 2, 30)
        }
        refresh()
    }

    private func refresh() {
        let isFirst = scroll.subviews.isEmpty
        scroll.subviews.forEach { $0.removeFromSuperview() }
        let grid = TileGrid(self, pops: isFirst && Workshop.justWon == nil), wins = shelf.items.filter { $0.isWon && !$0.isChain }.count
        if Workshop.isOpen(game) {
            let new = LevelTile(sign: "plus", text("w_new"), self, grid.size).named("new_level")
            new.onPress = { [game] in game.show(TemplatesPage(game)) }
            grid.section(text("w_mine"), [new] + shelf.mine.reversed().enumerated().map { index, item in
                tile(item, grid.size, "mine\(index + 1)") { [game] in game.show(Editor(game, Draft(item))) }
            }, on: scroll)
            // Nothing to put in a chain before that
            if wins >= 2 || !shelf.chains.isEmpty {
                let link = LevelTile(sign: "link", text("w_new_chain"), self, grid.size).named("new_chain")
                link.onPress = { [game] in game.show(ChainPage(game, Shelf.Item([], isChain: true))) }
                grid.section(text("w_chains"), [link] + shelf.chains.reversed().enumerated().map { index, item in
                    tile(item, grid.size, "chain\(index + 1)") { [game] in game.show(ChainPage(game, item)) }
                }, on: scroll)
            } else {
                grid.note(text("w_chains_later"), on: scroll)
            }
        } else {
            grid.section(text("w_title"), [], on: scroll)
            grid.note(text(game.run.isUnlocked ? "w_locked" : "w_locked_far"), on: scroll)
        }
        let received = shelf.received.filter { !$0.isExample }, examples = shelf.received.filter(\.isExample)
        for (name, items) in [("received", received), ("example", examples)] where !items.isEmpty {
            grid.section("\(text("w_\(name)"))  \(items.filter(\.isWon).count)/\(items.count)", items.enumerated().map { index, item in
                tile(item, grid.size, "\(name)\(index + 1)") { [unowned self] in self.play(item) }
            }, on: scroll)
        }
        scroll.contentSize = CGSize(width: W, height: grid.y)
        guard let won = Workshop.justWon, let tile = scroll.subviews.compactMap({ $0 as? LevelTile }).first(where: { $0.id == won }) else { return }
        Workshop.justWon = nil
        // Wherever it is in the list, it is seen getting its tick
        scroll.scrollRectToVisible(tile.frame.insetBy(dx: 0, dy: -20), animated: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) { tile.cheer() }
    }

    /// The level that was won just before this screen came back.
    private static var justWon: UUID?

    private func askCode() {
        let field = CodeField(paint)
        func go() {
            let typed = field.text ?? ""
            guard let code = Post.read(typed) else { self.secret(typed, field); return }
            receive(code) { [unowned self] item in
                Workshop.justWon = item.id
                self.refresh()
                item.isReceived ? self.play(item) : self.ask(text("w_is_yours"), [self.key("OK", "ok") { [unowned self] in self.dismissQuestion() }])
            }
        }
        field.onDone = go
        ask(text("code"), field: field, atTop: true, [key(text("back"), "close") { [unowned self] in self.dismissQuestion() }, key("OK", "ok", go)])
        field.becomeFirstResponder()
    }

    /// What is no code of a level may be the secret one, or a word that makes one smile. Wrong, it is shaken, as a bar would be.
    private func secret(_ typed: String, _ field: CodeField) {
        if let surprise = Surprise.of(typed) {
            dismissQuestion()
            play(surprise)
            return
        }
        let answer = game.progress.enter(code: typed)
        guard answer != .wrong else {
            field.shakeSideways()
            UIAccessibility.post(notification: .announcement, argument: text("code_wrong"))
            Sounds.shared.play(.fail)
            return
        }
        dismissQuestion()
        if answer == .right { Sounds.shared.play(.token) }
        game.achievements.send()
        ask(text(answer == .used ? "code_used" : "code_good"), [key("OK", "ok") { [unowned self] in self.dismissQuestion() }])
    }

    private func tile(_ item: Shelf.Item, _ size: CGSize, _ name: String, _ action: @escaping () -> Void) -> LevelTile {
        let tile = LevelTile(item, self, size).named(name)
        tile.onPress = action
        // Under a finger that stays
        var more: [UIMenuElement] = []
        if item.isExample, Workshop.isOpen(game) {
            more.append(Choose.item(text("w_see_how"), sign: "wrench.and.screwdriver") { [game] in
                let editor = Editor(game, Draft(Shelf.Item(item.recipes)))
                game.show(editor)
                editor.ask(text("w_is_copy"), [editor.key("OK", "ok") { [unowned editor] in editor.dismissQuestion() }])
            })
        }
        if Post.shared != nil {
            if item.isReceived {
                if item.code != nil { more.append(Choose.item(text("w_report"), sign: "exclamationmark.bubble") { [unowned self] in self.report(item) }) }
            } else {
                let note = item.share.map { Post.write($0.code) } ?? (item.isChanged ? text("w_changed") : item.isWon ? nil : text("w_not_won"))
                more.append(Choose.item(text("w_share"), sign: "square.and.arrow.up", subtitle: note) { [unowned self] in self.share(item) })
                if item.shares.contains(where: { $0.key != nil }) {
                    more.append(Choose.item(text("w_take_back"), sign: "arrow.uturn.backward") { [unowned self] in self.takeBack(item) { [unowned self] in self.refresh() } })
                }
            }
        }
        if !item.isReceived { more.insert(Choose.item(text("w_edit"), sign: "pencil", action), at: 0) }
        tile.menu = UIMenu(children: [Choose.item(text("play"), sign: "play.fill", isOff: item.recipes.isEmpty) { [unowned self] in self.play(item) }] + more + [
            Choose.item(text("w_delete"), sign: "trash", isBad: true) { [unowned self] in
                self.ask(text(item.isChain ? "w_delete_chain_sure" : "w_delete_sure"), [
                    self.key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
                    self.key(text("w_delete"), "delete") { [unowned self] in self.dismissQuestion(); self.shelf.remove(item.id); self.refresh() }
                ])
            }
        ])
        // And for who does not think of staying
        let corner = UIButton(type: .custom)
        let dots = symbol("ellipsis", 15, Look.colour.paint(1).ink)
        corner.sized(44, 36)
        corner.addSubview(dots)
        dots.at(22, 18)
        corner.menu = tile.menu
        corner.showsMenuAsPrimaryAction = true
        if #available(iOS 16, *) { corner.preferredMenuElementOrder = .fixed }
        corner.accessibilityLabel = text("w_more")
        corner.named(name + "_more")
        tile.addSubview(corner)
        corner.at(size.width - 22, size.height - 16)
        return tile
    }

    private func play(_ item: Shelf.Item) {
        let item = shelf.items.first { $0.id == item.id } ?? item
        Workshop.play(item, from: self, on: shelf) { [game] in game.show(Workshop(game)) }
    }

    /// Plays a level, or a chain from where it was left, then goes back; whoever lacks a sensor is told first.
    static func play(_ item: Shelf.Item, from screen: Screen, on shelf: Shelf, _ back: @escaping () -> Void) {
        let game = screen.game
        var lacks: [When.Kind] = []
        for kind in item.recipes.flatMap({ MadeLevel.lacks($0, on: game.sensors) }) where !lacks.contains(kind) { lacks.append(kind) }
        guard !lacks.isEmpty else { start(item, game, shelf, back); return }
        let isAndroid = lacks.contains(where: When.onlyAndroid.contains), names = lacks.map { text("w_when_\($0.rawValue)") }.joined(separator: ", ")
        screen.ask("\(text(isAndroid ? "w_only_android" : "w_lacks")) (\(names))", [
            screen.key(text("back"), "stay") { [unowned screen] in screen.dismissQuestion() },
            screen.key(text("w_play_anyway"), "anyway") { start(item, game, shelf, back) }
        ])
    }

    private static func start(_ item: Shelf.Item, _ game: Game, _ shelf: Shelf, from colour: UIColor? = nil, _ back: @escaping () -> Void) {
        guard let recipe = item.next else { return }
        let own = Look.colour.paint(recipe.colour).fill
        game.show(MadeLevel(game, recipe, from: colour, rank: item.isChain ? (item.reached + 1, item.recipes.count) : nil) { isWon in
            guard isWon else { back(); return }
            var item = item
            if item.isReceived { item.code.map { game.achievements.wonReceived($0, item.reached) } } else { game.achievements.wonOwn(item) }
            let isOver = item.win()
            shelf.save(item)
            // The colour goes on into the next one, as from a level of the game to the next
            guard isOver else { start(item, game, shelf, from: own, back); return }
            justWon = item.id
            if item.isChain { game.achievements.finishedChain(of: item.recipes.count) }
            back()
            game.screen?.reveal(from: own)
            guard item.isChain, let screen = game.screen else { return }
            screen.ask(String(format: text("w_chain_won"), item.recipes.count), [screen.key("OK", "ok") { [unowned screen] in screen.dismissQuestion() }])
        })
    }
}

/// What a new level starts from.
final class TemplatesPage: Screen {
    override func opened() {
        let scroll = UIScrollView(frame: bounds)
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator = false
        addSubview(scroll)
        add(BackSign(self), 34, 34).onPress = { [game] in game.show(Workshop(game)) }
        let grid = TileGrid(self)
        grid.section(text("w_start_from"), Templates.all.map { template in
            let tile = LevelTile(template.recipe, self, grid.size, caption: text("w_from_\(template.name)")).named("from_\(template.name)")
            tile.onPress = { [game] in game.show(Editor(game, Draft(Shelf.Item([template.recipe])))) }
            return tile
        }, on: scroll)
        scroll.contentSize = CGSize(width: W, height: grid.y)
    }
}

/// Lays tiles four by four, under titles.
final class TileGrid {
    let size: CGSize
    private(set) var y: CGFloat = 14
    /// Whether its tiles come out one after the other, as the numbers of the levels do: when the screen opens only.
    private let pops: Bool
    private var popped = 0
    private let columns = 4, gap: CGFloat = 12, left: CGFloat, screen: Screen

    init(_ screen: Screen, pops: Bool = true) {
        self.screen = screen
        self.pops = pops
        let wide = min(170, (screen.W - 2 * max(64, screen.margin) - 36) / 4)
        size = CGSize(width: wide, height: (wide * screen.H / screen.W).rounded())
        left = (screen.W - 4 * wide - 36) / 2
    }

    func section(_ name: String, _ tiles: [UIView], on view: UIView) {
        let words = Text(name, Fonts.heavy(22), screen.paint.ink).fit()
        words.accessibilityTraits = .header
        view.addSubview(words)
        words.at(left + words.bounds.width / 2, y + 16)
        y += 40
        // Those of a section are all alike
        let high = tiles.first?.bounds.height ?? size.height
        for (index, tile) in tiles.enumerated() {
            view.addSubview(tile)
            if pops { tile.pop(after: Double(min(popped, 16)) * 0.015); popped += 1 }
            tile.at(left + size.width / 2 + CGFloat(index % columns) * (size.width + gap), y + tile.bounds.height / 2 + CGFloat(index / columns) * (high + gap))
        }
        y += CGFloat((tiles.count + columns - 1) / columns) * (high + gap) + (tiles.isEmpty ? 0 : 14)
    }

    func note(_ string: String, on view: UIView) {
        let words = Text(string, Fonts.medium(15), screen.paint.ink).fit(screen.W - 2 * left)
        words.textAlignment = .left
        view.addSubview(words)
        words.at(left + words.bounds.width / 2, y + words.bounds.height / 2)
        y += words.bounds.height + 20
    }
}

/// A level in small, with whether it is won; or a key as large.
final class LevelTile: UIButton {
    var onPress: (() -> Void)?
    private(set) var id: UUID?
    private var tick: UIView?
    /// What has an edge: a name may stand below it.
    private let board = UIView()
    private static let caption: CGFloat = 21

    /// Jumps, and its tick with it.
    func cheer() {
        hop(12, 0.45)
        tick?.beat(2.2, 0.45)
    }


    private init(_ screen: Screen, _ size: CGSize) {
        super.init(frame: .zero)
        sized(size.width, size.height)
        board.frame = bounds
        board.isUserInteractionEnabled = false
        board.layer.cornerRadius = 14
        board.layer.borderWidth = 1
        board.layer.borderColor = screen.paint.line.cgColor
        board.clipsToBounds = true
        addSubview(board)
        addAction(UIAction { [unowned self] _ in self.onPress?() }, for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
    }

    convenience init(sign: String, _ name: String, _ screen: Screen, _ size: CGSize) {
        self.init(screen, size)
        board.backgroundColor = screen.paint.fill
        let image = symbol(sign, 26, screen.paint.onFill), words = Text(name, Fonts.heavy(13), screen.paint.onFill)
        words.numberOfLines = 1
        words.adjustsFontSizeToFitWidth = true
        words.fit(size.width - 16)
        board.addSubview(image)
        board.addSubview(words)
        image.at(size.width / 2, size.height / 2 - 11)
        words.at(size.width / 2, size.height - 16)
        accessibilityLabel = name
    }

    convenience init(_ item: Shelf.Item, _ screen: Screen, _ size: CGSize) {
        self.init(item.next, screen, size)
        id = item.id
        let paint = Look.colour.paint(item.next?.colour ?? 1)
        let sign = symbol(item.isWon ? "checkmark.circle.fill" : "circle", 16, item.isWon ? paint.fill : paint.mid)
        // An empty ring on one's own would look like a box to tick
        sign.isHidden = !item.isWon && !item.isReceived
        tick = sign
        addSubview(sign)
        sign.at(size.width - 15, 15)
        accessibilityValue = text(item.isWon ? "w_is_won" : "w_not_won")
        // Out there, as it is now or as it was
        if !item.shares.isEmpty {
            let out = symbol(item.isChanged ? "arrow.triangle.2.circlepath" : "square.and.arrow.up", 13, paint.ink)
            addSubview(out)
            out.at(size.width - 36, 14)
        }
        guard item.isChain else { return }
        badge("\(item.reached > 0 ? "\(item.reached)/" : "")\(item.recipes.count)", "link", paint)
        accessibilityLabel = "\(text("w_chain")) \(item.recipes.count)"
    }

    /// Drawn once, as a picture: a level may hold forty things.
    convenience init(_ recipe: Recipe?, _ screen: Screen, _ size: CGSize, rank: Int? = nil, caption: String? = nil) {
        self.init(screen, size)
        let paint = Look.colour.paint(recipe?.colour ?? 1)
        board.backgroundColor = paint.ground
        if let recipe {
            let canvas = CGSize(width: screen.W, height: screen.H), scale = size.width / canvas.width
            let picture = UIGraphicsImageRenderer(size: size).image { context in
                context.cgContext.scaleBy(x: scale, y: scale)
                if let backdrop = recipe.backdrop(paint, canvas) {
                    context.cgContext.saveGState()
                    context.cgContext.translateBy(x: canvas.width / 2, y: canvas.height / 2)
                    backdrop.print()
                    context.cgContext.restoreGState()
                }
                for view in ThingView.picture(recipe, paint, canvas) where !view.isHidden {
                    context.cgContext.saveGState()
                    context.cgContext.translateBy(x: view.center.x, y: view.center.y)
                    context.cgContext.concatenate(view.transform)
                    context.cgContext.translateBy(x: -view.bounds.width / 2, y: -view.bounds.height / 2)
                    view.layoutIfNeeded()
                    view.layer.render(in: context.cgContext)
                    context.cgContext.restoreGState()
                }
            }
            let image = UIImageView(image: picture)
            image.frame = CGRect(origin: .zero, size: size)
            board.addSubview(image)
        }
        if let caption {
            sized(size.width, size.height + LevelTile.caption)
            board.frame = CGRect(origin: .zero, size: size)
            let words = Text(caption, Fonts.heavy(13), paint.ink)
            words.numberOfLines = 1
            words.adjustsFontSizeToFitWidth = true
            words.minimumScaleFactor = 0.6
            words.fit(size.width - 12)
            addSubview(words)
            words.at(size.width / 2, size.height + LevelTile.caption / 2 + 1)
        }
        if let rank { badge("\(rank)", nil, paint) }
        accessibilityLabel = caption ?? (rank.map { "\($0). " } ?? "") + (recipe.map { $0.clue.isEmpty ? text("w_one_level") : Words.read($0.clue) } ?? text("w_one_level"))
    }

    /// The one chosen now, among others.
    func mark(_ colour: UIColor) {
        board.layer.borderColor = colour.cgColor
        board.layer.borderWidth = 3
        accessibilityTraits.insert(.selected)
    }

    private func badge(_ words: String, _ sign: String?, _ paint: Paint) {
        let label = Text(words, Fonts.heavy(13), paint.onFill).fit(), box = UIView(), image = sign.map { symbol($0, 11, paint.onFill) }
        let wide = label.bounds.width + (image.map { $0.bounds.width + 4 } ?? 0) + 14
        box.isUserInteractionEnabled = false
        box.backgroundColor = paint.fill
        box.layer.cornerRadius = 10
        box.sized(max(20, wide), 20)
        addSubview(box)
        box.at(6 + box.bounds.width / 2, 16)
        box.addSubview(label)
        label.at(box.bounds.width - 7 - label.bounds.width / 2, 10)
        if let image { box.addSubview(image); image.at(7 + image.bounds.width / 2, 10) } else { label.at(box.bounds.midX, 10) }
    }

    required init?(coder: NSCoder) { nil }

    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
}
