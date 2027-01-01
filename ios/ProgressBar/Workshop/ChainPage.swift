import UIKit

/// Puts levels one after the other, to be played in a row. They are copies: changing a level later leaves its chains alone.
final class ChainPage: Screen {
    private var item: Shelf.Item
    private let scroll = UIScrollView()
    private var shelf: Shelf { .shared }
    private var start: Chip!

    init(_ game: Game, _ item: Shelf.Item) {
        self.item = item
        super.init(game, look: .colour)
    }

    required init?(coder: NSCoder) { nil }

    override func opened() {
        scroll.frame = CGRect(x: 0, y: 56, width: W, height: H - 56)
        scroll.contentInsetAdjustmentBehavior = .never
        addSubview(scroll)
        let back = add(Chip("", paint, sign: "chevron.left") { [game] in game.show(Workshop(game)) }.named("back"), margin + 22, 28)
        back.accessibilityLabel = text("back")
        title(text("w_chain"), 24, W / 2, 28)
        start = Chip(text("play"), paint, sign: "play.fill", isStrong: true) { [unowned self] in self.play() }.named("try")
        add(start, W - margin - start.bounds.width / 2, 28)
        refresh()
    }

    private func change(_ how: (inout [Recipe]) -> Void) {
        if let now = shelf.items.first(where: { $0.id == item.id }) { item = now }
        how(&item.recipes)
        if !item.shares.isEmpty { item.isChanged = true }
        item.isWon = false
        item.reached = 0
        if item.recipes.isEmpty { shelf.remove(item.id) } else { shelf.save(item) }
        refresh()
    }

    private func refresh() {
        let isFirst = scroll.subviews.isEmpty
        scroll.subviews.forEach { $0.removeFromSuperview() }
        start.isEnabled = item.recipes.count > 1
        let grid = TileGrid(self, pops: isFirst), count = item.recipes.count
        grid.section(text("w_in_order"), item.recipes.enumerated().map { index, recipe in
            let tile = LevelTile(recipe, self, grid.size, rank: index + 1).named("link\(index + 1)")
            tile.showsMenuAsPrimaryAction = true
            tile.menu = UIMenu(children: [
                Choose.item(text("w_sooner"), sign: "arrow.left", isOff: index == 0) { [unowned self] in self.change { $0.swapAt(index, index - 1) } },
                Choose.item(text("w_later"), sign: "arrow.right", isOff: index == count - 1) { [unowned self] in self.change { $0.swapAt(index, index + 1) } },
                Choose.apart([Choose.item(text("w_take_out"), sign: "minus.circle", isBad: true) { [unowned self] in self.change { $0.remove(at: index) } }])
            ])
            return tile
        }, on: scroll)
        if item.recipes.isEmpty { grid.note(text("w_chain_empty"), on: scroll) }
        // One's own first, then those of friends; only what can be won may be given to somebody
        let all = shelf.mine.reversed() + shelf.received.filter { !$0.isChain }, won = all.filter(\.isWon)
        if count < Shelf.Item.longest {
            grid.section(text("w_add"), won.enumerated().map { index, level in
                // Without the tick of what is won: it would look chosen already
                let tile = LevelTile(level.recipes[0], self, grid.size).named("choice\(index + 1)")
                tile.onPress = { [unowned self] in
                    self.change { $0.append(level.recipes[0]) }
                    // Seen arriving at the end of the row
                    self.scroll.subviews.first { $0.accessibilityIdentifier == "link\(self.item.recipes.count)" }?.pop()
                }
                return tile
            }, on: scroll)
            if won.count < all.count { grid.note(text("w_only_won"), on: scroll) }
        }
        scroll.contentSize = CGSize(width: W, height: grid.y)
    }

    private func play() {
        let id = item.id, item = item
        Workshop.play(item, from: self, on: shelf) { [game, shelf] in
            game.show(ChainPage(game, shelf.items.first { $0.id == id } ?? item))
        }
    }
}
