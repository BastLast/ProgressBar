import Foundation

/// The levels made on this phone and those received, in one file.
final class Shelf {
    struct Item: Codable, Equatable, Identifiable {
        var id = UUID()
        var recipe: Recipe
        /// Received from somebody else, and so not to be changed.
        var isReceived = false
        /// Won as it is now: only then can one's own be shared.
        var isWon = false
    }

    static let shared = Shelf(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("levels.json"))

    private let file: URL
    private(set) var items: [Item]

    init(_ file: URL) {
        self.file = file
        if let data = try? Data(contentsOf: file) {
            // One that cannot be read, from a later version, does not take the others with it
            items = (try? JSONDecoder().decode([Maybe].self, from: data))?.compactMap(\.item).filter(\.recipe.isSound) ?? []
        } else {
            items = Samples.all.map { Item(recipe: $0, isReceived: true) }
        }
    }

    private struct Maybe: Decodable {
        let item: Item?
        init(from decoder: Decoder) { item = try? Item(from: decoder) }
    }

    var mine: [Item] { items.filter { !$0.isReceived } }
    var received: [Item] { items.filter(\.isReceived) }

    func save(_ item: Item) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            guard items[index] != item else { return }
            items[index] = item
        } else {
            items.append(item)
        }
        write()
    }

    func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        write()
    }

    private func write() {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(items).write(to: file, options: .atomic)
    }
}

/// A few levels to begin with, as if received: they show what can be made.
enum Samples {
    static var all: [Recipe] { [shaken, runaway, pair] }

    /// Shake to fill the bar, which leaks; then lay the phone on its face.
    private static var shaken: Recipe {
        var recipe = Recipe()
        recipe.colour = 2
        recipe.clue = "shake then sleep"
        let bar = recipe.add(.bar), bolt = recipe.add(.sign)
        recipe.things[1].words = "bolt"
        recipe.rules = [
            Rule(when: When(kind: .shake), then: [Step(kind: .add, thing: bar, amount: 8)]),
            Rule(when: When(kind: .atMost, thing: bar, amount: 89), goesOn: true, then: [Step(kind: .take, thing: bar, amount: 5)]),
            Rule(when: When(kind: .atLeast, thing: bar, amount: 90), then: [Step(kind: .hide, thing: bolt), Step(kind: .buzz)]),
            Rule(when: When(kind: .faceDown), ifs: [Condition(when: When(kind: .atLeast, thing: bar, amount: 90))], then: [Step(kind: .win)])
        ]
        return recipe
    }

    /// A button that runs away each time it is pressed.
    private static var runaway: Recipe {
        var recipe = Recipe()
        recipe.colour = 4
        recipe.clue = "fast !"
        let bar = recipe.add(.bar), button = recipe.add(.button)
        recipe.rules = [
            Rule(when: When(kind: .press, thing: button), then: [Step(kind: .add, thing: bar, amount: 20), Step(kind: .jump, thing: button)]),
            Rule(when: When(kind: .after, amount: 0), goesOn: true, then: [Step(kind: .take, thing: bar, amount: 12)]),
            Rule(when: When(kind: .atLeast, thing: bar, amount: 100), then: [Step(kind: .win)])
        ]
        return recipe
    }

    /// Two discs to bring together, without a bar.
    private static var pair: Recipe {
        var recipe = Recipe()
        recipe.colour = 5
        recipe.clue = "together"
        let sun = recipe.add(.sign), moon = recipe.add(.sign)
        recipe.things[0].words = "sun.max"
        (recipe.things[0].x, recipe.things[0].y, recipe.things[0].isLoose) = (200, 500, true)
        recipe.things[1].words = "moon"
        (recipe.things[1].x, recipe.things[1].y, recipe.things[1].tint) = (800, 500, .ink)
        recipe.rules = [Rule(when: When(kind: .touching, thing: sun, other: moon), then: [Step(kind: .win)])]
        return recipe
    }
}
