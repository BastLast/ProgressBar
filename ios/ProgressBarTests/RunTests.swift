import XCTest
@testable import ProgressBar

/// The run against the clock, for who has finished the game.
final class RunTests: XCTestCase {
    private var store: UserDefaults!
    private var window: GameWindow!
    private var game: Game!

    override func setUp() {
        UserDefaults().removePersistentDomain(forName: "run")
        store = UserDefaults(suiteName: "run")
        store.set(Levels.order.map(String.init).joined(separator: ","), forKey: "done")
        store.set(true, forKey: "achievements.offered")
        let progress = Progress(store: store)
        game = Game(progress: progress, sensors: FakeSensors(), achievements: Achievements(store: store, progress: progress))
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

    private func press(_ name: String) { (find(name) as! Key).onPress?() }
    private func reads(_ name: String) -> String { (find(name) as! Text).text ?? "" }
    private var id: Int? { (game.screen as? Level)?.id }
    private func pass(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { game.screen.advance(1.0 / 60) } }

    private func passOver() {
        pass(16)
        (game.screen as! Level).help()
        (find("skip") as! UIControl).sendActions(for: .touchUpInside)
        press("leave")
    }

    /// As if the levels before this one were behind.
    private func startRun(at id: Int) {
        _ = game.run.start()
        store.set(id, forKey: "run.next")
        game.playRun()
    }

    func testItIsOnlyThereOnceTheGameIsFinished() {
        game.hard.isOn = false
        game.menu()
        XCTAssertNotNil(find("speedrun"))
        store.set("1,2", forKey: "done")
        game.menu()
        XCTAssertNil(find("speedrun"))
    }

    func testAWinLeadsToTheNextLevelWithoutPenalty() {
        game.show(Speedrun(game))
        press("start")
        XCTAssertEqual(id, 1)
        XCTAssertNotNil(find("clock"))
        pass(2)
        XCTAssertEqual(game.run.elapsed, 2, accuracy: 0.05)
        (game.screen as! Level).filled = 100
        pass(1)
        XCTAssertEqual(id, 2)
        XCTAssertNotNil(find("clock"))
        // The colour that covers the screen is not counted
        XCTAssertEqual(game.run.elapsed, 2.4, accuracy: 0.5)
        XCTAssertEqual(game.run.passed, 0)
    }

    func testPassingOverCostsTwoMinutes() {
        startRun(at: 1)
        passOver()
        XCTAssertEqual(id, 2)
        XCTAssertEqual(game.run.passed, 1)
        XCTAssertEqual(game.run.elapsed, 16 + Run.penalty, accuracy: 0.1)
    }

    func testTheClockWaitsForWhoLeaves() {
        startRun(at: 7)
        pass(3)
        game.menu()
        pass(1)
        XCTAssertEqual(Run(store: store, progress: game.progress).elapsed, 3, accuracy: 0.05)
        // The same level from the list is not part of the run
        game.play(7)
        XCTAssertNil(find("clock"))
        game.show(Speedrun(game))
        press("go_on")
        XCTAssertEqual(id, 7)
        XCTAssertNotNil(find("clock"))
    }

    func testTheEndTellsTheTimeAndKeepsTheRecord() {
        XCTAssertNil(game.run.record)
        startRun(at: 100)
        passOver()
        let time = Run.write(game.run.record!)
        XCTAssertEqual(reads("run_title"), time)
        XCTAssertTrue(reads("run_text").contains(text("run_new_record")))
        XCTAssertNil(find("go_on"))
        startRun(at: 100)
        pass(5)
        passOver()
        XCTAssertTrue(reads("run_text").contains(time))
        XCTAssertFalse(reads("run_text").contains(text("run_new_record")))
    }

    /// The last note, then one more before the next level is there.
    func testATouchAfterTheWinDoesNothing() {
        game.play(26)
        let level = game.screen as! Melody
        for _ in 0..<3 {
            while !level.isListening { pass(0.1) }
            for square in level.melody { press("square\(square)") }
        }
        XCTAssertTrue(level.isWon)
        for square in 0..<4 { (find("square\(square)") as! Key).sendActions(for: .touchUpInside) }
        pass(1)
        XCTAssertNotEqual(id, 26)
    }

    func testATimeIsWrittenAsOnAStopwatch() {
        XCTAssertEqual(Run.write(7.049), "0:07.0")
        XCTAssertEqual(Run.write(245.3), "4:05.3")
        XCTAssertEqual(Run.write(3845.399), "1:04:05.3")
    }

    /// Nobody may take minutes for seconds.
    func testTimesHaveTheirUnits() {
        let units = Set(Run.words(3847.9).filter(\.isLetter))
        XCTAssertTrue(Run.words(3847.9).contains("4 min"), Run.words(3847.9))
        XCTAssertTrue(units.isSuperset(of: ["h", "s"]))
        XCTAssertEqual(Hard.write(45 * 60), "45 min")
        XCTAssertEqual(Hard.write(20), "1 min")
    }
}
