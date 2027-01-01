import XCTest
@testable import ProgressBar

final class AchievementTests: XCTestCase {
    private final class FakeCentre: GameCentre {
        var accepts = true, connections = 0, given: [[String: Double]] = [], lists = 0
        func connect(asking screen: UIViewController?, _ answer: @escaping (Bool) -> Void) { connections += 1; answer(accepts) }
        func give(_ shares: [String: Double], _ answer: @escaping (Bool) -> Void) { given.append(shares); answer(true) }
        func list() { lists += 1 }
        var times: [TimeInterval] = [], rankings = 0
        func rank(_ time: TimeInterval, _ answer: @escaping (Bool) -> Void) { times.append(time); answer(true) }
        func ranking() { rankings += 1 }
    }

    private var store: UserDefaults!
    private var progress: Progress!
    private var centre: FakeCentre!
    private var shown: UIWindow?
    private var achievements: Achievements!

    override func setUp() {
        UserDefaults().removePersistentDomain(forName: "achievements")
        store = UserDefaults(suiteName: "achievements")
        centre = FakeCentre()
        start()
    }

    private func start(missing: Set<Int> = []) {
        progress = Progress(store: store, playable: { !missing.contains($0) })
        achievements = Achievements(store: store, progress: progress, centre: centre)
    }

    private func win(_ id: Int, hinted: Bool = false, searched: Double = 3, at time: Double = 0) {
        achievements.open(id)
        achievements.win(id, hinted: hinted, searched: searched, now: Date(timeIntervalSince1970: 1e9 + time))
        progress.win(id)
    }

    private func has(_ achievement: Achievement) -> Bool { achievements.steps(achievement) == achievement.steps }

    // MARK: The workshop

    private func own(_ how: (inout Recipe) -> Void = { $0.colour = 3; $0.rules[0].then[0].amount = 50 }) -> Shelf.Item {
        var recipe = Recipe.first()
        how(&recipe)
        return Shelf.Item([recipe])
    }

    func testMakingLevels() {
        // A template as it came, whatever its colour, is nobody's work
        for template in Templates.all { achievements.wonOwn(Shelf.Item([template.recipe])) }
        achievements.wonOwn(own { $0.colour = 6 })
        XCTAssertFalse(has(.homeMade))
        let item = own()
        for _ in 0..<5 { achievements.wonOwn(item) }
        XCTAssertTrue(has(.homeMade))
        XCTAssertEqual(achievements.steps(.foreman), 1)
        XCTAssertFalse(has(.noBar))
        for _ in 0..<4 { achievements.wonOwn(own()) }
        XCTAssertTrue(has(.foreman))
    }

    func testALevelWithoutABarAndOneFullOfSensors() {
        achievements.wonOwn(own { $0.remove(1); $0.rules = [Rule(when: When(kind: .shake), then: [Step(kind: .win)]), Rule(when: When(kind: .knock), then: [Step(kind: .buzz)])] })
        XCTAssertTrue(has(.noBar))
        // Two movements are felt by one sensor
        XCTAssertFalse(has(.scientist))
        achievements.wonOwn(own { $0.rules += [.shake, .plugged, .volumeUp].map { Rule(when: When(kind: $0), then: [Step(kind: .buzz)]) } })
        XCTAssertTrue(has(.scientist))
    }

    func testBeingCaughtInOnesOwnTrap() {
        for _ in 0..<9 { achievements.lostOwn() }
        XCTAssertFalse(has(.ownTrap))
        achievements.lostOwn()
        XCTAssertTrue(has(.ownTrap))
    }

    func testGivingAndReceiving() {
        let one = own(), chain = Shelf.Item([.first(), .first(), .first()], isChain: true)
        achievements.shared(one)
        XCTAssertTrue(has(.yourTurn))
        XCTAssertFalse(has(.oneAfterAnother))
        achievements.shared(chain)
        XCTAssertTrue(has(.oneAfterAnother))
        achievements.received(one)
        XCTAssertTrue(has(.mail))
        XCTAssertFalse(has(.parcel))
        achievements.received(chain)
        XCTAssertTrue(has(.parcel))
        achievements.finishedChain(of: 2)
        XCTAssertFalse(has(.chainReaction))
        achievements.finishedChain(of: 3)
        XCTAssertTrue(has(.chainReaction))
        // The same one over and over is one
        for _ in 0..<12 { achievements.wonReceived("K7QM2X", 0) }
        XCTAssertEqual(achievements.steps(.audience), 1)
        for rank in 1...9 { achievements.wonReceived("AAAAAA", rank) }
        XCTAssertTrue(has(.audience))
    }

    /// Played for real, from the workshop, the example that came with the game being nobody's.
    func testThePlaysOfTheWorkshopAreCounted() {
        func instant() -> Recipe { var recipe = Recipe(); recipe.rules = [Rule(when: When(kind: .start), then: [Step(kind: .win)])]; return recipe }
        let screen = show(nil), game = screen.game, file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), shelf = Shelf(file)
        defer { try? FileManager.default.removeItem(at: file) }
        func play(_ item: Shelf.Item) {
            shelf.save(item)
            Workshop.play(item, from: game.screen, on: shelf) { game.show(Workshop(game)) }
            (game.sensors as? FakeSensors)?.stopMotion()
            for _ in 0..<600 where game.screen is MadeLevel { game.screen.advance(1 / 60) }
        }
        play(Shelf.Item([instant()], isReceived: true))
        XCTAssertEqual(achievements.steps(.audience), 0)
        var chain = Shelf.Item([instant(), instant(), instant()], isChain: true, isReceived: true)
        chain.code = "K7QM2X"
        play(chain)
        XCTAssertEqual(achievements.steps(.audience), 3)
        XCTAssertTrue(has(.chainReaction))
        XCTAssertFalse(has(.homeMade))
        play(Shelf.Item([instant()]))
        XCTAssertTrue(has(.homeMade))
    }

    func testNothingIsAskedOfAppleUntilTurnedOn() {
        win(1)
        achievements.send()
        XCTAssertEqual(centre.connections, 0)
        XCTAssertTrue(centre.given.isEmpty)
    }

    private func show(_ place: Int?) -> Screen {
        let window = GameWindow(frame: CGRect(x: 0, y: 0, width: 667, height: 375)), sensors = FakeSensors()
        let game = Game(progress: progress, sensors: sensors, achievements: achievements)
        window.rootViewController = game
        window.isHidden = false
        shown = window
        if let place { game.play(Levels.order[place - 1]) } else { game.menu() }
        sensors.stopMotion()
        for _ in 0..<120 { game.screen.advance(1.0 / 60) }
        return game.screen
    }

    /// Not on the next screen: the cat has just rolled over.
    func testThePurrIsSentAtOnce() {
        achievements.turnOn(from: UIViewController()) { _ in }
        let level = show(Levels.order.firstIndex(of: 97)! + 1) as! SleepingCat, cat = CGPoint(x: level.W / 2, y: level.H - 138)
        let before = centre.given.count
        level.down(cat)
        for _ in 0..<(60 * 4) { level.advance(1.0 / 60) }
        XCTAssertEqual(centre.given.dropFirst(before).map { $0[Achievement.purr.id] }, [100])
    }

    private func press(_ name: String, on screen: Screen) {
        func search(_ view: UIView) -> UIView? { view.accessibilityIdentifier == name ? view : view.subviews.lazy.compactMap(search).first }
        (search(screen) as! Key).onPress!()
    }

    func testTheBestTimeIsRankedOnceGameCentreIsOn() {
        achievements.rankedTime = { 600 }
        achievements.send()
        XCTAssertEqual(centre.times, [], "nothing before a yes")
        achievements.ranking(from: UIViewController()) { XCTAssertTrue($0) }
        XCTAssertEqual(centre.rankings, 1)
        XCTAssertEqual(centre.times, [600])
        achievements.send()
        XCTAssertEqual(centre.times, [600], "the same time only once")
    }

    func testTheLevelsADeviceCannotPlayCountAsPassedOver() {
        let run = Run(store: store, progress: Progress(store: store, playable: { $0 != 23 }))
        store.set(600.0, forKey: "run.record")
        store.set(Levels.order.count - 1, forKey: "run.recordLevels")
        XCTAssertEqual(run.rankedTime, 600 + Run.penalty)
    }

    func testGameCentreIsOfferedOnceAndNothingStartsBeforeAYes() {
        XCTAssertNil(show(1).question)
        XCTAssertNil(show(2).question, "nothing achieved yet")
        win(1)
        XCTAssertNil(show(1).question)
        XCTAssertNil(show(6).question)
        XCTAssertNil(show(nil).question, "asked in the next level instead")
        let level = show(2)
        XCTAssertNotNil(level.question)
        XCTAssertEqual(centre.connections, 0)
        press("offer_no", on: level)
        XCTAssertNil(level.question)
        win(2)
        achievements.send()
        XCTAssertNil(show(3).question)
        XCTAssertNil(show(nil).question)
        XCTAssertFalse(achievements.isOn)
        XCTAssertEqual(centre.connections, 0)
    }

    func testAYesTurnsItOnAndSendsWhatIsDue() {
        win(1)
        press("offer_yes", on: show(2))
        XCTAssertTrue(achievements.isOn)
        XCTAssertEqual(centre.given.first?["com.bastlast.progressbar.first_drop"], 100)
        achievements.turnOff()
        XCTAssertNil(show(3).question)
    }

    /// Whoever is further is asked in the menu, unless they already chose.
    func testTheOfferInTheMenu() {
        Levels.order.prefix(5).forEach { win($0) }
        XCTAssertNil(show(6).question)
        XCTAssertNotNil(show(nil).question)
        XCTAssertNil(show(nil).question)
        setUp()
        Levels.order.prefix(5).forEach { win($0) }
        achievements.turnOff()
        XCTAssertNil(show(nil).question)
    }

    func testAllThatIsDueIsSentOnceTurnedOnAndNothingTwice() {
        win(1)
        win(2)
        achievements.turnOn(from: UIViewController()) { XCTAssertTrue($0) }
        XCTAssertEqual(centre.given.count, 1)
        XCTAssertEqual(centre.given[0]["com.bastlast.progressbar.first_drop"], 100)
        XCTAssertEqual(centre.given[0]["com.bastlast.progressbar.a_handful"], 40)
        achievements.send()
        XCTAssertEqual(centre.given.count, 1)
        win(3)
        achievements.send()
        XCTAssertEqual(centre.given[1]["com.bastlast.progressbar.a_handful"], 60)
        XCTAssertNil(centre.given[1]["com.bastlast.progressbar.first_drop"])
        achievements.turnOff()
        win(4)
        achievements.send()
        XCTAssertEqual(centre.given.count, 2)
    }

    func testARefusalLeavesItOff() {
        centre.accepts = false
        achievements.turnOn(from: UIViewController()) { XCTAssertFalse($0) }
        XCTAssertFalse(achievements.isOn)
    }

    func testARowWithoutAClue() {
        let order = Levels.order
        for (index, id) in order.prefix(9).enumerated() { win(id, at: Double(index) * 100) }
        XCTAssertFalse(has(.noNet))
        XCTAssertFalse(has(.quick))
        achievements.readHint()
        XCTAssertTrue(has(.nudge))
        for (index, id) in order.dropFirst(9).prefix(10).enumerated() { win(id, at: 5000 + Double(index) * 100) }
        XCTAssertTrue(has(.noNet))
        XCTAssertFalse(has(.highWire))
        XCTAssertFalse(has(.quick))
        for (index, id) in order.dropFirst(19).prefix(15).enumerated() { win(id, at: 9000 + Double(index) * 50) }
        XCTAssertTrue(has(.highWire))
        XCTAssertTrue(has(.quick))
        XCTAssertTrue(has(.quarter))
    }

    func testARematchIsALevelLeftThenWon() {
        win(1)
        XCTAssertFalse(has(.rematch))
        achievements.open(29)
        win(29)
        XCTAssertFalse(has(.rematch))
        achievements.open(2)
        win(2, searched: 700)
        XCTAssertTrue(has(.rematch))
        XCTAssertTrue(has(.stubborn))
        XCTAssertEqual(achievements.steps(.forFun), 0)
        win(2)
        XCTAssertEqual(achievements.steps(.forFun), 1)
    }

    func testFullOnlyOfWhatThePhoneCanPlayAndForGood() {
        start(missing: [23])
        for id in Levels.order where id != 23 { XCTAssertFalse(has(.brim)); win(id) }
        XCTAssertTrue(has(.brim))
        start()
        XCTAssertTrue(has(.brim))
    }

    func testTheLooksAndTheCode() {
        for look in Look.allCases { progress.look = look; win(1) }
        XCTAssertTrue(has(.outfits))
        XCTAssertFalse(has(.goodCompany))
        _ = progress.enter(code: Progress.code)
        XCTAssertTrue(has(.goodCompany))
    }
}
