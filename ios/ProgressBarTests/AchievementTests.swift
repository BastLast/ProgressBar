import XCTest
@testable import ProgressBar

final class AchievementTests: XCTestCase {
    private final class FakeCentre: GameCentre {
        var accepts = true, connections = 0, given: [[String: Double]] = [], lists = 0
        func connect(asking screen: UIViewController?, _ answer: @escaping (Bool) -> Void) { connections += 1; answer(accepts) }
        func give(_ shares: [String: Double], _ answer: @escaping (Bool) -> Void) { given.append(shares); answer(true) }
        func list() { lists += 1 }
    }

    private var store: UserDefaults!
    private var progress: Progress!
    private var centre: FakeCentre!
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

    private func win(_ birth: Int, hinted: Bool = false, searched: Double = 3, at time: Double = 0) {
        achievements.open(birth)
        achievements.win(birth, hinted: hinted, searched: searched, now: Date(timeIntervalSince1970: 1e9 + time))
        progress.win(birth)
    }

    private func has(_ achievement: Achievement) -> Bool { achievements.steps(achievement) == achievement.steps }

    func testNothingIsAskedOfAppleUntilTurnedOn() {
        win(1)
        achievements.send()
        XCTAssertEqual(centre.connections, 0)
        XCTAssertTrue(centre.given.isEmpty)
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
        for (index, birth) in order.prefix(9).enumerated() { win(birth, at: Double(index) * 100) }
        XCTAssertFalse(has(.noNet))
        XCTAssertFalse(has(.quick))
        achievements.readHint()
        XCTAssertTrue(has(.nudge))
        for (index, birth) in order.dropFirst(9).prefix(10).enumerated() { win(birth, at: 5000 + Double(index) * 100) }
        XCTAssertTrue(has(.noNet))
        XCTAssertFalse(has(.highWire))
        XCTAssertFalse(has(.quick))
        for (index, birth) in order.dropFirst(19).prefix(15).enumerated() { win(birth, at: 9000 + Double(index) * 50) }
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
        for birth in Levels.order where birth != 23 { XCTAssertFalse(has(.brim)); win(birth) }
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
