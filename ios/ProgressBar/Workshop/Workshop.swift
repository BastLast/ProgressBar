import UIKit

/// The levels one made, and those one received, won or not.
final class Workshop: Screen {
    private let scroll = UIScrollView()
    private var shelf: Shelf { .shared }

    override func opened() {
        scroll.frame = bounds
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator = false
        addSubview(scroll)
        add(BackSign(self), 34, 34)
        refresh()
    }

    private func refresh() {
        scroll.subviews.forEach { $0.removeFromSuperview() }
        let columns = 4, gap: CGFloat = 12, wide: CGFloat = 156, high = (wide * H / W).rounded()
        let left = (W - CGFloat(columns) * wide - CGFloat(columns - 1) * gap) / 2
        var y: CGFloat = 14
        func section(_ name: String, _ tiles: [UIView]) {
            let words = Text(name, Fonts.heavy(22), paint.ink).fit()
            words.accessibilityTraits = .header
            scroll.addSubview(words)
            words.at(left + words.bounds.width / 2, y + 16)
            y += 40
            for (index, tile) in tiles.enumerated() {
                scroll.addSubview(tile)
                tile.at(left + wide / 2 + CGFloat(index % columns) * (wide + gap), y + high / 2 + CGFloat(index / columns) * (high + gap))
            }
            y += CGFloat((tiles.count + columns - 1) / columns) * (high + gap) + 14
        }
        let size = CGSize(width: wide, height: high), mine = shelf.mine, received = shelf.received
        let new = LevelTile(nil, self, size).named("new_level")
        new.onPress = { [game] in game.show(Editor(game, Draft(Shelf.Item(recipe: .first())))) }
        section(text("w_mine"), [new] + mine.reversed().enumerated().map { index, item in
            let tile = LevelTile(item, self, size).named("mine\(index + 1)")
            tile.onPress = { [game] in game.show(Editor(game, Draft(item))) }
            tile.menu = menu(item)
            return tile
        })
        if !received.isEmpty {
            section("\(text("w_received"))  \(received.filter(\.isWon).count)/\(received.count)", received.enumerated().map { index, item in
                let tile = LevelTile(item, self, size).named("received\(index + 1)")
                tile.onPress = { [unowned self] in self.play(item) }
                tile.menu = menu(item)
                return tile
            })
        }
        scroll.contentSize = CGSize(width: W, height: y)
    }

    /// Under a finger that stays.
    private func menu(_ item: Shelf.Item) -> UIMenu {
        UIMenu(children: [
            Choose.item(text("play"), sign: "play.fill") { [unowned self] in self.play(item) },
            Choose.item(text("w_delete"), sign: "trash", isBad: true) { [unowned self] in self.shelf.remove(item.id); self.refresh() }
        ])
    }

    private func play(_ item: Shelf.Item) {
        let lacks = MadeLevel.lacks(item.recipe, on: game.sensors)
        guard lacks.isEmpty else {
            let isAndroid = lacks.contains(where: When.onlyAndroid.contains), names = lacks.map { text("w_when_\($0.rawValue)") }.joined(separator: ", ")
            ask("\(text(isAndroid ? "w_only_android" : "w_lacks")) (\(names))", [
                key(text("back"), "stay") { [unowned self] in self.dismissQuestion() },
                key(text("w_play_anyway"), "anyway") { [unowned self] in self.start(item) }
            ])
            return
        }
        start(item)
    }

    private func start(_ item: Shelf.Item) {
        let game = game, shelf = shelf
        game.show(MadeLevel(game, item.recipe) { isWon in
            if isWon { var item = item; item.isWon = true; shelf.save(item) }
            game.show(Workshop(game))
        })
    }
}

/// A level in small, with whether it is won; or the key to make a new one.
private final class LevelTile: UIButton {
    var onPress: (() -> Void)?

    init(_ item: Shelf.Item?, _ screen: Screen, _ size: CGSize) {
        super.init(frame: .zero)
        sized(size.width, size.height)
        layer.cornerRadius = 14
        layer.borderWidth = 1
        layer.borderColor = screen.paint.line.cgColor
        clipsToBounds = true
        addAction(UIAction { [unowned self] _ in self.onPress?() }, for: .touchUpInside)
        addTarget(Sounds.shared, action: #selector(Sounds.touched), for: .touchDown)
        guard let item else {
            backgroundColor = screen.paint.fill
            let plus = symbol("plus", 30, screen.paint.onFill)
            addSubview(plus)
            plus.at(size.width / 2, size.height / 2)
            accessibilityLabel = text("w_new")
            return
        }
        let paint = screen.game.progress.look.paint(item.recipe.colour), canvas = CGSize(width: screen.W, height: screen.H)
        backgroundColor = paint.ground
        let small = UIView(frame: CGRect(origin: .zero, size: canvas))
        small.isUserInteractionEnabled = false
        small.isAccessibilityElement = false
        small.accessibilityElementsHidden = true
        ThingView.picture(item.recipe, paint, canvas).forEach(small.addSubview)
        small.transform = CGAffineTransform(scaleX: size.width / canvas.width, y: size.width / canvas.width)
        addSubview(small)
        small.at(size.width / 2, size.height / 2)
        let sign = symbol(item.isWon ? "checkmark.circle.fill" : "circle", 16, item.isWon ? paint.fill : paint.mid)
        addSubview(sign)
        sign.at(size.width - 15, 15)
        accessibilityLabel = item.recipe.clue.isEmpty ? text("w_level") : Words.read(item.recipe.clue)
        accessibilityValue = text(item.isWon ? "w_is_won" : "w_not_won")
    }

    required init?(coder: NSCoder) { nil }

    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
}
