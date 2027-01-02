import UIKit

/// How a level is played. It is told to each one as it opens, and is no setting of the game.
enum Mode {
    /// The game itself, and its run.
    case base
    /// HARDCORE, and every fall counts.
    case climb
    /// HARDCORE, a level already behind, for nothing.
    case practice

    var isHard: Bool { self != .base }
}

/// The climb of the HARDCORE mode: every level in a row, each in its hard version, for the fewest falls. All is
/// written down as it goes, apart from the game: nothing done here changes anything there.
final class Hard {
    private let store: UserDefaults
    private let base: Progress
    /// What is achieved on the way.
    var earn: (Achievement) -> Void = { _ in }
    /// The levels already behind in this mode, over all the climbs: those that can be practised. What a level writes
    /// down for itself goes there as well.
    let progress: Progress

    init(store: UserDefaults? = nil, base: Progress, progress: Progress? = nil) {
        let store = store ?? Hard.ownStore
        self.store = store
        self.base = base
        self.progress = progress ?? Progress(store: store, playable: { base.possible.contains($0) })
        elapsed = store.double(forKey: "climb.elapsed")
    }

    static let suite = "hard"
    private static var ownStore: UserDefaults { UserDefaults(suiteName: suite) ?? .standard }

    /// As the run is, once the game is finished; and at once in the builds made to be tried.
    var isUnlocked: Bool { base.current == nil || Workshop.isTested }

    /// Whether the menu is turned to this mode.
    var isOn: Bool {
        get { store.bool(forKey: "menu.hard") }
        set { store.set(newValue, forKey: "menu.hard") }
    }
    var isShown: Bool { isOn && isUnlocked }

    /// Where the climb has got to, from 1.
    var place: Int { next.flatMap { Levels.order.firstIndex(of: $0) }.map { $0 + 1 } ?? 1 }

    /// Without the seconds: they are not what counts here.
    /// To the minute, which is all that counts in a climb.
    static func write(_ time: TimeInterval) -> String { Run.words(max(60, time), [.hour, .minute]) }

    private var levels: [Int] { base.possible }

    // MARK: The climb under way

    /// The level the climb goes on with, by its id; nil when none is under way.
    private(set) var next: Int? {
        get { let id = store.integer(forKey: "climb.next"); return levels.contains(id) ? id : nil }
        set { store.set(newValue ?? 0, forKey: "climb.next") }
    }

    /// How many times one fell on each level of this climb.
    private(set) var falls: [Int: Int] {
        get { read("climb.falls") }
        set { write(newValue, "climb.falls") }
    }

    /// Those left to go on without them.
    private(set) var passed: Set<Int> {
        get { Set(read("climb.passed").keys) }
        set { write(newValue.reduce(into: [:]) { $0[$1] = 1 }, "climb.passed") }
    }

    var total: Int { falls.values.reduce(0, +) }

    /// Kept at hand, and written by `save`: it changes at each frame.
    private(set) var elapsed: TimeInterval
    func tick(_ dt: TimeInterval) { elapsed += dt }
    func save() { store.set(elapsed, forKey: "climb.elapsed") }

    /// Levels won since the last fall.
    private var row: Int {
        get { store.integer(forKey: "climb.row") }
        set { store.set(newValue, forKey: "climb.row") }
    }

    func start() -> Int? {
        falls = [:]
        row = 0
        passed = []
        elapsed = 0
        forgetAttempt()
        next = levels.first
        save()
        return next
    }

    /// The level to play now. Who killed the game in the middle of a try has fallen.
    func goOn() -> Int? {
        if let next, store.integer(forKey: "climb.attempt") == next { fall(next) }
        return next
    }

    // MARK: A try

    /// Written down as soon as a level is touched, and rubbed out once it is over.
    func begin(_ id: Int) { store.set(id, forKey: "climb.attempt") }

    private func forgetAttempt() { ["climb.attempt", "climb.burnt", "climb.left", "climb.leftAt"].forEach(store.removeObject) }

    func fall(_ id: Int) {
        falls[id] = min(Hardcore.cap, falls[id, default: 0] + 1)
        row = 0
        earn(.ouch)
        forgetAttempt()
        save()
    }

    /// Won with so many seconds left to burn.
    func win(_ id: Int, left: Double = .infinity) {
        progress.win(id)
        row = falls[id, default: 0] == 0 ? row + 1 : 0
        if row >= Hardcore.spotless { earn(.notAScratch) }
        if falls[id, default: 0] >= Hardcore.tenthRound { earn(.tenthRound) }
        if left < Hardcore.close { earn(.closeCall) }
        leave(id)
    }

    /// What passing over this level costs in all.
    func cost(_ id: Int, isMissing: Bool) -> Int { max(falls[id, default: 0], isMissing ? Hardcore.missing : Hardcore.cap) }

    func passOver(_ id: Int, isMissing: Bool) {
        falls[id] = cost(id, isMissing: isMissing)
        row = 0
        passed.insert(id)
        progress.skip(id, isFree: true)
        leave(id)
    }

    /// The level is behind: `next` is the one that follows, or nil at the top, where the best climb is kept.
    private func leave(_ id: Int) {
        forgetAttempt()
        let place = levels.firstIndex(of: id) ?? levels.count
        next = place + 1 < levels.count ? levels[place + 1] : nil
        save()
        // By the places: those left to go on, or that this device cannot play, are behind too
        let behind = next.flatMap { Levels.order.firstIndex(of: $0) } ?? Levels.order.count
        if behind >= Hardcore.warm { earn(.warmingUp) }
        if behind >= Hardcore.whiteHot { earn(.whiteHot) }
        guard next == nil else { return }
        earn(.unbreakable)
        if total < Hardcore.masterly { earn(.masterstroke) }
        isRecord = best.map { (total, elapsed) < ($0.falls, $0.time) } ?? true
        guard isRecord else { return }
        store.set(total, forKey: "best.falls")
        store.set(elapsed, forKey: "best.time")
        store.set(levels.count, forKey: "best.levels")
    }

    // MARK: A level one may walk away from

    /// How far the fuse had burnt when the level was left, for those where leaving is the level.
    func keep(_ id: Int, burnt: Double, at now: Date = Date()) {
        store.set(id, forKey: "climb.left")
        store.set(burnt, forKey: "climb.burnt")
        store.set(now.timeIntervalSince1970, forKey: "climb.leftAt")
    }

    /// The level that was left so, if any: that is where who comes back by the icon of the game wants to be.
    var left: Int? { next.flatMap { $0 == store.integer(forKey: "climb.left") ? $0 : nil } }

    /// What is burnt now, whether or not the fuse burnt meanwhile; once.
    func takeBurnt(_ id: Int, whileAway: Bool, now: Date = Date()) -> Double {
        guard left == id else { return 0 }
        let away = whileAway ? max(0, now.timeIntervalSince1970 - store.double(forKey: "climb.leftAt")) : 0
        defer { forgetAttempt() }
        return store.double(forKey: "climb.burnt") + away
    }

    // MARK: The best climb

    /// Whether the climb that has just ended is the best one.
    private(set) var isRecord = false

    /// On as many levels as there are now.
    var best: (falls: Int, time: TimeInterval)? {
        let time = store.double(forKey: "best.time")
        return time > 0 && store.integer(forKey: "best.levels") == levels.count ? (store.integer(forKey: "best.falls"), time) : nil
    }

    /// As others see it, in one number: the levels this device cannot play cost something, for all to climb as high.
    var ranked: Int? {
        best.flatMap { $0.time < Hardcore.soonest ? nil : Hardcore.score(falls: $0.falls + (Levels.order.count - levels.count) * Hardcore.missing, time: $0.time) }
    }

    // MARK: Practice

    /// Any level already behind; all of them in the builds made to be tried.
    func canPractise(_ id: Int) -> Bool { levels.contains(id) && (Workshop.isTested || progress.won.contains(id) || progress.skipped[id] != nil) }
    var hasPractice: Bool { levels.contains(where: canPractise) }

    private func read(_ key: String) -> [Int: Int] {
        (store.string(forKey: key) ?? "").split(separator: ",").reduce(into: [:]) { found, entry in
            let parts = entry.split(separator: ":").compactMap { Int($0) }
            if parts.count == 2 { found[parts[0]] = parts[1] }
        }
    }

    private func write(_ values: [Int: Int], _ key: String) {
        store.set(values.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ","), forKey: key)
    }
}

#if DEBUG
extension Hard {
    /// A climb as it may be when it comes to this place, with a few falls here and there; past the last one, it is over.
    func imagine(upTo place: Int) {
        _ = start()
        falls = [3: 1, 19: 2, 7: 1, 8: 4, 18: 1, 17: 3, 13: 6, 90: 10, 34: 1, 26: 2, 28: 1, 42: 5, 57: 1, 41: 2, 63: 1, 81: 3, 52: 2, 54: 1, 58: 7, 66: 2, 97: 4, 60: 1, 88: 2, 89: 3, 76: 1, 82: 2].filter { entry in levels.prefix(place - 1).contains(entry.key) }
        passed = Set([90]).filter { falls[$0] != nil }
        elapsed = Double(min(place, levels.count)) * 68
        levels.prefix(place - 1).forEach(progress.win)
        next = place <= levels.count ? levels[place - 1] : nil
    }
}
#endif
