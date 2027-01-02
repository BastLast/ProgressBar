import Foundation

/// The levels and the chains made on this phone and those received, in one file.
final class Shelf {
    /// A code given to a level, and what proves that it is ours.
    struct Share: Codable, Equatable { var code: String, key: String? }

    /// A level, or several to be played in a row.
    struct Item: Codable, Equatable, Identifiable {
        static let longest = 20

        var id = UUID()
        var recipes: [Recipe]
        var isChain = false
        /// Received from somebody else, and so not to be changed.
        var isReceived = false
        /// Won as it is now: only then can one's own be shared.
        var isWon = false
        /// How many of its levels are behind.
        var reached = 0
        /// The code it was received by.
        var code: String?
        /// Every code it was ever shared by, the last one being that of how it is now unless `isChanged`.
        var shares: [Share] = []
        var isChanged = false

        /// Came with the game: it can be opened to see how it is made, which that of a friend cannot.
        var isExample: Bool { isReceived && code == nil && !isChain }

        /// What it can be asked for by, as it is now.
        var share: Share? { isChanged ? nil : shares.last }

        mutating func shared(_ code: String, _ key: String?) {
            shares = shares.filter { $0.code != code } + [Share(code: code, key: key ?? shares.first { $0.code == code }?.key)]
            isChanged = false
        }

        init(_ recipes: [Recipe], isChain: Bool = false, isReceived: Bool = false) {
            (self.recipes, self.isChain, self.isReceived) = (recipes, isChain, isReceived)
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(UUID.self, forKey: .id)
            recipes = try c.decode([Recipe].self, forKey: .recipes)
            isChain = try c.decodeIfPresent(Bool.self, forKey: .isChain) ?? false
            isReceived = try c.decodeIfPresent(Bool.self, forKey: .isReceived) ?? false
            isWon = try c.decodeIfPresent(Bool.self, forKey: .isWon) ?? false
            reached = try c.decodeIfPresent(Int.self, forKey: .reached) ?? 0
            code = try c.decodeIfPresent(String.self, forKey: .code)
            shares = try c.decodeIfPresent([Share].self, forKey: .shares) ?? []
            isChanged = try c.decodeIfPresent(Bool.self, forKey: .isChanged) ?? false
        }

        var isSound: Bool { recipes.count <= Item.longest && (isChain || recipes.count == 1) && reached >= 0 && recipes.allSatisfy(\.isSound) }
        /// The one to play now.
        var next: Recipe? { recipes.isEmpty ? nil : recipes[reached < recipes.count ? reached : 0] }

        /// One more of its levels is won; whether it was the last one.
        mutating func win() -> Bool {
            reached += 1
            guard reached >= recipes.count else { return false }
            reached = 0
            isWon = true
            return true
        }
    }

    static let shared = Shelf(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("levels.json"))

    private let file: URL
    private(set) var items: [Item] = []
    /// What this version cannot read, kept as it is for the one that can.
    private var unread: [Any] = []

    init(_ file: URL) {
        self.file = file
        guard FileManager.default.fileExists(atPath: file.path) else {
            // Opened again and again, they also show how it is done
            items = Samples.all.map { Item([$0], isReceived: true) }
            return
        }
        guard let data = try? Data(contentsOf: file), let all = try? JSONSerialization.jsonObject(with: data) as? [Any] else {
            // Put aside rather than written over
            try? FileManager.default.moveItem(at: file, to: file.appendingPathExtension("\(Int(Date().timeIntervalSince1970))"))
            return
        }
        for one in all {
            let item = (one as? [String: Any]).flatMap { try? JSONSerialization.data(withJSONObject: $0) }.flatMap { try? JSONDecoder().decode(Item.self, from: $0) }
            if var item, item.isSound, !items.contains(where: { $0.id == item.id }) {
                // An example is that of this version, wherever it was written down
                if item.isExample, let now = Samples.all.first(where: { $0.colour == item.recipes[0].colour }), now != item.recipes[0] { item.recipes = [now]; item.isWon = false }
                items.append(item)
            } else {
                unread.append(one)
            }
        }
    }

    var mine: [Item] { items.filter { !$0.isReceived && !$0.isChain } }
    var chains: [Item] { items.filter { !$0.isReceived && $0.isChain } }
    var received: [Item] { items.filter(\.isReceived) }

    func save(_ item: Item) {
        guard item.isSound else { return }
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
        guard let data = try? JSONEncoder().encode(items), let known = try? JSONSerialization.jsonObject(with: data) as? [Any] else { return }
        try? JSONSerialization.data(withJSONObject: known + unread).write(to: file, options: .atomic)
    }
}

/// A few levels to begin with, as if received: they show what can be made.
enum Samples {
    static var all: [Recipe] { [shaken, runaway, cheese] }

    /// Shake to play with the cat, whose bar leaks; then let it sleep, as level 51 taught: with the screen off.
    private static var shaken: Recipe {
        Templates.make(2, "bedroom", [.bar, .actor, .sign], clue: "shake then sleep") {
            $0.things[1].be("cat", 500, 745, 170)
            $0.things[2].be("moon", 500, 210, 80)
            $0.things[2].isHidden = true
            $0.rules = [
                Rule(when: When(kind: .shake), then: [Step(kind: .add, thing: 1, amount: 8)]),
                Rule(when: When(kind: .atMost, thing: 1, amount: 89), goesOn: true, then: [Step(kind: .take, thing: 1, amount: 5)]),
                Rule(when: When(kind: .atLeast, thing: 1, amount: 90), then: [Step(kind: .mood, thing: 2, mood: .happy), Step(kind: .show, thing: 3), Step(kind: .buzz)]),
                Rule(when: When(kind: .comeBack), ifs: [Condition(when: When(kind: .visible, thing: 3))], then: [Step(kind: .mood, thing: 2, mood: .asleep), Step(kind: .win, after: 8)])
            ]
        }
    }

    /// A crab that runs away each time it is pressed.
    private static var runaway: Recipe {
        Templates.make(4, "sea", [.bar, .actor], clue: "fast !") {
            $0.things[1].be("crab", 500, 720, 130)
            $0.rules = [
                Rule(when: When(kind: .press, thing: 2), then: [Step(kind: .add, thing: 1, amount: 20), Step(kind: .jump, thing: 2)]),
                Rule(when: When(kind: .always), goesOn: true, then: [Step(kind: .take, thing: 1, amount: 12)]),
                Rule(when: When(kind: .atLeast, thing: 1, amount: 100), then: [Step(kind: .win)])
            ]
        }
    }

    /// The mouse to bring to its cheese, past a cat that walks up and down.
    private static var cheese: Recipe {
        Templates.make(5, "bedroom", [.actor, .disc, .actor, .disc, .disc], clue: "patience") {
            $0.things[0].be("mouse", 150, 500, 90)
            $0.things[0].loose = .free
            $0.things[1].be("", 850, 500, 100)
            $0.things[2].be("cat", 500, 500, 110)
            ($0.things[2].roam, $0.things[2].pace) = (.upAndDown, 500)
            Templates.pierce(&$0, [3, 4])
            $0.rules = [
                Rule(when: When(kind: .touching, thing: 1, other: 2), then: [Step(kind: .mood, thing: 1, mood: .happy), Step(kind: .win, after: 8)]),
                Rule(when: When(kind: .touching, thing: 3, other: 1), then: [Step(kind: .home, thing: 1), Step(kind: .fail)])
            ]
        }
    }
}
