import Foundation

/// Small levels to start from: each shows one idea, whole and short enough to be read.
enum Templates {
    static let all: [(name: String, recipe: Recipe)] = [
        ("button", button), ("cat", cat), ("crab", crab), ("mouse", mouse), ("heart", heart), ("mule", mule),
        ("snail", snail), ("bear", bear), ("penguins", penguins), ("fox", fox), ("mole", mole), ("empty", Recipe())
    ]

    static func make(_ colour: Int, _ decor: String, _ kinds: [Thing.Kind], clue: String = "", _ how: (inout Recipe) -> Void) -> Recipe {
        var recipe = Recipe()
        (recipe.colour, recipe.decor, recipe.clue) = (colour, decor, clue)
        kinds.forEach { recipe.add($0) }
        how(&recipe)
        return recipe
    }

    /// Two holes in the disc that is the second thing, which make a cheese of it.
    static func pierce(_ recipe: inout Recipe, _ holes: [Int]) {
        let cheese = recipe.things[1]
        for (index, hole) in holes.enumerated() {
            recipe.things[hole].be("", cheese.x + (index == 0 ? -18 : 16), cheese.y + (index == 0 ? -30 : 42), index == 0 ? 20 : 14)
            recipe.things[hole].tint = .ground
        }
    }

    /// The bar is the first thing: full, it wins.
    private static let full = Rule(when: When(kind: .atLeast, thing: 1, amount: 100), then: [Step(kind: .win)])
    private static let add = { (amount: Int) in Step(kind: .add, thing: 1, amount: amount) }
    /// Who won is seen to be glad of it.
    private static let win = Step(kind: .win, after: 8)
    private static func mood(_ thing: Int, _ mood: Thing.Mood, after: Int = 0) -> Step { Step(kind: .mood, thing: thing, mood: mood, after: after) }

    private static let button = make(1, "circus", []) { recipe in
        let first = Recipe.first()
        (recipe.things, recipe.rules) = (first.things, first.rules)
    }

    /// Shaken, until it wakes up.
    private static let cat = make(2, "bedroom", [.bar, .actor]) {
        $0.things[1].be("cat", 500, 745, 170)
        $0.things[1].mood = .asleep
        $0.rules = [
            Rule(when: When(kind: .shake), then: [add(8)]),
            Rule(when: When(kind: .atLeast, thing: 1, amount: 100), then: [mood(2, .surprised), win])
        ]
    }

    /// To be caught five times.
    private static let crab = make(1, "sea", [.number, .actor]) {
        $0.things[1].be("crab", 500, 720, 130)
        $0.rules = [
            Rule(when: When(kind: .press, thing: 2), then: [add(1), Step(kind: .jump, thing: 2)]),
            Rule(when: When(kind: .atLeast, thing: 1, amount: 5), then: [Step(kind: .win)])
        ]
    }

    /// The finger frightens it, all the way to its cheese.
    private static let mouse = make(7, "bedroom", [.actor, .disc, .disc, .disc]) {
        $0.things[0].be("mouse", 150, 790, 120)
        $0.things[1].be("", 850, 800, 100)
        pierce(&$0, [2, 3])
        $0.rules = [
            Rule(when: When(kind: .over, thing: 1), goesOn: true, then: [mood(1, .surprised), Step(kind: .toward, thing: 1, other: 2, amount: 200)]),
            Rule(when: When(kind: .touching, thing: 1, other: 2), then: [mood(1, .happy), win])
        ]
    }

    private static let heart = make(6, "circus", [.sign, .actor]) {
        $0.things[0].be("heart", 200, 600, 90)
        $0.things[0].loose = .free
        $0.things[1].be("puppet", 790, 660, 220)
        $0.things[1].isMirrored = true
        $0.rules = [Rule(when: When(kind: .touching, thing: 1, other: 2), then: [Step(kind: .hide, thing: 1), mood(2, .happy), win])]
    }

    /// A stubborn one: it wants a hand on it, all along.
    private static let mule = make(4, "street", [.bar, .actor]) {
        $0.things[1].be("mule", 500, 735, 180)
        $0.rules = [
            Rule(when: When(kind: .press, thing: 2), then: [mood(2, .happy)]),
            Rule(when: When(kind: .held, thing: 2), goesOn: true, then: [add(30)]),
            Rule(when: When(kind: .release, thing: 2), then: [Step(kind: .set, thing: 1), mood(2, .calm), Step(kind: .fail)]), full
        ]
    }

    /// It only goes on when it is left alone.
    private static let snail = make(3, "meadow", [.actor, .sign]) {
        $0.things[0].be("snail", 150, 790, 120)
        $0.things[1].be("leaf", 850, 800, 80)
        $0.rules = [
            Rule(when: When(kind: .still, amount: 10), goesOn: true, then: [Step(kind: .toward, thing: 1, other: 2, amount: 90)]),
            Rule(when: When(kind: .tap), then: [Step(kind: .home, thing: 1), Step(kind: .fail)]),
            Rule(when: When(kind: .touching, thing: 1, other: 2), then: [mood(1, .happy), win])
        ]
    }

    /// It walks in its sleep, in front of the button: the one to press, and not the other.
    private static let bear = make(6, "meadow", [.bar, .button, .actor]) {
        $0.things[2].be("bear", 500, 740, 150)
        ($0.things[2].mood, $0.things[2].roam, $0.things[2].pace) = (.asleep, .across, 400)
        $0.rules = [
            Rule(when: When(kind: .press, thing: 2), then: [add(25)]),
            Rule(when: When(kind: .press, thing: 3), then: [Step(kind: .set, thing: 1), mood(3, .surprised), Step(kind: .fail), mood(3, .asleep, after: 10)]), full
        ]
    }

    private static let penguins = make(2, "ice", [.actor, .actor]) {
        $0.things[0].be("penguin", 800, 560, 120)
        $0.things[0].isMirrored = true
        $0.things[1].be("penguin", 200, 780, 120)
        $0.rules = [
            Rule(when: When(kind: .always), goesOn: true, then: [Step(kind: .slide, thing: 2, amount: 300)]),
            Rule(when: When(kind: .touching, thing: 2, other: 1), then: [mood(1, .happy), mood(2, .happy), win])
        ]
    }

    /// It shows nobody how it plays.
    private static let fox = make(5, "street", [.bar, .actor]) {
        $0.things[1].be("fox", 500, 735, 180)
        $0.rules = [
            Rule(when: When(kind: .faceDown), then: [mood(2, .happy), Step(kind: .sound, tune: .hint)]),
            Rule(when: When(kind: .faceDown), goesOn: true, then: [add(40)]), full
        ]
    }

    /// It runs away from who comes with too much light.
    private static let mole = make(7, "meadow", [.actor, .sign]) {
        $0.things[0].be("mole", 500, 760, 150)
        $0.things[1].be("sun.max", 500, 230, 90)
        $0.rules = [
            Rule(when: When(kind: .press, thing: 1), ifs: [Condition(when: When(kind: .dim))], then: [mood(1, .happy), win], orElse: [Step(kind: .jump, thing: 1)])
        ]
    }
}

extension Thing {
    /// What it shows, where, and how large: for what is as wide as it is high.
    mutating func be(_ words: String, _ x: Int, _ y: Int, _ size: Int) { (self.words, self.x, self.y, w, h) = (words, x, y, size, size) }
}
