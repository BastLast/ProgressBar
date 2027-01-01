import XCTest
@testable import ProgressBar

/// Foundation has a class of that name too.
typealias Progress = ProgressBar.Progress

final class ProgressTests: XCTestCase {
    private var store: UserDefaults!
    private let order = [1, 2, 37, 3]

    override func setUp() {
        UserDefaults().removePersistentDomain(forName: "tests")
        store = UserDefaults(suiteName: "tests")
    }

    private func progress(_ order: [Int]? = nil, missing: Set<Int> = []) -> Progress {
        Progress(store: store, order: order ?? self.order, playable: { !missing.contains($0) })
    }

    func testStartsOnTheFirstLevelWithOneToken() {
        let progress = progress()
        XCTAssertEqual(progress.current, 1)
        XCTAssertEqual(progress.tokens, 1)
        XCTAssertEqual(progress.share, 0)
        XCTAssertTrue(progress.isOpen(1))
        XCTAssertFalse(progress.isOpen(2))
    }

    func testWinningOpensTheNextOneAndIsKept() {
        progress().win(1)
        let later = progress()
        XCTAssertEqual(later.won, [1])
        XCTAssertEqual(later.current, 2)
        XCTAssertEqual(later.after(1), 2)
        XCTAssertEqual(later.share, 0.25)
    }

    func testTheSaveFollowsTheLevelsWhenTheyMove() {
        progress().win(1)
        progress().win(2)
        let moved = progress([5, 2, 1, 37])
        XCTAssertEqual(moved.won, [1, 2])
        XCTAssertEqual(moved.current, 5)
        XCTAssertEqual(moved.after(1), 5)
    }

    /// The sixty of 1.0.0, in their order.
    private let sixty = [1, 2, 3, 4, 5, 91, 7, 8, 9, 10, 18, 19, 37, 17, 11, 13, 12, 16, 20, 23, 15, 34, 24, 26, 28, 22, 14, 42, 21, 53,
                         31, 62, 27, 33, 41, 6, 25, 63, 73, 44, 32, 81, 29, 46, 52, 54, 43, 38, 58, 50, 35, 36, 65, 85, 97, 71, 90, 61, 72, 60]

    /// Who had finished the game only plays the new levels, one after the other, then sees the end again.
    func testAFinishedGameGoesOnWithTheNewLevels() {
        store.set(sixty.map(String.init).joined(separator: ","), forKey: "done")
        let progress = progress(Levels.order)
        XCTAssertTrue(sixty.allSatisfy(progress.isOpen))
        XCTAssertEqual(progress.share, 0.6)
        var played: [Int] = []
        while let id = progress.current, played.count < 100 {
            played.append(id)
            progress.win(id)
            XCTAssertEqual(progress.afterWinning(id, isFirst: true), progress.current)
        }
        XCTAssertEqual(played, Levels.order.filter { !sixty.contains($0) })
        XCTAssertEqual(played.count, 40)
    }

    /// The dark mode went from the 6th place to the 36th, and the lace the other way.
    func testAGameUnderWayWhenTwoLevelsSwapPlaces() {
        let before = (1...12).filter { $0 != 11 && $0 != 12 }
        func after(_ won: [Int], skipped: String = "") -> Progress {
            UserDefaults().removePersistentDomain(forName: "tests")
            store.set(won.map(String.init).joined(separator: ","), forKey: "done")
            store.set(skipped, forKey: "skipped")
            return progress(Levels.order)
        }
        // Stopped on the dark mode: the lace is there instead
        XCTAssertEqual(after([1, 2, 3, 4, 19, 5]).current, 91)
        // It was passed over with the token: that is not forgotten, and winning it still gives it back
        let skipped = after([1, 2, 3, 4, 5], skipped: "6:TOKEN")
        XCTAssertEqual(skipped.tokens, 0)
        XCTAssertTrue(skipped.isOpen(6))
        skipped.win(6)
        XCTAssertEqual(skipped.tokens, 1)
        // The button that is the number came before the 5: who had not met it plays it, then goes on
        let early = after([1, 2, 3, 4, 5, 91, 7])
        XCTAssertEqual(early.current, 19)
        early.win(19)
        XCTAssertEqual(early.afterWinning(19, isFirst: true), 8)
        // Further on, nothing won is lost: the lace is played, then the game goes on where it was
        let further = after(before + [18, 19])
        XCTAssertEqual(further.won, Set(before + [18, 19]))
        XCTAssertTrue((before + [18, 19]).allSatisfy(further.isOpen))
        XCTAssertEqual(further.current, 91)
        further.win(91)
        XCTAssertEqual(further.afterWinning(91, isFirst: true), 37)
        XCTAssertEqual(further.afterWinning(91, isFirst: false), 7)
    }

    func testTheEnd() {
        order.forEach(progress().win)
        XCTAssertNil(progress().current)
        XCTAssertNil(progress().after(3))
        XCTAssertEqual(progress().share, 1)
    }

    func testALevelTheDeviceCannotPlayIsPassedOverForFree() {
        let progress = progress(missing: [2, 3])
        progress.win(1)
        XCTAssertEqual(progress.current, 37)
        XCTAssertEqual(progress.after(1), 37)
        XCTAssertFalse(progress.isOpen(2))
        XCTAssertEqual(progress.tokens, 1)
        progress.win(37)
        XCTAssertNil(progress.after(37))
        XCTAssertEqual(progress.share, 1)
    }

    func testSkippingTakesTheTokenAndWinningGivesItBackOnce() {
        let progress = progress()
        XCTAssertTrue(progress.skipCosts(1))
        XCTAssertTrue(progress.skip(1))
        XCTAssertEqual(progress.tokens, 0)
        XCTAssertEqual(progress.current, 2)
        XCTAssertTrue(progress.isOpen(1))
        XCTAssertFalse(progress.canSkip(2))
        XCTAssertFalse(progress.skip(2))
        XCTAssertEqual(progress.current, 2)
        progress.win(1)
        progress.win(1)
        XCTAssertEqual(progress.tokens, 1)
        XCTAssertEqual(progress.skipped[1], .givenBack)
        XCTAssertTrue(progress.skip(1))
        XCTAssertEqual(progress.tokens, 1)
    }

    func testStuckForTwentyMinutesWithoutATokenIsFree() {
        let progress = progress()
        progress.skip(1)
        progress.search(2, for: 19 * 60)
        XCTAssertFalse(progress.canSkip(2))
        XCTAssertFalse(progress.shouldAsk(2))
        progress.search(2, for: 60)
        XCTAssertTrue(progress.shouldAsk(2))
        progress.asked(2)
        XCTAssertFalse(progress.shouldAsk(2))
        XCTAssertFalse(progress.skipCosts(2))
        XCTAssertTrue(progress.skip(2))
        XCTAssertEqual(progress.skipped[2], .free)
        progress.win(2)
        XCTAssertEqual(progress.tokens, 0)
        XCTAssertEqual(progress.skipped[2], .free)
    }

    func testStuckWithATokenUsesIt() {
        let progress = progress()
        progress.search(1, for: 21 * 60)
        XCTAssertTrue(progress.skipCosts(1))
        progress.skip(1)
        XCTAssertEqual(progress.tokens, 0)
    }

    func testTheCodeGivesOneTokenOnce() {
        let progress = progress()
        XCTAssertEqual(progress.enter(code: "crown"), .wrong)
        XCTAssertEqual(progress.tokens, 1)
        XCTAssertEqual(progress.enter(code: " FzbYe ifea "), .right)
        XCTAssertEqual(progress.tokens, 2)
        XCTAssertEqual(progress.enter(code: "fzbyeifea"), .used)
        XCTAssertEqual(progress.tokens, 2)
        progress.skip(1)
        progress.skip(2)
        XCTAssertEqual(progress.tokens, 0)
    }

    func testTheLookIsKept() {
        XCTAssertEqual(progress().look, .colour)
        progress().look = .full
        XCTAssertEqual(progress().look, .full)
    }
}

final class OrderTests: XCTestCase {
    func testAHundredLevelsEachWithItsOwnId() {
        XCTAssertEqual(Levels.order.count, 100)
        XCTAssertEqual(Set(Levels.order).count, 100)
        XCTAssertEqual(Array(Levels.order.prefix(12)), [1, 2, 3, 4, 19, 5, 91, 7, 8, 9, 10, 18])
        // The save goes by these ids. One may be added or moved, but never given to another level
        XCTAssertEqual(Levels.order, [
            1, 2, 3, 4, 19, 5, 91, 7, 8, 9, 10, 18, 37, 17, 11, 13, 12, 16, 20, 90,
            23, 15, 34, 24, 26, 28, 22, 14, 74, 45, 42, 21, 70, 53, 79, 62, 27, 57, 33, 41,
            6, 25, 56, 63, 51, 102, 44, 32, 81, 50, 29, 59, 46, 52, 39, 54, 43, 68, 38, 58,
            31, 36, 40, 35, 65, 85, 92, 49, 64, 66, 75, 55, 80, 78, 97, 101, 61, 73, 98, 60,
            72, 88, 48, 83, 67, 84, 89, 47, 94, 77, 76, 86, 96, 82, 71, 95, 93, 87, 99, 100
        ])
        XCTAssertTrue(Levels.type(27) == RubberStamp.self)
        XCTAssertTrue(Levels.type(102) == PicketFence.self)
        XCTAssertEqual(Set(Levels.order.map { ObjectIdentifier(Levels.type($0)!) }).count, 100)
    }

    func testTheNumbersSomeLevelsNeed() {
        func place(_ id: Int) -> String { String(Levels.order.firstIndex(of: id)! + 1) }
        XCTAssertEqual(place(60).last, "0")
        XCTAssertEqual(place(52).count, 2)
        XCTAssertEqual(Set(place(52)).count, 2)
        XCTAssertEqual(place(71), "95", "its last digit is what it lacks to reach 100")
        XCTAssertTrue(place(68).contains { "0689".contains($0) })
        XCTAssertEqual([place(50), place(99), place(100)], ["50", "99", "100"])
    }

    /// Those that turn an older one on its head come after it.
    func testAnOldLevelComesBeforeItsTwist() {
        for (old, twist) in [(13, 52), (2, 73), (4, 90), (1, 37), (1, 65), (1, 98), (13, 76), (52, 76), (22, 55), (81, 82), (34, 87), (41, 100)] {
            XCTAssertLessThan(Levels.order.firstIndex(of: old)!, Levels.order.firstIndex(of: twist)!)
        }
    }

    func testEveryClueAndEveryLanguage() throws {
        let languages = Bundle.main.localizations.filter { $0 != "Base" }
        XCTAssertEqual(languages.count, 14)
        for language in languages {
            let table = try XCTUnwrap(Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: language))
            let texts = try XCTUnwrap(NSDictionary(contentsOfFile: table) as? [String: String])
            for id in Levels.order {
                for rank in 1...Levels.hints(id) { XCTAssertNotNil(texts["hint_\(id)_\(rank)"], "\(language) \(id)") }
                XCTAssertNil(texts["hint_\(id)_\(Levels.hints(id) + 1)"], "\(language) \(id) has a clue never shown")
            }
            XCTAssertTrue(try XCTUnwrap(texts["tokens"]).contains("%1$d"), language)
        }
    }
}
