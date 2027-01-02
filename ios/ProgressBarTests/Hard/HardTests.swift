import XCTest
@testable import ProgressBar

/// The climb of the HARDCORE mode, its screens, and that nothing of it reaches the game itself.
final class HardTests: XCTestCase {
    private final class FakeCentre: GameCentre {
        var climbs: [Int] = [], opened = 0, times = 0
        func connect(asking screen: UIViewController?, _ answer: @escaping (Bool) -> Void) { answer(true) }
        func give(_ shares: [String: Double], _ answer: @escaping (Bool) -> Void) { answer(true) }
        func list() {}
        func rank(_ time: TimeInterval, _ answer: @escaping (Bool) -> Void) { times += 1; answer(true) }
        func ranking() {}
        func rank(climb: Int, _ answer: @escaping (Bool) -> Void) { climbs.append(climb); answer(true) }
        func rankingOfClimbs() { opened += 1 }
    }

    private var store: UserDefaults!, own: UserDefaults!
    private var window: GameWindow!
    private var game: Game!
    private var centre: FakeCentre!

    override func setUp() {
        for suite in ["climb.base", "climb.own"] { UserDefaults().removePersistentDomain(forName: suite) }
        store = UserDefaults(suiteName: "climb.base")
        own = UserDefaults(suiteName: "climb.own")
        store.set(Levels.order.map(String.init).joined(separator: ","), forKey: "done")
        store.set(true, forKey: "achievements.offered")
        start()
    }

    private func start(missing: Set<Int> = []) {
        centre = FakeCentre()
        let progress = Progress(store: store, playable: { !missing.contains($0) })
        game = Game(progress: progress, sensors: FakeSensors(), achievements: Achievements(store: store, progress: progress, centre: centre), hard: Hard(store: own, base: progress))
        window = GameWindow(frame: CGRect(x: 0, y: 0, width: 667, height: 375))
        window.rootViewController = game
        window.isHidden = false
        game.view.frame = window.bounds
        game.view.layoutIfNeeded()
    }

    private func find(_ name: String, in view: UIView? = nil) -> UIView? {
        let view = view ?? game.screen!
        return view.accessibilityIdentifier == name ? view : view.subviews.lazy.compactMap { self.find(name, in: $0) }.first
    }

    private func press(_ name: String) {
        let control = find(name) as! UIControl
        if let key = control as? Key { key.onPress?() } else { control.sendActions(for: .touchUpInside) }
    }

    private var level: Level { game.screen as! Level }
    private func pass(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { game.screen.advance(1.0 / 60) } }
    private func reads(_ name: String) -> String { (find(name) as! Text).text ?? "" }

    private func climb(to id: Int) {
        _ = game.hard.start()
        own.set(id, forKey: "climb.next")
        game.climb()
    }

    func testFromTheMenuToTheFirstLevel() {
        game.menu()
        XCTAssertNotNil(find("levels"))
        press("hardcore")
        XCTAssertTrue(game.screen is Menu)
        XCTAssertNil(find("levels"), "the same menu, turned to the other mode")
        XCTAssertFalse((find("restart") as! Key).isEnabled, "nothing to start again")
        press("play")
        XCTAssertEqual(level.id, 1)
        XCTAssertEqual(level.mode, .climb)
        XCTAssertEqual(level.paint.fill, Hardcore.paint(1, .colour).fill)
    }

    func testTheMenuRemembersItsMode() {
        climb(to: 4)
        game.hard.isOn = true
        game.menu()
        press("restart")
        XCTAssertEqual(game.hard.next, 4, "asked first")
        press("stay")
        press("restart")
        press("sure")
        XCTAssertEqual(level.id, 1)
        XCTAssertEqual(level.mode, .climb)
        XCTAssertTrue(Hard(store: own, base: game.progress).isOn)
        game.menu()
        press("hardcore")
        XCTAssertNotNil(find("levels"))
        press("play")
        XCTAssertTrue(game.screen is TheEnd, "the game itself, all won here")
    }

    func testAFallStartsTheLevelAgainAndAWinGoesOn() {
        climb(to: 3)
        let first = level
        pass(1)
        first.fall()
        pass(Hardcore.rest + 0.1)
        XCTAssertFalse(level === first, "it starts again")
        XCTAssertEqual(game.hard.total, 0, "nothing counts so soon")
        pass(2)
        level.fall()
        XCTAssertEqual(game.hard.falls, [3: 1])
        pass(Hardcore.rest + 0.1)
        XCTAssertEqual(level.id, 3)
        pass(1)
        level.filled = 100
        XCTAssertTrue(level.isWon)
        level.fall()
        XCTAssertEqual(game.hard.total, 1, "a won level is won")
        pass(1)
        XCTAssertEqual(level.id, 4)
        XCTAssertEqual(game.hard.elapsed, 6.1, accuracy: 0.6)
        // The way back: the climb is kept
        let later = Hard(store: own, base: game.progress)
        game.hard.isOn = true
        game.menu()
        XCTAssertEqual(later.next, 4)
        XCTAssertEqual(later.total, 1)
        press("play")
        XCTAssertEqual(level.id, 4)
    }

    func testLeavingAfterATouchIsAFall() {
        climb(to: 5)
        pass(2)
        game.hard.isOn = true
        game.menu()
        XCTAssertEqual(game.hard.total, 0, "untouched, it can be left")
        press("play")
        pass(2)
        level.filled = 20
        pass(0.1)
        game.hard.isOn = true
        game.menu()
        XCTAssertEqual(game.hard.total, 1)
        // The game killed in the middle of a try
        press("play")
        pass(2)
        level.filled = 20
        pass(0.1)
        start()
        game.climb()
        XCTAssertEqual(game.hard.total, 2)
        XCTAssertEqual(level.id, 5)
        pass(0.5)
        XCTAssertEqual(Hard(store: own, base: game.progress).total, 2)
        // The phone turned off, then on again
        pass(2)
        level.filled = 20
        pass(0.1)
        level.leftAlone()
        XCTAssertEqual(game.hard.total, 3)
        level.cameBack()
        pass(Hardcore.rest + 0.1)
        XCTAssertEqual(game.hard.total, 3)
        XCTAssertEqual(level.time, 0, accuracy: 0.2)
    }

    func testAfterTenFallsTheLevelMayBeLeft() {
        climb(to: 3)
        for fall in 1...12 {
            pass(2)
            XCTAssertEqual(find("skip") != nil, fall > 10)
            level.fall()
            XCTAssertEqual(game.hard.total, min(10, fall), "never more than ten for a level")
            pass(Hardcore.rest + 0.1)
        }
        pass(1)
        press("skip")
        press("leave")
        XCTAssertEqual(level.id, 4)
        XCTAssertEqual(game.hard.total, 10)
        XCTAssertEqual(game.hard.passed, [3])
        XCTAssertTrue(game.hard.canPractise(3))
    }

    func testWhatIsNotAtHandCostsThree() {
        climb(to: 14)
        pass(16)
        press("skip")
        press("leave")
        XCTAssertEqual(game.hard.falls, [14: 3])
    }

    func testTheFuseOfALevelThatMayBeLeft() {
        climb(to: 99)
        XCTAssertEqual(level.whenLeft, .burns)
        pass(4)
        level.leftAlone()
        XCTAssertEqual(game.hard.total, 0)
        XCTAssertEqual(game.hard.left, 99)
        let burnt = game.hard.takeBurnt(99, whileAway: true, now: Date(timeIntervalSinceNow: 10))
        XCTAssertEqual(burnt, 2.5 + 10, accuracy: 0.3)
        XCTAssertNil(game.hard.left, "only once")
    }

    /// Killed each time it jams, as the level suggests, the game remembers how many times it did; a fall forgets it.
    func testTheJammedBarOutlivesTheGame() {
        func kill() { level.leftAlone(); start(); game.climb() }
        climb(to: 99)
        pass(4)
        XCTAssertEqual(reads("reading"), "99 %")
        XCTAssertEqual(own.integer(forKey: "jams"), 1, "on the disk: a killed game keeps nothing else")
        kill()
        pass(0.1)
        XCTAssertTrue((50...60).contains(level.filled), "it starts again from the middle: \(level.filled)")
        pass(4)
        XCTAssertEqual(reads("reading"), "99 %", "and jams once more")
        level.fall()
        pass(Hardcore.rest + 0.1)
        XCTAssertLessThan(level.filled, 30)
        pass(4)
        kill()
        pass(4)
        kill()
        pass(2)
        XCTAssertEqual(game.hard.next, 100)
        XCTAssertEqual(game.hard.total, 1)
    }

    func testTheEndKeepsTheBestClimb() {
        XCTAssertNil(game.hard.best)
        climb(to: 100)
        for id in [3, 3, 7] { game.hard.fall(id) }
        pass(1)
        level.filled = 100
        pass(4)
        XCTAssertTrue(game.screen is HardEnd)
        XCTAssertEqual(reads("hard_count"), "3")
        XCTAssertTrue(reads("hard_text").contains(text("hard_new_record")))
        XCTAssertEqual(game.hard.best?.falls, 3)
        let card = ShareCard(feat: .climb(time: 45 * 60, falls: [:], passed: [], total: 122), paint: game.screen.paint, look: .colour, levels: 100)
        XCTAssertEqual(card.picture().size, ShareCard.size)
        XCTAssertTrue(card.words.contains("45 min"), card.words)
        XCTAssertTrue(card.words.hasSuffix("https://progressbar.bastlast.com"))
        // Too short to be true: never sent
        XCTAssertNil(game.hard.ranked)
        // As many falls take the time into account; more never win
        climb(to: 100)
        for _ in 0..<4 { game.hard.fall(5) }
        pass(1)
        level.filled = 100
        pass(4)
        XCTAssertFalse(game.hard.isRecord)
        XCTAssertEqual(game.hard.best?.falls, 3)
        climb(to: 100)
        pass(1)
        level.filled = 100
        pass(4)
        XCTAssertEqual(reads("hard_count"), text("hard_none"))
    }

    func testWhatIsRanked() {
        XCTAssertEqual(Hardcore.score(falls: 12, time: 95 * 60), 12_095)
        XCTAssertEqual(Hardcore.score(falls: 0, time: 100_000 * 60), 999)
        store.set(true, forKey: "achievements.on")
        own.set(12, forKey: "best.falls")
        own.set(95.0 * 60, forKey: "best.time")
        own.set(100, forKey: "best.levels")
        game.achievements.send()
        game.achievements.send()
        XCTAssertEqual(centre.climbs, [12_095], "once")
        // Those a device cannot play are not for free
        start(missing: [23])
        own.set(99, forKey: "best.levels")
        XCTAssertEqual(game.hard.ranked, 15_095)
        XCTAssertEqual(centre.times, 0)
    }

    func testPracticeCountsForNothing() {
        game.show(LevelChoice(game, isPractice: true))
        press("level3")
        XCTAssertEqual(level.mode, .practice)
        pass(2)
        level.filled = 20
        level.fall()
        pass(Hardcore.rest + 0.1)
        XCTAssertEqual(level.mode, .practice)
        pass(1)
        level.filled = 100
        pass(1)
        XCTAssertTrue(game.screen is LevelChoice)
        XCTAssertEqual(game.hard.total, 0)
        XCTAssertNil(game.hard.next)
        XCTAssertTrue(game.hard.progress.won.isEmpty)
    }

    // MARK: The achievements

    private static let own: [Achievement] = [.ouch, .warmingUp, .whiteHot, .unbreakable, .notAScratch, .tenthRound, .masterstroke, .closeCall]
    private var earned: [Achievement] { HardTests.own.filter { game.achievements.steps($0) == 1 } }

    /// Wins the level of the climb, out of reach of the screen.
    private func win(_ count: Int = 1) { for _ in 0..<count { game.hard.win(game.hard.next!) } }

    func testTheFirstFallIsRewarded() {
        climb(to: 3)
        pass(1)
        level.fall()
        XCTAssertEqual(earned, [], "nothing counts so soon")
        pass(Hardcore.rest + 0.1)
        pass(2)
        level.fall()
        XCTAssertEqual(earned, [.ouch])
    }

    func testTenInARowWithoutAFall() {
        _ = game.hard.start()
        win(9)
        game.hard.fall(game.hard.next!)
        win(10)
        XCTAssertEqual(earned, [.ouch], "the level one fell on breaks the row")
        game.hard.passOver(game.hard.next!, isMissing: false)
        XCTAssertFalse(earned.contains(.notAScratch))
        win(9)
        XCTAssertFalse(earned.contains(.notAScratch), "so does one passed over")
        win()
        XCTAssertTrue(earned.contains(.notAScratch))
    }

    func testHigherAndHotter() {
        // A level this device cannot play, and one passed over, prevent nothing
        start(missing: [23])
        _ = game.hard.start()
        for _ in 0..<2 { game.hard.fall(1) }
        win(10)
        game.hard.passOver(game.hard.next!, isMissing: true)
        while Levels.order.firstIndex(of: game.hard.next!)! < 24 { win() }
        XCTAssertFalse(earned.contains(.warmingUp))
        win()
        XCTAssertTrue(earned.contains(.warmingUp))
        while Levels.order.firstIndex(of: game.hard.next!)! < 74 { win() }
        XCTAssertFalse(earned.contains(.whiteHot))
        win()
        XCTAssertTrue(earned.contains(.whiteHot))
        while game.hard.next != 100 { win() }
        XCTAssertFalse(earned.contains(.unbreakable))
        XCTAssertFalse(earned.contains(.masterstroke))
        win()
        XCTAssertTrue(earned.contains(.unbreakable))
        XCTAssertTrue(earned.contains(.masterstroke))
    }

    func testFiftyFallsAreNoMasterstroke() {
        _ = game.hard.start()
        for id in Levels.order.prefix(5) { for _ in 0..<10 { game.hard.fall(id) } }
        win(100)
        XCTAssertEqual(game.hard.total, 50)
        XCTAssertTrue(earned.contains(.unbreakable))
        XCTAssertFalse(earned.contains(.masterstroke))
    }

    func testTheTenthRound() {
        climb(to: 3)
        for _ in 0..<8 { game.hard.fall(3) }
        win()
        XCTAssertFalse(earned.contains(.tenthRound))
        for _ in 0..<9 { game.hard.fall(4) }
        game.hard.passOver(4, isMissing: false)
        XCTAssertFalse(earned.contains(.tenthRound), "passed over is not won")
        for _ in 0..<9 { game.hard.fall(19) }
        win()
        XCTAssertTrue(earned.contains(.tenthRound))
    }

    func testTheLastSparkAndNothingInPractice() {
        for mode in [Mode.practice, .climb] {
            for left in [2.0, 0.5] {
                if mode == .climb { climb(to: 36) } else { game.play(36, mode: .practice) }
                pass(Hardcore.grace + level.fuse - left)
                level.filled = 100
                XCTAssertTrue(level.isWon)
                XCTAssertEqual(earned.contains(.closeCall), mode == .climb && left == 0.5)
            }
        }
        game.play(3, mode: .practice)
        pass(2)
        level.fall()
        XCTAssertFalse(earned.contains(.ouch), "a fall for nothing")
    }

    /// All that is written down, apart from what the system adds to it.
    /// The achievements of the mode are kept with the others.
    private func saved(_ suite: String) -> NSDictionary {
        var all = UserDefaults().persistentDomain(forName: suite) ?? [:]
        all["achievements.earned"] = Set(all["achievements.earned"] as? [String] ?? []).subtracting(HardTests.own.map(\.rawValue)).sorted()
        return all as NSDictionary
    }

    /// Each level in one mode leaves the save of the other as it was, full as it is.
    func testNothingCrossesFromOneModeToTheOther() {
        for id in Levels.order { game.hard.progress.win(id) }
        own.set(3, forKey: "climb.next")
        own.set(true, forKey: "jammed")
        let hard = saved("climb.own")
        for id in Levels.order {
            game.play(id)
            XCTAssertFalse(level.isHard)
            level.fall()
            XCTAssertFalse(level.isEnded, "no fall in the game itself")
            pass(0.6)
            guard game.screen is Level else { continue }
            level.leftAlone()
            level.slept()
            level.cameBack()
            level.woke(after: 1)
        }
        game.menu()
        XCTAssertEqual(saved("climb.own"), hard)
        store.removeObject(forKey: "asleep")
        store.set(true, forKey: "jammed")
        let base = saved("climb.base")
        for id in Levels.order {
            climb(to: id)
            pass(2)
            guard game.screen is Level else { continue }
            level.fail()
            pass(Hardcore.rest + 0.1)
            level.filled = 100
            guard game.screen is Level else { continue }
            level.leftAlone()
            level.slept()
            pass(Hardcore.rest + 0.1)
        }
        game.hard.isOn = true
        game.menu()
        XCTAssertEqual(saved("climb.base"), base)
    }
}
