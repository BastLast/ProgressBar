import Foundation

/// What passing over a level cost: a token, lent until the level is won, or nothing.
enum Payment: String { case token = "TOKEN", free = "FREE", givenBack = "GIVEN_BACK" }

/// The levels won and those passed over, by the number they were born with: their order may change.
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
            if parts.count == 2, let birth = Int(parts[0]) { found[birth] = Payment(rawValue: String(parts[1])) ?? .free }
        }
    }

    /// Winning a level passed over gives its token back, once.
    func win(_ birth: Int) {
        write("done", won.union([birth]).sorted().map(String.init))
        if skipped[birth] == .token { save(birth, .givenBack) }
    }

    /// The first level neither won nor passed over, or nil once the game is over.
    var current: Int? {
        let behind = won.union(skipped.keys)
        return order.first { !behind.contains($0) && playable($0) }
    }

    func isOpen(_ birth: Int) -> Bool {
        playable(birth) && (won.contains(birth) || skipped[birth] != nil || birth == current)
    }

    /// The level that follows, nil being the end. One this phone cannot play gives way to the next.
    func after(_ birth: Int) -> Int? {
        guard let place = order.firstIndex(of: birth), let next = order[(place + 1)...].first(where: playable) else { return nil }
        return isOpen(next) ? next : current
    }

    /// What follows a win: the first time, where the player had got to, even when a level was won out of its turn;
    /// playing old ones again, the next one.
    func afterWinning(_ birth: Int, isFirst: Bool) -> Int? { isFirst ? current : after(birth) }

    /// Every level this phone can play, in order.
    var possible: [Int] { order.filter(playable) }

    /// How much of what this phone can play is won, from 0 to 1.
    var share: Double {
        let possible = possible
        return possible.isEmpty ? 0 : Double(possible.filter(won.contains).count) / Double(possible.count)
    }

    /// Whether every level this phone can play is won, counting this one as such.
    func isFull(with birth: Int? = nil) -> Bool {
        let won = won.union(birth.map { [$0] } ?? [])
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
    func canSkip(_ birth: Int) -> Bool { skipped[birth] != nil || won.contains(birth) || tokens > 0 || isStuck(birth) }

    /// Whether passing over this level takes a token; one already behind never costs a second one.
    func skipCosts(_ birth: Int) -> Bool { skipped[birth] == nil && !won.contains(birth) && tokens > 0 }

    @discardableResult
    func skip(_ birth: Int, isFree: Bool = false) -> Bool {
        guard isFree || canSkip(birth) else { return false }
        if skipped[birth] == nil && !won.contains(birth) { save(birth, tokens > 0 && !isFree ? .token : .free) }
        return true
    }

    // MARK: Time

    /// How long a level has been searched, over all the visits.
    func searched(_ birth: Int) -> TimeInterval { store.double(forKey: "time.\(birth)") }

    func search(_ birth: Int, for time: TimeInterval) { store.set(searched(birth) + time, forKey: "time.\(birth)") }

    func isStuck(_ birth: Int) -> Bool { searched(birth) >= Progress.stuckAfter }

    /// Asked only once per level; the way out stays open afterwards.
    func shouldAsk(_ birth: Int) -> Bool { isStuck(birth) && !store.bool(forKey: "asked.\(birth)") && !won.contains(birth) }

    func asked(_ birth: Int) { store.set(true, forKey: "asked.\(birth)") }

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

    private func save(_ birth: Int, _ payment: Payment) {
        write("skipped", skipped.merging([birth: payment]) { $1 }.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value.rawValue)" })
    }

    private func read(_ key: String) -> [String] { (store.string(forKey: key) ?? "").split(separator: ",").map(String.init) }
    private func write(_ key: String, _ values: [String]) { store.set(values.joined(separator: ","), forKey: key) }
}
