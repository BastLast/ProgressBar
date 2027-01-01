import Foundation

/// The only words a level can be written with. Whoever receives it reads them in their own language, and nobody can
/// write an insult, an address or a name. A text is the keys of its words, with a space between them.
enum Words {
    static let most = 8

    static let groups: [(name: String, keys: [String])] = [
        ("doing", ["press", "hold", "release", "wait", "shake", "tilt", "turn", "flip", "knock", "swipe", "pinch", "pull", "drag", "lift", "plug", "hide", "look", "listen", "count", "sleep"]),
        ("things", ["finger", "phone", "screen", "bar", "button", "number", "light", "sound", "charger", "table", "sky", "door", "cat", "banana", "nothing", "everything"]),
        ("where", ["flat", "left", "right", "up", "down", "here", "elsewhere", "behind", "inside", "north"]),
        ("how", ["fast", "slow", "long", "short", "big", "small", "hot", "cold", "dark", "bright", "empty", "full", "first", "last", "together", "alone"]),
        ("links", ["not", "more", "less", "and", "or", "then", "before", "after", "until", "with", "without", "too", "never", "always", "now", "again"]),
        ("talking", ["hello", "ok", "yes", "no", "thanks", "sorry", "bravo", "almost", "help", "lost", "patience", "easy", "hard", "secret", "trap", "lie", "truth", "maybe"]),
        ("signs", ["!", "?", "…", "+", "-", "%", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9"])
    ]
    private static let known = Set(groups.flatMap(\.keys))
    private static let asTheyAre = Set(groups.last!.keys)

    static func split(_ words: String) -> [String] { words.split(separator: " ").map(String.init) }
    static func areKnown(_ words: String) -> Bool { guard words.utf8.count <= 120 else { return false }; let keys = split(words); return keys.count <= most && keys.allSatisfy(known.contains) }
    static func one(_ key: String) -> String { asTheyAre.contains(key) ? key : text("word_\(key)") }

    /// As it is read: a capital first, and figures side by side.
    static func read(_ words: String) -> String {
        var line = "", last = ""
        for key in split(words) where known.contains(key) {
            let isTight = asTheyAre.contains(key) && (asTheyAre.contains(last) || ["!", "?", "…", "%"].contains(key))
            line += (line.isEmpty || isTight ? "" : " ") + one(key)
            last = key
        }
        return line.prefix(1).uppercased() + line.dropFirst()
    }
}
