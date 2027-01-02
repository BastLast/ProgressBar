import Foundation

/// Every level in a row against the clock, for who has finished the game. All is written down as it goes: some
/// levels are won by leaving the game, which the phone may then close. The clock only runs while a level can be played.
final class Run {
    /// What passing over a level costs, in seconds.
    static let penalty: TimeInterval = 120

    private let store: UserDefaults
    private let progress: Progress

    init(store: UserDefaults, progress: Progress) {
        self.store = store
        self.progress = progress
        elapsed = store.double(forKey: "run.elapsed")
    }

    var isUnlocked: Bool { progress.current == nil }
    /// Whether a run was ever brought to its end, even with fewer levels than there are now.
    var wasFinished: Bool { store.double(forKey: "run.record") > 0 }

    /// The level a run left halfway goes on with, by its id; nil when none is under way.
    var next: Int? {
        let id = store.integer(forKey: "run.next")
        return progress.possible.contains(id) ? id : nil
    }

    /// Whether the levels shown are those of the run, and not one chosen from the list meanwhile.
    private(set) var isOn: Bool {
        get { store.bool(forKey: "run.on") }
        set { store.set(newValue, forKey: "run.on") }
    }

    private(set) var passed: Int {
        get { store.integer(forKey: "run.passed") }
        set { store.set(newValue, forKey: "run.passed") }
    }

    /// Kept at hand, and written by `save`: it changes at each frame.
    private(set) var elapsed: TimeInterval

    func start() -> Int? {
        store.set(progress.possible.first ?? 0, forKey: "run.next")
        elapsed = 0
        passed = 0
        // All is as new: nobody is still hiding on the bar of the first level
        progress.lostPercent = .home
        save()
        return goOn()
    }

    func goOn() -> Int? {
        isOn = next != nil
        return next
    }

    /// Back in the menu: the levels opened from there are not part of the run.
    func putAside() { isOn = false }

    func isPlaying(_ id: Int) -> Bool { isOn && next == id }

    func tick(_ dt: TimeInterval) { elapsed += dt }
    func save() { store.set(elapsed, forKey: "run.elapsed") }

    /// The level is behind: `next` is the one that follows, or nil at the end of the run, whose record is then kept.
    func leave(_ id: Int, isPassedOver: Bool) {
        let levels = progress.possible, place = levels.firstIndex(of: id) ?? levels.count
        store.set(place + 1 < levels.count ? levels[place + 1] : 0, forKey: "run.next")
        if isPassedOver {
            passed += 1
            elapsed += Run.penalty
        }
        save()
        guard next == nil else { return }
        isRecord = record.map { elapsed < $0 } ?? true
        guard isRecord else { return }
        store.set(elapsed, forKey: "run.record")
        store.set(levels.count, forKey: "run.recordLevels")
    }

    /// Whether the run that has just ended is the best one.
    private(set) var isRecord = false

    /// The best time made on as many levels as there are now.
    var record: TimeInterval? {
        let time = store.double(forKey: "run.record")
        return time > 0 && store.integer(forKey: "run.recordLevels") == progress.possible.count ? time : nil
    }

    /// The record as others see it: the levels this device cannot play count as passed over, for all to run as far.
    var rankedTime: TimeInterval? { record.map { $0 + Double(Levels.order.count - progress.possible.count) * Run.penalty } }

    /// As 1 h 4 min 5 s, in the language of the game: nobody takes minutes for seconds.
    static func words(_ time: TimeInterval, _ units: NSCalendar.Unit = [.hour, .minute, .second]) -> String {
        let writer = DateComponentsFormatter()
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        writer.calendar = calendar
        writer.unitsStyle = .short
        // One by one: together they would be joined as in a sentence
        let whole = Int(time), parts = [(NSCalendar.Unit.hour, 3600, whole / 3600), (.minute, 60, whole / 60 % 60), (.second, 1, whole % 60)]
        return parts.filter { units.contains($0.0) && $0.2 > 0 }.compactMap { unit, lasts, count in
            writer.allowedUnits = unit
            return writer.string(from: Double(count * lasts))?.replacingOccurrences(of: "\u{a0}", with: " ").replacingOccurrences(of: "\u{202f}", with: " ")
        }.joined(separator: " ")
    }

    /// As 4:05.3, or 1:04:05.3.
    static func write(_ time: TimeInterval) -> String {
        let tenths = Int(time * 10 + 0.0001), seconds = tenths / 10, minutes = seconds / 60
        let short = String(format: "%02d.%d", seconds % 60, tenths % 10)
        return minutes < 60 ? "\(minutes):\(short)" : String(format: "%d:%02d:", minutes / 60, minutes % 60) + short
    }
}
