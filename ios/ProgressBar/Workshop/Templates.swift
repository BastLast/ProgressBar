import Foundation

/// Small levels to start from: each shows one idea, whole and short enough to be read.
enum Templates {
    static let all: [(name: String, recipe: Recipe)] = [
        ("button", .first()), ("shake", shake), ("hold", hold), ("runaway", runaway), ("still", still), ("marble", marble),
        ("drag", drag), ("flip", flip), ("count", count), ("trap", trap), ("charger", charger), ("empty", Recipe())
    ]

    private static func make(_ colour: Int, _ clue: String, _ kinds: [Thing.Kind], _ how: (inout Recipe) -> Void) -> Recipe {
        var recipe = Recipe()
        recipe.colour = colour
        recipe.clue = clue
        kinds.forEach { recipe.add($0) }
        how(&recipe)
        return recipe
    }

    /// The bar is always the first thing: full, it wins.
    private static let full = Rule(when: When(kind: .atLeast, thing: 1, amount: 100), then: [Step(kind: .win)])

    private static let shake = make(2, "shake", [.bar, .sign]) {
        $0.things[1].words = "bolt"
        $0.rules = [Rule(when: When(kind: .shake), then: [Step(kind: .add, thing: 1, amount: 8)]), full]
    }

    private static let hold = make(3, "hold", [.bar, .button]) {
        $0.rules = [
            Rule(when: When(kind: .held, thing: 2), goesOn: true, then: [Step(kind: .add, thing: 1, amount: 30)]),
            Rule(when: When(kind: .release, thing: 2), then: [Step(kind: .set, thing: 1), Step(kind: .fail)]), full
        ]
    }

    private static let runaway = make(4, "fast !", [.bar, .button]) {
        $0.rules = [Rule(when: When(kind: .press, thing: 2), then: [Step(kind: .add, thing: 1, amount: 20), Step(kind: .jump, thing: 2)]), full]
    }

    private static let still = make(5, "wait", [.bar, .button]) {
        $0.rules = [
            Rule(when: When(kind: .still, amount: 10), goesOn: true, then: [Step(kind: .add, thing: 1, amount: 15)]),
            Rule(when: When(kind: .tap), then: [Step(kind: .set, thing: 1), Step(kind: .fail)]), full
        ]
    }

    private static let marble = make(6, "tilt", [.disc, .disc]) {
        ($0.things[0].x, $0.things[0].y, $0.things[0].w, $0.things[0].h, $0.things[0].tint) = (800, 480, 76, 76, .line)
        ($0.things[1].x, $0.things[1].y, $0.things[1].w, $0.things[1].h) = (200, 700, 44, 44)
        $0.rules = [
            Rule(when: When(kind: .after), goesOn: true, then: [Step(kind: .slide, thing: 2, amount: 300)]),
            Rule(when: When(kind: .touching, thing: 2, other: 1), then: [Step(kind: .win)])
        ]
    }

    private static let drag = make(7, "together", [.sign, .sign]) {
        ($0.things[0].words, $0.things[0].x, $0.things[0].y, $0.things[0].loose) = ("key", 200, 600, .free)
        ($0.things[1].words, $0.things[1].x, $0.things[1].y, $0.things[1].tint) = ("lock", 800, 400, .ink)
        $0.rules = [Rule(when: When(kind: .touching, thing: 1, other: 2), then: [Step(kind: .win)])]
    }

    private static let flip = make(1, "sleep", [.bar, .sign]) {
        $0.things[1].words = "moon"
        $0.rules = [Rule(when: When(kind: .faceDown), goesOn: true, then: [Step(kind: .add, thing: 1, amount: 40)]), full]
    }

    /// Nothing has to be counted by hand: a rule can wait for its fifth time.
    private static let count = make(2, "5", [.words, .button]) {
        $0.things[0].words = "count …"
        $0.rules = [Rule(when: When(kind: .press, thing: 2), nth: 5, then: [Step(kind: .win)])]
    }

    /// The right one among two.
    private static let trap = make(3, "trap", [.bar, .button, .button]) {
        ($0.things[1].x, $0.things[1].y, $0.things[1].words) = (350, 720, "yes")
        ($0.things[2].x, $0.things[2].y, $0.things[2].words) = (650, 720, "no")
        $0.rules = [
            Rule(when: When(kind: .press, thing: 3), then: [Step(kind: .add, thing: 1, amount: 25)]),
            Rule(when: When(kind: .press, thing: 2), then: [Step(kind: .set, thing: 1), Step(kind: .fail)]), full
        ]
    }

    private static let charger = make(1, "plug", [.bar, .sign]) {
        $0.things[1].words = "bolt"
        $0.rules = [Rule(when: When(kind: .plugged), goesOn: true, then: [Step(kind: .add, thing: 1, amount: 50)]), full]
    }
}
