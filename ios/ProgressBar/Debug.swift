#if DEBUG
import UIKit

/// What the tests and the screenshots ask of the game, by launch arguments. None of it is in the App Store.
///
///     -id 62           opens the level of this id, which is not the number it shows
///     -look full          paints the game with this look
///     -hard YES           opens it in its HARDCORE version, for nothing; -climb 37 goes on with a climb from this place
///     -then fall          falls three seconds later, or wins with -then win
///     -clean YES          forgets every save
///     -unlocked YES       every level won
///     -gesture shake      a phone held as told by `FakeSensors`
///     -clues 2            that many clues already asked for
///     -screen settings    opens a screen; -draft /a/level.json with -screen editor opens that level in the workshop
///     -offer YES          lets the game propose Game Center, which would cover the rest
///     -heard YES          lets the noises out of the simulator, mute otherwise
///     -recipes /a/folder  draws each made level of its .json files (see `Remake`) beside it, then stops
///     -shots /a/folder    draws every screen and level into this folder, then stops
enum Debug {
    private static var options: UserDefaults { .standard }

    static func sensors() -> Sensors? {
        guard let gesture = options.string(forKey: "gesture") else { return nil }
        let fake = FakeSensors()
        fake.motion = FakeSensors.gesture(gesture)
        return fake
    }

    static func prepare() {
        if options.bool(forKey: "clean"), let id = Bundle.main.bundleIdentifier { options.removePersistentDomain(forName: id); options.removePersistentDomain(forName: Hard.suite) }
        if !options.bool(forKey: "offer") { options.set(true, forKey: "achievements.offered") }
        if options.bool(forKey: "unlocked") { options.set(Levels.order.map(String.init).joined(separator: ","), forKey: "done") }
    }

    static func start(_ game: Game) -> Bool {
        if let folder = options.string(forKey: "shots") {
            shoot(game, folder)
            return true
        }
        if let folder = options.string(forKey: "recipes") {
            shootRecipes(game, folder)
            return true
        }
        if options.integer(forKey: "climb") > 0 { game.hard.imagine(upTo: options.integer(forKey: "climb")) }
        if let screen = options.string(forKey: "screen") {
            game.show(self.screen(screen, game))
            return true
        }
        if let then = options.string(forKey: "then") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                guard let level = game.screen as? Level else { return }
                level.filled = 60
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { then == "win" ? level.filled = 100 : level.fall() }
            }
        }
        if options.integer(forKey: "climb") > 0 { game.climb(); return true }
        guard options.integer(forKey: "id") > 0 else { return false }
        game.play(options.integer(forKey: "id"), mode: options.bool(forKey: "hard") ? .practice : .base)
        for _ in 0..<options.integer(forKey: "clues") { askForClue(game) }
        return true
    }

    private static func screen(_ name: String, _ game: Game) -> Screen {
        switch name {
        case "levels": return LevelChoice(game)
        case "settings": return Settings(game)
        case "end": return TheEnd(game)
        case "speedrun": return Speedrun(game)
        case "runend": return Speedrun(game, isOver: true)
        case "hard":
            game.hard.isOn = true
            return Menu(game)
        case "hardend": return HardEnd(game)
        case "practice": return LevelChoice(game, isPractice: true)
        case "workshop": return Workshop(game)
        case "templates": return TemplatesPage(game)
        case "chain": return ChainPage(game, Shelf.Item(Samples.all, isChain: true))
        case "editor", "rules":
            if let path = options.string(forKey: "draft"), let data = FileManager.default.contents(atPath: path), let recipe = try? JSONDecoder().decode(Recipe.self, from: data) {
                let draft = Draft(Shelf.Item([recipe]), on: Shelf(FileManager.default.temporaryDirectory.appendingPathComponent("debug.json")))
                draft.selected = recipe.things.map(\.id).max()
                return name == "editor" ? Editor(game, draft) : RulesPage(game, draft)
            }
            let draft = Draft(Shelf.Item([Samples.all[0]]), on: Shelf(FileManager.default.temporaryDirectory.appendingPathComponent("debug.json")))
            draft.selected = 1
            // Something that goes about, to see it do so
            draft.change { recipe in
                let id = recipe.add(.sign)
                (recipe.things[id - 1].words, recipe.things[id - 1].roam, recipe.things[id - 1].tint) = ("ladybug", .round, .ink)
                recipe.rules.insert(Rule(when: When(kind: .every, amount: 20), then: [Step(kind: .toggle, thing: id)]), at: 0)
                draft.selected = id
            }
            return name == "editor" ? Editor(game, draft) : RulesPage(game, draft)
        default: return Menu(game)
        }
    }

    static func askForClue(_ game: Game) {
        guard let level = game.screen as? Level else { return }
        level.offerHelp()
        level.help()
    }

    private static func shootRecipes(_ game: Game, _ folder: String) {
        struct One: Decodable { let recipe: Recipe? }
        let files = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".json") }.sorted()
        func next(_ index: Int) {
            guard index < files.count else { try? Data().write(to: URL(fileURLWithPath: folder + "/finished")); return }
            let path = folder + "/" + files[index]
            guard let data = FileManager.default.contents(atPath: path), let recipe = (try? JSONDecoder().decode(One.self, from: data))?.recipe else { next(index + 1); return }
            game.show(MadeLevel(game, recipe) { _ in })
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                let view = game.view!, format = UIGraphicsImageRendererFormat()
                format.scale = 0.6
                let picture = UIGraphicsImageRenderer(bounds: view.bounds, format: format).pngData { _ in view.drawHierarchy(in: view.bounds, afterScreenUpdates: false) }
                try? picture.write(to: URL(fileURLWithPath: path + ".png"))
                next(index + 1)
            }
        }
        next(0)
    }

    /// One picture per screen and level, for each look unless one is given.
    private static func shoot(_ game: Game, _ folder: String) {
        let looks = options.string(forKey: "look").flatMap(Look.init).map { [$0] } ?? Look.allCases
        let clues = options.integer(forKey: "clues")
        // -only 37,62 for a few levels and no other screen
        let only = Set((options.string(forKey: "only") ?? "").split(separator: ",").compactMap { Int($0) })
        var scenes: [(String, () -> Void)] = []
        for look in looks {
            for name in ["menu", "levels", "settings", "end", "speedrun", "workshop", "chain", "editor", "rules"] where only.isEmpty {
                scenes.append(("\(look.rawValue)-\(name)", { game.progress.look = look; game.show(screen(name, game)) }))
            }
            for (index, id) in Levels.order.enumerated() where only.isEmpty || only.contains(id) {
                scenes.append((String(format: "%@-%02d-%d", look.rawValue, index + 1, id), {
                    game.progress.look = look
                    game.play(id)
                    for _ in 0..<min(clues, Levels.hints(id)) { askForClue(game) }
                }))
            }
        }
        func next(_ index: Int) {
            guard index < scenes.count else {
                try? Data().write(to: URL(fileURLWithPath: folder + "/finished"))
                return
            }
            scenes[index].1()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                let view = game.view!, format = UIGraphicsImageRendererFormat()
                format.scale = 1.5
                let picture = UIGraphicsImageRenderer(bounds: view.bounds, format: format).pngData { _ in view.drawHierarchy(in: view.bounds, afterScreenUpdates: false) }
                try? picture.write(to: URL(fileURLWithPath: "\(folder)/\(scenes[index].0).png"))
                next(index + 1)
            }
        }
        next(0)
    }
}
#endif
