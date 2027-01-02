import Foundation

/// A level made by a player: what lies on the screen, and what makes it move. Nothing in it is code, so that one
/// received from somebody else can do no more than what is written here. It is saved and shared as JSON: a name
/// written there is for ever, and the Android game reads the same ones.
///
/// What a later version adds within the same format is a new name, which this one does not know, or a new field. That
/// field has to be false, 0 or empty where it says nothing: a level without anything new can then be read by all, and
/// one that this version would spoil is refused, as coming from a newer one.
struct Recipe: Codable, Equatable {
    static let format = 1
    static let mostThings = 40, mostRules = 60, mostSteps = 8, mostRoom = 1_500_000

    var format = Recipe.format
    /// Words of `Words`, as every text of a level.
    var clue = ""
    /// The place of the level whose colour it wears.
    var colour = 1
    /// What is behind everything, one of `decors`; empty for none.
    var decor = ""
    var things: [Thing] = []
    var rules: [Rule] = []

    static let decors = ["meadow", "sea", "street", "circus", "ice", "bedroom"]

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
        var new = Thing(id: id, kind: kind)
        // Beside those already there, not over them, as far as there is room
        func meets(_ x: Int, _ y: Int) -> Bool {
            things.contains { abs($0.x - x) * 760 < ($0.w + new.w + 16) * 500 && abs($0.y - y) * 400 < ($0.h + new.h + 16) * 500 }
        }
        if meets(new.x, new.y), let free = [new.y, 720, 250, 560, 880].lazy.flatMap({ y in [500, 300, 700, 150, 850].map { (x: $0, y: y) } }).first(where: { !meets($0.x, $0.y) }) {
            (new.x, new.y) = free
        }
        things.append(new)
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
            rule.orElse.removeAll { $0.names(id) }
            return rule.then.isEmpty ? nil : rule
        }
    }

    func thing(_ id: Int?) -> Thing? { things.first { $0.id == id } }

    /// Whether it can be played as it is: one that was received may say anything.
    var isSound: Bool {
        let ids = Set(things.map(\.id))
        func knows(_ id: Int?, _ isNeeded: Bool) -> Bool { id.map(ids.contains) ?? !isNeeded }
        func holds(_ when: When) -> Bool {
            knows(when.thing, when.kind.takesThing) && knows(when.other, when.kind.takesOther) && (when.mood != nil || !when.kind.takesMood) && (when.kind.isInSeconds ? 0...1000 : -9999...9999).contains(when.amount)
        }
        return format == Recipe.format && ids.count == things.count && things.count <= Recipe.mostThings && rules.count <= Recipe.mostRules
            && Words.areKnown(clue) && (0...1000).contains(colour) && (decor.isEmpty || Recipe.decors.contains(decor))
            && ids.allSatisfy((1...9999).contains)
            // Text as large as the screen, forty times over, would take all the memory
            && things.reduce(0) { $0 + $1.w.clamped(0, 1000) * $1.h.clamped(0, 1000) } <= Recipe.mostRoom
            && things.allSatisfy { thing in
                (0...1000).contains(thing.x) && (0...1000).contains(thing.y) && (8...1000).contains(thing.w) && (8...1000).contains(thing.h)
                    && thing.hasKnownWords && (thing.kind == .bar ? 0...100 : -9999...9999).contains(thing.value) && (0..<360).contains(thing.turn) && (0...2000).contains(thing.pace)
            }
            && rules.allSatisfy { rule in
                holds(rule.when) && rule.ifs.count <= Recipe.mostSteps && rule.ifs.allSatisfy { $0.when.kind.isState && holds($0.when) }
                    && (1...Recipe.mostSteps).contains(rule.then.count) && rule.orElse.count <= Recipe.mostSteps
                    && (0...60).contains(rule.wait) && (1...100).contains(rule.nth)
                    && rule.steps.allSatisfy {
                        knows($0.thing, $0.kind.takesThing) && knows($0.other, $0.kind.takesOther) && ($0.mood != nil || !$0.kind.takesMood)
                            && (-9999...9999).contains($0.amount) && Words.areKnown($0.words) && (0...600).contains($0.after)
                    }
            }
    }

    /// Whether something follows the way the phone is held.
    var rolls: Bool { rules.contains { $0.steps.contains { Step.ofMotion.contains($0.kind) } } }
    func does(_ kinds: Set<Step.Kind>) -> Bool { rules.contains { $0.steps.contains { kinds.contains($0.kind) } } }

    /// What it feels the phone with, by sort.
    var sensors: Set<String> {
        let sorts: [(String, Set<When.Kind>, Set<Step.Kind>)] = [
            ("motion", When.ofMotion.subtracting([.still, .north]), Step.ofMotion.subtracting([.readNorth])), ("compass", [.north], [.readNorth]),
            ("volume", [.volumeUp, .volumeDown, .loudest], []), ("charger", [.plugged], []), ("proximity", [.near], []),
            ("brightness", [.bright, .dim], [.readLight]), ("dark", [.dark], []), ("android", When.onlyAndroid.subtracting([.near]), [])
        ]
        return Set(sorts.filter { uses($0.1) || does($0.2) }.map(\.0))
    }

    /// Whether anything in it asks for one of these.
    func uses(_ kinds: Set<When.Kind>) -> Bool {
        rules.contains { kinds.contains($0.when.kind) || $0.ifs.contains { kinds.contains($0.when.kind) } }
    }
}

/// Something on the screen. Its centre is in thousandths of the screen, its size in points of the canvas.
struct Thing: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable { case bar, number, words, button, box, disc, sign, actor }
    /// How it goes about by itself.
    enum Roam: String, Codable, CaseIterable { case no, across, upAndDown, round }
    enum Loose: String, Codable, CaseIterable { case no, free, across, upAndDown }
    enum Tint: String, Codable, CaseIterable { case fill, ink, mid, line, ground }
    /// How a character feels.
    enum Mood: String, Codable, CaseIterable { case calm, happy, surprised, asleep }

    /// Drawn on both games: a sign that one lacks cannot be offered by the other.
    static let signs = ["star", "heart", "bolt", "flame", "drop", "moon", "sun.max", "bell", "lock", "key", "eye", "leaf", "arrowshape.right", "music.note", "iphone", "plus", "pawprint", "camera",
                        "ladybug", "hare", "tortoise", "ant", "face.smiling", "crown"]
    /// The characters, drawn on both games too (ActorDrawing).
    static let actors = ["cat", "mouse", "snail", "penguin", "crab", "mole", "fox", "mule", "bear", "puppet"]

    let id: Int
    let kind: Kind
    var x = 500, y = 430, w = 560, h = 16
    /// In degrees.
    var turn = 0
    /// How full a bar is, or what a number says.
    var value = 0
    /// What is written on it; which one it is, for a sign or a character.
    var words = ""
    var tint = Tint.fill
    /// How a character feels at first.
    var mood = Mood.calm
    var isHidden = false
    /// Whether the finger can take it along, and which way.
    var loose = Loose.no
    var roam = Roam.no
    /// How fast it does, at most, in points per second; it goes as much further.
    var pace = 250
    /// Drawn back to front.
    var isMirrored = false

    init(id: Int, kind: Kind) {
        self.id = id
        self.kind = kind
        switch kind {
        case .bar: break
        case .number: (w, h, y, tint) = (160, 100, 220, .ink)
        case .words: (w, h, y, words, tint) = (240, 32, 220, "hello", .ink)
        case .button: (w, h, y, words) = (150, 64, 720, "ok")
        case .box: (w, h, y) = (80, 80, 700)
        case .disc: (w, h, y) = (64, 64, 700)
        case .sign: (w, h, y, words) = (64, 64, 700, Thing.signs[0])
        case .actor: (w, h, y, words) = (90, 90, 680, Thing.actors[0])
        }
    }

    /// How far it goes from its place by itself, in points of the canvas: as asked, or as far as the screen lets it.
    func reach(on canvas: (w: Double, h: Double)) -> Double {
        let asked = Double(pace) * 2 / .pi * (roam == .round ? 0.5 : 1)
        let side = min(Double(x), 1000 - Double(x)) / 1000 * canvas.w - Double(w) / 2, height = min(Double(y), 1000 - Double(y)) / 1000 * canvas.h - Double(h) / 2
        let room = roam == .across ? side : roam == .upAndDown ? height : min(side, height)
        return min(asked, max(15, room))
    }

    /// Whether it counts something.
    var counts: Bool { kind == .bar || kind == .number }
    /// Whether its height follows its width.
    var isSquare: Bool { kind == .disc || kind == .sign || kind == .actor }
    /// Whether it says nothing but what a level may say.
    var hasKnownWords: Bool { kind == .sign ? Thing.signs.contains(words) : kind == .actor ? Thing.actors.contains(words) : Words.areKnown(words) }
}

/// What the game notices: something that happens, or something that is so for a while.
struct When: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        // The finger
        case press, release, elsewhere, tap, swipeLeft, swipeRight, swipeUp, swipeDown, doubleTap, pinchIn, pinchOut, held, over, finger
        // The phone in the hand
        case shake, knock, drop, turnLeft, turnRight, tiltLeft, tiltRight, flat, faceDown, upright, onEnd, upsideDown, north
        // Its sides and its settings
        case volumeUp, volumeDown, loudest, comeBack, plugged, near, bright, dim, dark
        // Only an Android game can tell
        case airplane, lamp, night
        // Time
        case start, always, every, after, still, minute
        // The screen
        case atLeast, atMost, same, more, touching, visible, mood

        /// Whether it lasts: only then can it be a condition, or go on and on.
        var isState: Bool {
            switch self {
            case .press, .release, .elsewhere, .tap, .swipeLeft, .swipeRight, .swipeUp, .swipeDown, .doubleTap, .pinchIn, .pinchOut, .shake, .knock, .drop, .turnLeft, .turnRight, .volumeUp, .volumeDown, .comeBack, .start, .every, .minute: return false
            default: return true
            }
        }
        var takesThing: Bool { [.press, .release, .elsewhere, .held, .over, .atLeast, .atMost, .same, .more, .touching, .visible, .mood].contains(self) }
        var takesOther: Bool { self == .touching || self == .same || self == .more }
        /// Whether what it speaks of has to count something.
        var needsCount: Bool { self == .atLeast || self == .atMost || self == .same || self == .more }
        /// Whether it is about a character, and how it feels.
        var takesMood: Bool { self == .mood }
        func suits(_ thing: Thing) -> Bool { needsCount ? thing.counts : !takesMood || thing.kind == .actor }
        var takesAmount: Bool { self == .atLeast || self == .atMost || isInSeconds }
        var isInSeconds: Bool { [.every, .after, .still].contains(self) }
    }

    static let groups: [(name: String, kinds: [Kind])] = [
        ("finger", [.press, .held, .release, .elsewhere, .over, .finger, .tap, .doubleTap, .swipeLeft, .swipeRight, .swipeUp, .swipeDown, .pinchOut, .pinchIn]),
        ("hand", [.shake, .knock, .drop, .turnLeft, .turnRight, .tiltLeft, .tiltRight, .flat, .faceDown, .upright, .onEnd, .upsideDown, .north]),
        ("phone", [.volumeUp, .volumeDown, .loudest, .plugged, .near, .bright, .dim, .dark, .comeBack, .airplane, .lamp, .night]),
        ("time", [.start, .always, .every, .after, .still, .minute]),
        ("screen", [.atLeast, .atMost, .same, .more, .touching, .visible]),
        ("actor", [.mood])
    ]
    /// What only one of the two games can feel: a level that needs it cannot be won on the other.
    /// An iPhone keeps its proximity sensor asleep while a game lies on its side.
    static let onlyAndroid: Set<Kind> = [.airplane, .lamp, .night, .near]
    /// What some phones and most tablets lack.
    static let rare: Set<Kind> = [.near, .north]
    static let ofMotion: Set<Kind> = [.shake, .knock, .drop, .turnLeft, .turnRight, .tiltLeft, .tiltRight, .flat, .faceDown, .upright, .onEnd, .upsideDown, .north, .still]

    var kind: Kind
    var thing: Int?
    var other: Int?
    /// A count, or tenths of a second.
    var amount = 0
    var mood: Thing.Mood?

    func names(_ id: Int) -> Bool { thing == id || other == id }
}

struct Condition: Codable, Equatable {
    var when: When
    var isNot = false
}

/// What a rule does. While it goes on and on, its amount is for one second.
struct Step: Codable, Equatable {
    enum Tune: String, Codable, CaseIterable { case hint, step, token, knock, ring, click, drop, slice, peel, net, purr }

    enum Kind: String, Codable, CaseIterable {
        case add, take, set, copy, measure, random
        // A sensor, as a number
        case readLight, readTilt, readNorth, readTurn, readSeconds, readAway
        case home, left, right, up, down, goTo, stick, toward, follow, drift, roll, slide, lean, jump
        case turn, turnTo, widen, heighten, show, hide, toggle,
             /* not chosen yet */ nothing, write, paint, mood, fail, sound, buzz, reset, win

        var takesThing: Bool { ![.nothing, .fail, .sound, .buzz, .reset, .win].contains(self) }
        var takesOther: Bool { [.goTo, .stick, .toward, .copy, .measure, .turnTo].contains(self) }
        /// What reads better after the thing: "the button goes onto the bar".
        var comesAfter: Bool { takesOther }
        var needsCount: Bool { [.add, .take, .set, .copy, .measure, .random].contains(self) || isReading }
        var takesMood: Bool { self == .mood }
        /// A character has colours of its own.
        func suits(_ thing: Thing) -> Bool { needsCount ? thing.counts : takesMood ? thing.kind == .actor : self != .paint || thing.kind != .actor }
        /// What the other one has to be able to say.
        var otherCounts: Bool { self == .copy || self == .turnTo }
        var isReading: Bool { [.readLight, .readTilt, .readNorth, .readTurn, .readSeconds, .readAway].contains(self) }
        var takesAmount: Bool { [.add, .take, .set, .random, .left, .right, .up, .down, .toward, .drift, .roll, .slide, .lean, .turn, .widen, .heighten].contains(self) }
    }

    static let ofMotion: Set<Kind> = [.roll, .slide, .lean, .readTilt, .readNorth, .readTurn]

    var kind: Kind
    var thing: Int?
    var other: Int?
    var amount = 0
    var words = ""
    var tint = Thing.Tint.fill
    var tune = Tune.hint
    var mood: Thing.Mood?
    /// How long after the step before, in tenths of a second.
    var after = 0

    func names(_ id: Int) -> Bool { thing == id || other == id }
}

struct Rule: Codable, Equatable {
    var when: When
    /// For what lasts: done as long as it does, rather than once when it begins.
    var goesOn = false
    /// Done one time in so many, or the first time and never again.
    var nth = 1
    var isSingle = false
    /// One chance in `nth`, rather than one time in `nth`.
    var isLucky = false
    var ifs: [Condition] = []
    /// In seconds.
    var wait = 0.0
    var then: [Step]
    /// When it happens but one of the conditions says no.
    var orElse: [Step] = []

    var steps: [Step] { then + orElse }
}

/// Anything that JSON may hold, and whether it says nothing.
private struct Anything: Decodable {
    let isBlank: Bool

    init(from decoder: Decoder) throws {
        if let list = try? decoder.unkeyedContainer() { isBlank = list.count == 0; return }
        guard let one = try? decoder.singleValueContainer() else { isBlank = false; return }
        isBlank = one.decodeNil() || (try? one.decode(Bool.self)) == false || (try? one.decode(Double.self)) == 0 || (try? one.decode(String.self)) == ""
    }
}

private struct AnyKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

private extension Decoder {
    /// Its fields, if none of them says something that only a later version understands.
    func fields<Key: CodingKey>(_ known: Key.Type) throws -> KeyedDecodingContainer<Key> {
        let all = try container(keyedBy: AnyKey.self)
        for key in all.allKeys where known.init(stringValue: key.stringValue) == nil {
            guard try all.decode(Anything.self, forKey: key).isBlank else { throw DecodingError.dataCorruptedError(forKey: key, in: all, debugDescription: "unknown") }
        }
        return try container(keyedBy: known)
    }
}

// What is missing is as it is by default: a later version may add to a level without losing those already made.
private extension KeyedDecodingContainer {
    func get<T: Decodable>(_ key: Key, _ fallback: T) throws -> T { try decodeIfPresent(T.self, forKey: key) ?? fallback }
}

extension Recipe {
    init(from decoder: Decoder) throws {
        let c = try decoder.fields(CodingKeys.self)
        format = try c.decode(Int.self, forKey: .format)
        clue = try c.get(.clue, "")
        colour = try c.get(.colour, 1)
        decor = try c.get(.decor, "")
        things = try c.get(.things, [])
        rules = try c.get(.rules, [])
    }
}

extension Thing {
    init(from decoder: Decoder) throws {
        let c = try decoder.fields(CodingKeys.self)
        self.init(id: try c.decode(Int.self, forKey: .id), kind: try c.decode(Kind.self, forKey: .kind))
        (x, y, w, h) = (try c.get(.x, x), try c.get(.y, y), try c.get(.w, w), try c.get(.h, h))
        (turn, value, words) = (try c.get(.turn, turn), try c.get(.value, value), try c.get(.words, words))
        (tint, isHidden, loose) = (try c.get(.tint, tint), try c.get(.isHidden, false), try c.get(.loose, .no))
        (isMirrored, roam, pace) = (try c.get(.isMirrored, false), try c.get(.roam, .no), try c.get(.pace, 250))
        mood = try c.get(.mood, .calm)
    }
}

extension When {
    init(from decoder: Decoder) throws {
        let c = try decoder.fields(CodingKeys.self)
        self.init(kind: try c.decode(Kind.self, forKey: .kind), thing: try c.decodeIfPresent(Int.self, forKey: .thing),
                  other: try c.decodeIfPresent(Int.self, forKey: .other), amount: try c.get(.amount, 0), mood: try c.decodeIfPresent(Thing.Mood.self, forKey: .mood))
    }
}

extension Condition {
    init(from decoder: Decoder) throws {
        let c = try decoder.fields(CodingKeys.self)
        self.init(when: try c.decode(When.self, forKey: .when), isNot: try c.get(.isNot, false))
    }
}

extension Step {
    init(from decoder: Decoder) throws {
        let c = try decoder.fields(CodingKeys.self)
        self.init(kind: try c.decode(Kind.self, forKey: .kind), thing: try c.decodeIfPresent(Int.self, forKey: .thing),
                  other: try c.decodeIfPresent(Int.self, forKey: .other), amount: try c.get(.amount, 0),
                  words: try c.get(.words, ""), tint: try c.get(.tint, .fill), tune: try c.get(.tune, .hint), mood: try c.decodeIfPresent(Thing.Mood.self, forKey: .mood), after: try c.get(.after, 0))
    }
}

extension Rule {
    init(from decoder: Decoder) throws {
        let c = try decoder.fields(CodingKeys.self)
        self.init(when: try c.decode(When.self, forKey: .when), goesOn: try c.get(.goesOn, false), nth: try c.get(.nth, 1), isSingle: try c.get(.isSingle, false), isLucky: try c.get(.isLucky, false),
                  ifs: try c.get(.ifs, []), wait: try c.get(.wait, 0), then: try c.decode([Step].self, forKey: .then), orElse: try c.get(.orElse, []))
    }
}
