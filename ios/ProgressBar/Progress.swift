import Foundation

/// What passing over a level cost: a token, lent until the level is won, or nothing.
enum Payment: String { case token = "TOKEN", free = "FREE", givenBack = "GIVEN_BACK" }

/// The levels won and those passed over, by their ids: their order may change.
final class Progress {
    enum CodeAnswer { case right, wrong, used }

    /// Hidden in the tips of Crownicles, the same in all its languages.
    static let code = "fzbyeifea"
    /// How long someone searches before being asked whether they are stuck.
    static let stuckAfter: TimeInterval = 20 * 60

    let store: UserDefaults
    private let order: [Int]
    private let playable: (Int) -> Bool

    init(store: UserDefaults = .standard, order: [Int] = Levels.order, playable: @escaping (Int) -> Bool = { _ in true }) {
        self.store = store
        self.order = order
        self.playable = playable
    }

    // MARK: Levels

    var won: Set<Int> { Set(read("done").compactMap { Int($0) }) }

    /// How each level passed over was paid for.
    var skipped: [Int: Payment] {
        read("skipped").reduce(into: [:]) { found, entry in
            let parts = entry.split(separator: ":")
            if parts.count == 2, let id = Int(parts[0]) { found[id] = Payment(rawValue: String(parts[1])) ?? .free }
        }
    }

    /// Winning a level passed over gives its token back, once.
    func win(_ id: Int) {
        write("done", won.union([id]).sorted().map(String.init))
        if skipped[id] == .token { save(id, .givenBack) }
    }

    /// The first level neither won nor passed over, or nil once the game is over.
    var current: Int? {
        let behind = won.union(skipped.keys)
        return order.first { !behind.contains($0) && playable($0) }
    }

    func isOpen(_ id: Int) -> Bool {
        playable(id) && (won.contains(id) || skipped[id] != nil || id == current)
    }

    /// The level that follows, nil being the end. One this phone cannot play gives way to the next.
    func after(_ id: Int) -> Int? {
        guard let place = order.firstIndex(of: id), let next = order[(place + 1)...].first(where: playable) else { return nil }
        return isOpen(next) ? next : current
    }

    /// What follows a win: the first time, where the player had got to, even when a level was won out of its turn;
    /// playing old ones again, the next one.
    func afterWinning(_ id: Int, isFirst: Bool) -> Int? { isFirst ? current : after(id) }

    /// Every level this phone can play, in order.
    var possible: [Int] { order.filter(playable) }

    /// How much of what this phone can play is won, from 0 to 1.
    var share: Double {
        let possible = possible
        return possible.isEmpty ? 0 : Double(possible.filter(won.contains).count) / Double(possible.count)
    }

    /// Whether every level this phone can play is won, counting this one as such.
    func isFull(with id: Int? = nil) -> Bool {
        let won = won.union(id.map { [$0] } ?? [])
        return order.allSatisfy { won.contains($0) || !playable($0) }
    }

    // MARK: Tokens

    var isCodeUsed: Bool { store.bool(forKey: "code") }

    /// One to start with, one for the secret code, less those lent to levels not won yet.
    var tokens: Int { max(0, 1 + (isCodeUsed ? 1 : 0) - skipped.values.filter { $0 == .token }.count) }

    func enter(code: String) -> CodeAnswer {
        guard code.filter({ !$0.isWhitespace }).lowercased() == Progress.code else { return .wrong }
        if isCodeUsed { return .used }
        store.set(true, forKey: "code")
        return .right
    }

    /// Whether a level can be passed over: with a token, or for free once stuck on it.
    func canSkip(_ id: Int) -> Bool { skipped[id] != nil || won.contains(id) || tokens > 0 || isStuck(id) }

    /// Whether passing over this level takes a token; one already behind never costs a second one.
    func skipCosts(_ id: Int) -> Bool { skipped[id] == nil && !won.contains(id) && tokens > 0 }

    @discardableResult
    func skip(_ id: Int, isFree: Bool = false) -> Bool {
        guard isFree || canSkip(id) else { return false }
        if skipped[id] == nil && !won.contains(id) { save(id, tokens > 0 && !isFree ? .token : .free) }
        return true
    }

    // MARK: Time

    /// How long a level has been searched, over all the visits.
    func searched(_ id: Int) -> TimeInterval { store.double(forKey: "time.\(id)") }

    func search(_ id: Int, for time: TimeInterval) { store.set(searched(id) + time, forKey: "time.\(id)") }

    func isStuck(_ id: Int) -> Bool { searched(id) >= Progress.stuckAfter }

    /// Asked only once per level; the way out stays open afterwards.
    func shouldAsk(_ id: Int) -> Bool { isStuck(id) && !store.bool(forKey: "asked.\(id)") && !won.contains(id) }

    func asked(_ id: Int) { store.set(true, forKey: "asked.\(id)") }

    /// How many clues of a level were read, over all the visits.
    func cluesRead(_ id: Int) -> Int { store.integer(forKey: "clues.\(id)") }

    func read(_ rank: Int, of id: Int) { store.set(max(rank, cluesRead(id)), forKey: "clues.\(id)") }

    // MARK: Settings

    var look: Look {
        get { store.string(forKey: "look").flatMap(Look.init) ?? .colour }
        set { store.set(newValue.rawValue, forKey: "look") }
    }

    /// When the game was left on the level of sleep, in case the phone closes it meanwhile.
    var asleepSince: Date? {
        get { store.object(forKey: "asleep") as? Date }
        set { store.set(newValue, forKey: "asleep") }
    }

    /// Whether the player left the level that jams at 99 %: it only goes on once started again.
    var isJammed: Bool {
        get { store.bool(forKey: "jammed") }
        set { store.set(newValue, forKey: "jammed") }
    }

    /// How many times the same level has jammed in the HARDCORE mode, where it does so twice.
    var jams: Int {
        get { store.integer(forKey: "jams") }
        set { store.set(newValue, forKey: "jams") }
    }

    private func save(_ id: Int, _ payment: Payment) {
        write("skipped", skipped.merging([id: payment]) { $1 }.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value.rawValue)" })
    }

    private func read(_ key: String) -> [String] { (store.string(forKey: key) ?? "").split(separator: ",").map(String.init) }
    private func write(_ key: String, _ values: [String]) { store.set(values.joined(separator: ","), forKey: key) }
}
