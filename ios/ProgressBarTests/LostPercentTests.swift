import XCTest
@testable import ProgressBar

/// The last percent of 99, which hides in level 1: the whole way there and back, and in each mode.
extension SolveTests {
    /// The bar fills, then its last percent runs away.
    func letItFlee() {
        let level = level as! NinetyNine
        wait(12) { _ in self.hold }
        XCTAssertEqual(level.phase, .gone)
        XCTAssertEqual(Int(level.filled), 99)
    }

    /// By the list of levels, as anyone goes there.
    func fetchItInLevelOne() {
        game.menu()
        game.show(LevelChoice(game))
        let tile = find("level1", in: game.screen) as! UIControl
        XCTAssertTrue(tile.isEnabled)
        tile.sendActions(for: .touchUpInside)
        sensors.stopMotion()
        XCTAssertEqual(level.id, 1)
        wait(0.6)
        XCTAssertNotNil((level as! OneButton).guest)
        touchTheGuest()
        wait(0.2)
        XCTAssertEqual(level.id, 1, "it is surprised first")
        wait(1.2)
        sensors.stopMotion()
        XCTAssertEqual(level.id, 99, "and goes back by itself")
        wait(6)
    }

    /// Not right on it: it is small.
    private func touchTheGuest() { tap(at(level.W / 2 + level.barWidth / 2 - 60, level.barY - 50)) }

    private func find(_ name: String, in view: UIView) -> UIView? {
        view.accessibilityIdentifier == name ? view : view.subviews.lazy.compactMap { self.find(name, in: $0) }.first
    }

    /// The same save, and nothing else: as when the game was killed.
    private func killTheGame() {
        let store = game.progress.store, progress = Progress(store: store)
        game = Game(progress: progress, sensors: sensors, achievements: Achievements(store: store, progress: progress))
        window.rootViewController = game
        game.view.frame = window.bounds
        game.view.layoutIfNeeded()
    }

    func testLevelOneIsAsAlwaysWithoutIt() {
        open(1)
        wait(0.5)
        XCTAssertNil((level as! OneButton).guest)
        touchTheGuest()
        wait(2)
        XCTAssertEqual(level.id, 1)
        game.progress.lostPercent = .fled
        game.play(1, mode: .practice)
        XCTAssertNil((level as! OneButton).guest, "not in the HARDCORE mode")
    }

    /// It sits at the end of the bar, which cannot be full as long as it is there.
    func testLevelOneIsNotWonWithTheLostPercentInTheWay() {
        open(99)
        letItFlee()
        game.play(1)
        wait(0.5)
        XCTAssertEqual(level.hint(1), "lost_hint_1")
        for _ in 0..<9 { press("key"); wait(0.3) }
        XCTAssertFalse(isWon)
        XCTAssertEqual(level.filled, (level as! OneButton).guest!.stop, accuracy: 0.1)
        XCTAssertEqual(game.progress.lostPercent, .fled)
        game.show(Menu(game))
        fetchItInLevelOne()
        XCTAssertTrue(isWon)
        game.play(1)
        XCTAssertEqual(level.hint(1), "hint_1_1")
    }

    func testTheLostPercentIsFetchedInLevelOne() {
        open(99)
        letItFlee()
        fetchItInLevelOne()
        XCTAssertTrue(isWon)
        XCTAssertEqual(game.progress.lostPercent, .home)
        // All is as new
        game.play(1)
        XCTAssertNil((level as! OneButton).guest)
        game.play(99)
        XCTAssertEqual((level as! NinetyNine).phase, .filling)
    }

    func testTheLostPercentOutlivesTheGame() {
        open(99)
        letItFlee()
        killTheGame()
        game.play(99)
        sensors.stopMotion()
        XCTAssertEqual((level as! NinetyNine).phase, .gone, "not the whole story again")
        XCTAssertEqual(Int(level.filled), 99)
        wait(3)
        XCTAssertFalse(isWon, "coming back is not enough")
        killTheGame()
        game.play(1)
        sensors.stopMotion()
        wait(0.5)
        touchTheGuest()
        wait(0.1)
        // Killed as it was caught: it is on its way
        killTheGame()
        game.play(1)
        XCTAssertNil((level as! OneButton).guest)
        game.play(99)
        sensors.stopMotion()
        XCTAssertEqual((level as! NinetyNine).phase, .returning)
        wait(5)
        XCTAssertTrue(isWon)
        XCTAssertEqual(game.progress.lostPercent, .home)
    }


    /// Leaving 99, or level 1 with it, is no defeat to come back from.
    func testFetchingItIsNoDefeat() {
        open(99)
        letItFlee()
        fetchItInLevelOne()
        XCTAssertEqual(game.achievements.steps(.rematch), 0)
        game.play(1)
        sensors.stopMotion()
        for _ in 0..<5 { (find("key") as! Key).onPress?(); level.advance(1 / 60) }
        XCTAssertTrue(level.isWon)
        XCTAssertEqual(game.achievements.steps(.rematch), 0)
    }

    private func openInARun() {
        open(1)
        game.progress.store.set(Levels.order.map(String.init).joined(separator: ","), forKey: "done")
        game.progress.lostPercent = .fled
        _ = game.run.start()
        XCTAssertEqual(game.progress.lostPercent, .home, "nobody is left behind by a new run")
        game.playRun()
        XCTAssertNil((level as! OneButton).guest)
        game.progress.store.set(99, forKey: "run.next")
        game.playRun()
        sensors.stopMotion()
        XCTAssertTrue(level.inRun)
    }

    private func pass(_ seconds: Double, until isSo: () -> Bool = { false }) -> Double {
        var time = 0.0
        while time < seconds, !isSo() { game.screen.advance(1 / 60); time += 1 / 60 }
        return time
    }

    func testTheDoorOpensInARun() {
        openInARun()
        let level = level as! NinetyNine
        XCTAssertTrue(level.isAjar)
        let start = game.run.elapsed
        _ = pass(8) { level.phase == .gone }
        tap(level.lostAt)
        XCTAssertEqual(level.phase, .gone, "the door first")
        tap(level.doorAt)
        _ = pass(2) { level.isRoomOpen }
        tap(level.lostAt)
        XCTAssertEqual(level.phase, .caught, "no guard here")
        _ = pass(8) { level.isWon }
        XCTAssertTrue(level.isWon)
        XCTAssertLessThan(game.run.elapsed - start, 9, "told quickly")
        XCTAssertEqual(game.run.next, 100)
        XCTAssertEqual(game.progress.lostPercent, .home, "nothing of it is written down")
    }

    /// Opens the door of the hard version.
    private func enterHard(_ size: CGSize = CGSize(width: 667, height: 375)) -> NinetyNine {
        openHard(99, size: size)
        let level = level as! NinetyNine
        _ = pass(12) { level.phase == .gone }
        XCTAssertEqual(falls, 0)
        tap(level.doorAt)
        _ = pass(2) { level.isRoomOpen }
        XCTAssertTrue(level.isLooking, "it is on its guard first")
        return level
    }

    func testItIsCaughtBehindItsBack() {
        for _ in 0..<12 {
            let level = enterHard()
            _ = pass(6) { !level.isLooking }
            _ = pass(.random(in: 0.1...1.2))
            tap(level.lostAt)
            XCTAssertEqual(level.phase, .caught)
            XCTAssertFalse(level.hasFuse, "nothing can go wrong any more")
            _ = pass(6) { level.isWon }
            XCTAssertTrue(level.isWon)
            XCTAssertEqual(falls, 0)
            XCTAssertEqual(game.progress.lostPercent, .home)
        }
    }

    func testTouchedTooSoonItIsAFall() {
        var level = enterHard()
        _ = pass(0.3)
        tap(level.lostAt)
        XCTAssertTrue(level.isFallen)
        XCTAssertEqual(falls, 1)
        // The next try starts at the door
        _ = pass(Hardcore.rest + 0.2)
        XCTAssertFalse(self.level === level)
        level = self.level as! NinetyNine
        XCTAssertEqual(level.phase, .gone)
        // A finger already on its way as it turns round is forgiven; a little later, no more
        for (late, isForgiven) in [(0.1, true), (0.25, false)] {
            let level = enterHard()
            _ = pass(6) { !level.isLooking }
            _ = pass(6) { level.isLooking }
            _ = pass(late)
            tap(level.lostAt)
            XCTAssertEqual(level.isFallen, !isForgiven, "\(late) s late")
        }
    }

    /// Nothing is written down there, and a new climb starts from nothing.
    func testNobodyIsLeftBehindByAClimb() {
        openHard(99)
        _ = pass(12) { (self.level as! NinetyNine).phase == .gone }
        XCTAssertEqual(game.hard.progress.lostPercent, .home)
        _ = game.hard.start()
        game.climb()
        XCTAssertNil((level as! OneButton).guest)
        XCTAssertEqual(level.mode, .climb)
    }
}
