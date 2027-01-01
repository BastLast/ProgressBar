import GameKit
import UIKit

/// What the game rewards, the same as on Android (store/succes there). The name of each case is the end of its
/// identifier in App Store Connect: com.bastlast.progressbar.first_drop.
enum Achievement: String, CaseIterable {
    case firstDrop = "first_drop", handful = "a_handful", rising = "on_the_rise", nudge = "a_little_nudge"
    case outfits = "change_of_outfit", quarter = "a_quarter_full", half = "half_full", brim = "full_to_the_brim"
    case noNet = "no_safety_net", highWire = "high_wire", quick = "against_the_clock", stubborn, rematch
    case mistakes = "practice_makes_perfect", forFun = "just_for_fun"
    // Those of the workshop: made, chained, shared, received
    case homeMade = "home_made", foreman, noBar = "not_a_bar_in_sight", scientist = "mad_scientist", ownTrap = "own_trap"
    case chainReaction = "chain_reaction", yourTurn = "your_turn", oneAfterAnother = "one_after_another"
    case mail = "you_have_mail", parcel = "special_delivery", audience = "good_audience"
    // Those of the HARDCORE mode, told of by Hard
    case ouch, warmingUp = "warming_up", whiteHot = "white_hot", unbreakable
    case notAScratch = "not_a_scratch", tenthRound = "tenth_round", masterstroke, closeCall = "close_call"
    case coolHead = "cool_head", steadyHand = "steady_hand", purr, goodCompany = "in_good_company"

    var id: String { "com.bastlast.progressbar.\(rawValue)" }

    /// More than one makes a progressive achievement.
    var steps: Int {
        switch self {
        case .handful, .foreman: return 5
        case .rising, .forFun, .audience: return 10
        case .outfits: return 3
        case .quarter: return 25
        case .half: return 50
        case .mistakes: return 100
        default: return 1
        }
    }
}

/// Counts on the phone what the player achieves, whether or not Game Center is on. It is off until chosen in the
/// settings, and nothing of it starts before; once on, all that is due is sent, however old.
final class Achievements {
    /// Won by leaving it: coming back to it is no rematch.
    private static let wonByLeaving: Set = [29, 83, 99]

    private let store: UserDefaults
    private let progress: Progress
    private let centre: GameCentre
    /// What Game Center has already been told since the game was started.
    private var sent: [Achievement: Int] = [:]
    private var sentTime: TimeInterval?
    /// The best time of the run as others see it, if there is one.
    var rankedTime: () -> TimeInterval? = { nil }
    private var sentClimb: Int?
    /// The best climb of the HARDCORE mode, in one number.
    var rankedClimb: () -> Int? = { nil }

    init(store: UserDefaults = .standard, progress: Progress, centre: GameCentre = AppleGameCentre()) {
        self.store = store
        self.progress = progress
        self.centre = centre
    }

    // MARK: What happens in the game

    func earn(_ achievement: Achievement) { add(achievement.rawValue, to: "earned") }

    /// A level opened again without having been won since the last time had been left.
    func open(_ id: Int) {
        if all("opened").contains(String(id)) { add(String(id), to: "left") }
        add(String(id), to: "opened")
    }

    func readHint() {
        earn(.nudge)
        keep([], "withoutHint")
    }

    /// The bar emptied or shaken, once for each mistake.
    func mistake() { store.set(store.integer(forKey: key("mistakes")) + 1, forKey: key("mistakes")) }

    /// To be told before the win is saved, which is how a level won again is known.
    func win(_ id: Int, hinted: Bool, searched: TimeInterval, now: Date = Date()) {
        let level = String(id), won = progress.won
        if won.contains(id) { add(level, to: "replayed") }
        if progress.isFull(with: id) { earn(.brim) }
        add(progress.look.rawValue, to: "looks")

        let withoutHint = hinted ? [] : all("withoutHint").union([level])
        keep(withoutHint, "withoutHint")
        if withoutHint.count >= 10 { earn(.noNet) }
        if withoutHint.count >= 25 { earn(.highWire) }

        var last = store.dictionary(forKey: key("lastWins")) as? [String: Double] ?? [:]
        last = last.filter { (0...600).contains(now.timeIntervalSince1970 - $0.value) }
        last[level] = now.timeIntervalSince1970
        store.set(last, forKey: key("lastWins"))
        if last.count >= 10 { earn(.quick) }

        if searched >= 600 { earn(.stubborn) }
        if all("left").contains(level) && !Achievements.wonByLeaving.contains(id) { earn(.rematch) }
        keep(all("opened").subtracting([level]), "opened")
        keep(all("left").subtracting([level]), "left")
    }

    // MARK: What happens in the workshop

    /// One's own level is won. One of the templates, untouched, is not one's own yet.
    func wonOwn(_ item: Shelf.Item) {
        guard !item.isReceived, !item.isChain, let recipe = item.recipes.first, !(Templates.all.map(\.recipe) + Samples.all).contains(where: { $0.things == recipe.things && $0.rules == recipe.rules }) else { return }
        earn(.homeMade)
        add(item.id.uuidString, to: "made")
        if !recipe.things.contains(where: { $0.kind == .bar }) { earn(.noBar) }
        if recipe.sensors.count >= 3 { earn(.scientist) }
    }

    /// Tried one's own level without winning it.
    func lostOwn() {
        store.set(store.integer(forKey: key("traps")) + 1, forKey: key("traps"))
        if store.integer(forKey: key("traps")) >= 10 { earn(.ownTrap) }
    }

    /// A level that came by a code is won, alone or in its chain.
    func wonReceived(_ code: String, _ rank: Int) { add("\(code) \(rank)", to: "received") }

    func finishedChain(of count: Int) { if count >= 3 { earn(.chainReaction) } }
    func shared(_ item: Shelf.Item) { earn(item.isChain ? .oneAfterAnother : .yourTurn) }
    func received(_ item: Shelf.Item) { earn(item.isChain ? .parcel : .mail) }

    /// How many steps of an achievement are done.
    func steps(_ achievement: Achievement) -> Int {
        let done: Int
        switch achievement {
        case .firstDrop, .handful, .rising, .quarter, .half: done = progress.won.count
        case .outfits: done = all("looks").count
        case .mistakes: done = store.integer(forKey: key("mistakes"))
        case .forFun: done = all("replayed").count
        case .foreman: done = all("made").count
        case .audience: done = all("received").count
        case .goodCompany: done = progress.isCodeUsed ? 1 : 0
        // Once earned, it stays so whatever levels come later
        case .brim: done = all("earned").contains(achievement.rawValue) || progress.isFull() ? 1 : 0
        default: done = all("earned").contains(achievement.rawValue) ? 1 : 0
        }
        return min(done, achievement.steps)
    }

    // MARK: Game Center

    var isOn: Bool { store.bool(forKey: key("on")) }

    /// Asks Apple, then the player if need be; without a yes from both, it stays off.
    func turnOn(from screen: UIViewController, _ answer: @escaping (Bool) -> Void) {
        offered()
        centre.connect(asking: screen) { [self] connected in
            if connected {
                store.set(true, forKey: key("on"))
                sent = [:]
                sentTime = nil
                sentClimb = nil
                send()
            }
            answer(connected)
        }
    }

    /// Whether to propose it: once, to who has achieved something and never chose, on or off.
    var isToOffer: Bool { !progress.won.isEmpty && store.object(forKey: key("on")) == nil && !store.bool(forKey: key("offered")) }

    func offered() { store.set(true, forKey: key("offered")) }

    func turnOff() { store.set(false, forKey: key("on")) }

    /// Sends what is due and was not yet. What does not get through is tried again on the next screen.
    func send() {
        guard isOn else { return }
        centre.connect(asking: nil) { [self] connected in
            guard connected, isOn else { return }
            if let time = rankedTime(), time != sentTime {
                centre.rank(time) { [self] given in if given { sentTime = time } }
            }
            if let climb = rankedClimb(), climb != sentClimb {
                centre.rank(climb: climb) { [self] given in if given { sentClimb = climb } }
            }
            let due = Achievement.allCases.map { ($0, steps($0)) }.filter { $0.1 > sent[$0.0] ?? 0 }
            guard !due.isEmpty else { return }
            let shares = Dictionary(uniqueKeysWithValues: due.map { ($0.0.id, Double($0.1) / Double($0.0.steps) * 100) })
            centre.give(shares) { [self] given in
                if given && shares.values.contains(100) { Sounds.shared.play(.achievement) }
                if given { for (achievement, steps) in due { sent[achievement] = max(steps, sent[achievement] ?? 0) } }
            }
        }
    }

    /// Shows the list of Apple, or answers that it cannot be had.
    func list(from screen: UIViewController, _ answer: @escaping (Bool) -> Void) {
        centre.connect(asking: screen) { [self] connected in
            if connected { centre.list() }
            answer(connected)
        }
    }

    /// Shows the best times, for which it is turned on if it was not.
    func ranking(from screen: UIViewController, ofClimbs: Bool = false, _ answer: @escaping (Bool) -> Void) {
        let open = { [self] (connected: Bool) in
            if connected { ofClimbs ? centre.rankingOfClimbs() : centre.ranking() }
            answer(connected)
        }
        if isOn { centre.connect(asking: screen, open) } else { turnOn(from: screen, open) }
    }

    // MARK: What is kept

    private func key(_ name: String) -> String { "achievements.\(name)" }
    private func all(_ name: String) -> Set<String> { Set(store.stringArray(forKey: key(name)) ?? []) }
    private func keep(_ values: Set<String>, _ name: String) { store.set(values.sorted(), forKey: key(name)) }
    private func add(_ value: String, to name: String) { keep(all(name).union([value]), name) }
}

/// Where achievements are sent to. Every answer comes on the main queue.
protocol GameCentre: AnyObject {
    /// Only shows something to the player over the screen given, if any.
    func connect(asking screen: UIViewController?, _ answer: @escaping (Bool) -> Void)
    /// How far each achievement is, from 0 to 100, by its identifier.
    func give(_ shares: [String: Double], _ answer: @escaping (Bool) -> Void)
    func list()
    /// The best time of the run, in seconds.
    func rank(_ time: TimeInterval, _ answer: @escaping (Bool) -> Void)
    func ranking()
    /// The best climb of the HARDCORE mode, and where those of others are.
    func rank(climb: Int, _ answer: @escaping (Bool) -> Void)
    func rankingOfClimbs()
}

/// Nothing, where there is no such ranking.
extension GameCentre {
    func rank(climb: Int, _ answer: @escaping (Bool) -> Void) { answer(false) }
    func rankingOfClimbs() {}
}

/// The only door to GameKit, which starts at the first connection: only a player who turned it on ever makes one.
final class AppleGameCentre: GameCentre {
    private var hasStarted = false
    private weak var screen: UIViewController?
    private var waiting: [(Bool) -> Void] = []
    /// The sign-in of Apple, kept when it came while nobody was asking.
    private var door: UIViewController?

    func connect(asking screen: UIViewController?, _ answer: @escaping (Bool) -> Void) {
        if GKLocalPlayer.local.isAuthenticated { answer(true); return }
        // Refused before: only Apple can ask again, when it wants to
        if hasStarted && door == nil && waiting.isEmpty { answer(false); return }
        waiting.append(answer)
        self.screen = screen ?? self.screen
        if screen != nil { giveUpLater() }
        if let door, let screen {
            self.door = nil
            screen.present(door, animated: true)
        } else if !hasStarted {
            hasStarted = true
            GKLocalPlayer.local.authenticateHandler = { [weak self] door, _ in self?.answered(door) }
        } else if door != nil {
            finish(false)
        }
    }

    private var turn = 0

    /// Apple may take its time, or never answer: the player is told rather than left waiting. A sign-in that comes
    /// afterwards is kept for the next time they ask.
    private func giveUpLater() {
        turn += 1
        let now = turn
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            guard let self, self.turn == now, self.screen?.presentedViewController == nil else { return }
            self.finish(false)
        }
    }

    /// Called by Apple now, then again whenever the player signs in or out.
    private func answered(_ door: UIViewController?) {
        guard let door else { finish(GKLocalPlayer.local.isAuthenticated); return }
        if let screen {
            screen.present(door, animated: true)
        } else {
            self.door = door
            finish(false)
        }
    }

    private func finish(_ connected: Bool) {
        let answers = waiting
        waiting = []
        turn += 1
        screen = nil
        answers.forEach { $0(connected) }
    }

    func give(_ shares: [String: Double], _ answer: @escaping (Bool) -> Void) {
        let reports = shares.map { id, share -> GKAchievement in
            let report = GKAchievement(identifier: id)
            report.percentComplete = share
            report.showsCompletionBanner = true
            return report
        }
        GKAchievement.report(reports) { error in DispatchQueue.main.async { answer(error == nil) } }
    }

    private static let speedrun = "com.bastlast.progressbar.speedrun"

    /// Told in hundredths, as the ranking is set.
    func rank(_ time: TimeInterval, _ answer: @escaping (Bool) -> Void) {
        GKLeaderboard.submitScore(Int(time * 100), context: 0, player: GKLocalPlayer.local, leaderboardIDs: [AppleGameCentre.speedrun]) { error in
            DispatchQueue.main.async { answer(error == nil) }
        }
    }

    func ranking() { GKAccessPoint.shared.trigger(state: .leaderboards) {} }

    func rank(climb: Int, _ answer: @escaping (Bool) -> Void) {
        guard !Hardcore.ranking.isEmpty else { answer(false); return }
        GKLeaderboard.submitScore(climb, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [Hardcore.ranking]) { error in
            DispatchQueue.main.async { answer(error == nil) }
        }
    }

    func rankingOfClimbs() {
        if #available(iOS 18, *) {
            GKAccessPoint.shared.trigger(leaderboardID: Hardcore.ranking, playerScope: .global, timeScope: .allTime) {}
        } else {
            ranking()
        }
    }

    func list() { GKAccessPoint.shared.trigger(state: .achievements) {} }
}
