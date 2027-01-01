import Foundation

/// A level made by a player: what lies on the screen, and what makes it move. Nothing in it is code, so that one
/// received from somebody else can do no more than what is written here. It is saved and shared as JSON: a name
/// written there is for ever, and the Android game reads the same ones.
struct Recipe: Codable, Equatable {
    static let format = 1
    static let mostThings = 40, mostRules = 60, mostSteps = 8

    var format = Recipe.format
    /// Words of `Words`, as every text of a level.
    var clue = ""
    /// The place of the level whose colour it wears.
    var colour = 1
    var things: [Thing] = []
    var rules: [Rule] = []

    /// What a new level starts with: the first one of the game.
    static func first() -> Recipe {
        var recipe = Recipe()
        let bar = recipe.add(.bar), button = recipe.add(.button)
        recipe.rules = [
            Rule(when: When(kind: .press, thing: button), then: [Step(kind: .add, thing: bar, amount: 10)]),
            Rule(when: When(kind: .atLeast, thing: bar, amount: 100), then: [Step(kind: .win)])
        ]
        return recipe
    }

    @discardableResult
    mutating func add(_ kind: Thing.Kind) -> Int {
        let id = (things.map(\.id).max() ?? 0) + 1
        things.append(Thing(id: id, kind: kind))
        return id
    }

    /// A thing taken away takes along the rules that speak of it.
    mutating func remove(_ id: Int) {
        things.removeAll { $0.id == id }
        rules = rules.compactMap { rule in
            guard !rule.when.names(id) else { return nil }
            var rule = rule
            rule.ifs.removeAll { $0.when.names(id) }
            rule.then.removeAll { $0.names(id) }
            return rule.then.isEmpty ? nil : rule
        }
    }

    func thing(_ id: Int?) -> Thing? { things.first { $0.id == id } }

    /// Whether it can be played as it is: one that was received may say anything.
    var isSound: Bool {
        let ids = Set(things.map(\.id))
        func knows(_ id: Int?, _ isNeeded: Bool) -> Bool { id.map(ids.contains) ?? !isNeeded }
        func holds(_ when: When) -> Bool {
            knows(when.thing, when.kind.takesThing) && knows(when.other, when.kind.takesOther) && (0...1000).contains(when.amount)
        }
        return format == Recipe.format && ids.count == things.count && things.count <= Recipe.mostThings && rules.count <= Recipe.mostRules
            && Words.areKnown(clue) && (0...1000).contains(colour)
            && things.allSatisfy { thing in
                (0...1000).contains(thing.x) && (0...1000).contains(thing.y) && (8...1000).contains(thing.w) && (8...1000).contains(thing.h)
                    && (thing.kind == .sign ? Thing.signs.contains(thing.words) : Words.areKnown(thing.words)) && (-9999...9999).contains(thing.value) && (0..<360).contains(thing.turn)
            }
            && rules.allSatisfy { rule in
                holds(rule.when) && rule.ifs.count <= Recipe.mostSteps && rule.ifs.allSatisfy { $0.when.kind.isState && holds($0.when) }
                    && (1...Recipe.mostSteps).contains(rule.then.count) && (0...60).contains(rule.wait)
                    && rule.then.allSatisfy {
                        knows($0.thing, $0.kind.takesThing) && knows($0.other, $0.kind.takesOther)
                            && (-9999...9999).contains($0.amount) && Words.areKnown($0.words)
                    }
            }
    }

    /// Whether anything in it asks for one of these.
    func uses(_ kinds: Set<When.Kind>) -> Bool {
        rules.contains { kinds.contains($0.when.kind) || $0.ifs.contains { kinds.contains($0.when.kind) } }
    }
}

/// Something on the screen. Its centre is in thousandths of the screen, its size in points of the canvas.
struct Thing: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable { case bar, number, words, button, box, disc, sign }
    enum Tint: String, Codable, CaseIterable { case fill, ink, mid, line }

    /// Drawn on both games: a sign that one lacks cannot be offered by the other.
    static let signs = ["star", "heart", "bolt", "flame", "drop", "moon", "sun.max", "bell", "lock", "key", "eye", "leaf"]

    let id: Int
    let kind: Kind
    var x = 500, y = 430, w = 560, h = 16
    /// In degrees.
    var turn = 0
    /// How full a bar is, or what a number says.
    var value = 0
    var words = ""
    var tint = Tint.fill
    var isHidden = false
    /// Whether the finger can take it along.
    var isLoose = false

    init(id: Int, kind: Kind) {
        self.id = id
        self.kind = kind
        switch kind {
        case .bar: break
        case .number: (w, h, y, value, tint) = (160, 100, 220, 1, .ink)
        case .words: (w, h, y, words, tint) = (240, 32, 220, "hello", .ink)
        case .button: (w, h, y, words) = (150, 64, 720, "ok")
        case .box: (w, h, y) = (80, 80, 700)
        case .disc: (w, h, y) = (64, 64, 700)
        case .sign: (w, h, y, words) = (64, 64, 700, Thing.signs[0])
        }
    }

    /// Whether it counts something.
    var counts: Bool { kind == .bar || kind == .number }
    /// Whether its height follows its width.
    var isSquare: Bool { kind == .disc || kind == .sign }
}

/// What the game notices: something that happens, or something that is so for a while.
struct When: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        // The finger
        case press, release, tap, swipeLeft, swipeRight, held
        // The phone in the hand
        case shake, knock, drop, turnLeft, turnRight, tiltLeft, tiltRight, flat, faceDown, upright, onEnd, upsideDown, north
        // Its sides and its settings
        case volumeUp, volumeDown, comeBack, plugged, near, bright, dim, dark
        // Only an Android game can tell
        case airplane, lamp, night
        // Time
        case start, every, after, still
        // The screen
        case atLeast, atMost, touching, visible

        /// Whether it lasts: only then can it be a condition, or go on and on.
        var isState: Bool {
            switch self {
            case .press, .release, .tap, .swipeLeft, .swipeRight, .shake, .knock, .drop, .turnLeft, .turnRight, .volumeUp, .volumeDown, .comeBack, .start, .every: return false
            default: return true
            }
        }
        var takesThing: Bool { [.press, .release, .held, .atLeast, .atMost, .touching, .visible].contains(self) }
        var takesOther: Bool { self == .touching }
        /// Whether what it speaks of has to count something.
        var needsCount: Bool { self == .atLeast || self == .atMost }
        var takesAmount: Bool { needsCount || isInSeconds }
        var isInSeconds: Bool { [.every, .after, .still].contains(self) }
    }

    static let groups: [(name: String, kinds: [Kind])] = [
        ("finger", [.press, .release, .held, .tap, .swipeLeft, .swipeRight]),
        ("hand", [.shake, .knock, .drop, .turnLeft, .turnRight, .tiltLeft, .tiltRight, .flat, .faceDown, .upright, .onEnd, .upsideDown, .north]),
        ("phone", [.volumeUp, .volumeDown, .plugged, .near, .bright, .dim, .dark, .comeBack]),
        ("time", [.start, .every, .after, .still]),
        ("screen", [.atLeast, .atMost, .touching, .visible])
    ]
    /// What only one of the two games can feel: a level that needs it cannot be won on the other.
    static let onlyAndroid: Set<Kind> = [.airplane, .lamp, .night]
    /// What some phones and most tablets lack.
    static let rare: Set<Kind> = [.near, .north]
    static let ofMotion: Set<Kind> = [.shake, .knock, .drop, .turnLeft, .turnRight, .tiltLeft, .tiltRight, .flat, .faceDown, .upright, .onEnd, .upsideDown, .north, .still]

    var kind: Kind
    var thing: Int?
    var other: Int?
    /// A count, or tenths of a second.
    var amount = 0

    func names(_ id: Int) -> Bool { thing == id || other == id }
}

struct Condition: Codable, Equatable {
    var when: When
    var isNot = false
}

/// What a rule does. While it goes on and on, its amount is for one second.
struct Step: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        case add, take, set, left, right, up, down, goTo, jump, show, hide, write, paint, fail, sound, buzz, reset, win

        var takesThing: Bool { ![.fail, .sound, .buzz, .reset, .win].contains(self) }
        var takesOther: Bool { self == .goTo }
        var needsCount: Bool { [.add, .take, .set].contains(self) }
        var takesAmount: Bool { needsCount || [.left, .right, .up, .down].contains(self) }
    }

    var kind: Kind
    var thing: Int?
    var other: Int?
    var amount = 0
    var words = ""
    var tint = Thing.Tint.fill

    func names(_ id: Int) -> Bool { thing == id || other == id }
}

struct Rule: Codable, Equatable {
    var when: When
    /// For what lasts: done as long as it does, rather than once when it begins.
    var goesOn = false
    var ifs: [Condition] = []
    /// In seconds.
    var wait = 0.0
    var then: [Step]
}
