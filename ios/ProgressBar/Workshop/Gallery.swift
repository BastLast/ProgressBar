import UIKit

/// Pictures to choose from, over the screen: a character or a backdrop is known by what it looks like, not by its name.
final class Gallery: UIView {
    /// What each picture stands for, its name, and the level it shows.
    typealias Choice = (key: String, name: String, recipe: Recipe)

    private init(_ screen: Screen, _ title: String, _ choices: [Choice], now: String?, _ done: @escaping (String) -> Void) {
        super.init(frame: screen.bounds)
        backgroundColor = screen.paint.ground
        layer.zPosition = 85
        accessibilityViewIsModal = true
        let scroll = UIScrollView(frame: bounds), grid = TileGrid(screen)
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator = false
        addSubview(scroll)
        grid.section(title, choices.map { choice in
            let tile = LevelTile(choice.recipe, screen, grid.size, caption: choice.name).named("pick_\(choice.key.isEmpty ? "none" : choice.key)")
            tile.onPress = { [unowned self] in self.removeFromSuperview(); done(choice.key) }
            if choice.key == now { tile.mark(screen.paint.fill) }
            return tile
        }, on: scroll)
        scroll.contentSize = CGSize(width: screen.W, height: grid.y)
        let back = BackSign(screen).named("close_gallery")
        back.onPress = { [unowned self] in self.removeFromSuperview() }
        addSubview(back)
        back.at(34, 34)
    }

    required init?(coder: NSCoder) { nil }

    override func accessibilityPerformEscape() -> Bool { removeFromSuperview(); return true }

    private static func open(on screen: Screen, _ title: String, _ choices: [Choice], now: String?, _ done: @escaping (String) -> Void) {
        let gallery = Gallery(screen, title, choices, now: now, done)
        screen.addSubview(gallery)
        UIAccessibility.post(notification: .screenChanged, argument: gallery)
    }

    static func actors(on screen: Screen, _ colour: Int, now: String? = nil, _ done: @escaping (String) -> Void) {
        open(on: screen, text("w_actor"), Thing.actors.map { name in
            var recipe = Recipe(), one = Thing(id: 1, kind: .actor)
            (one.words, one.x, one.y, one.w, one.h) = (name, 500, 500, 330, 330)
            (recipe.colour, recipe.things) = (colour, [one])
            return (name, text("w_actor_\(name)"), recipe)
        }, now: now, done)
    }

    /// The level itself, in front of each of them.
    static func decors(on screen: Screen, _ recipe: Recipe, _ done: @escaping (String) -> Void) {
        open(on: screen, text("w_decor"), ([""] + Recipe.decors).map { name in
            var recipe = recipe
            recipe.decor = name
            return (name, text("w_decor_\(name.isEmpty ? "none" : name)"), recipe)
        }, now: recipe.decor, done)
    }
}
