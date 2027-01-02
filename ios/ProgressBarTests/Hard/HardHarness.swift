import XCTest
@testable import ProgressBar

/// The HARDCORE version of each level, played as the others are in SolveTests: same hand, same clock, same phone.
///
/// Each lot tells in its own file how its levels are won: `HardA` to `HardE`, `Hard0` for the first five. A level is
/// tried here as soon as it has a way there:
///
///     var hardA: [Int: () -> Void] { [1: { self.pressHard("key") }] }
///
/// - a hand wins it before the fuse is out, on every screen;
/// - so does a clumsy one, most of the time: `react`, `near` and `pressHard` are late and tremble when it is its turn;
/// - the way of the game itself does not, but for those of `oldStillWins…`, each with the reason;
/// - whoever does nothing falls once, when the fuse is out.
///
/// One lot alone: -only-testing:ProgressBarTests/SolveTests/testHardA
extension SolveTests {
    /// How the hand is, and what it does at random. Reset by each try.
    private static var reaction = 0.0, trembling = 0.0
    static var dice = Dice(0)

    /// A hand of flesh: late to answer to what it sees.
    func react() { if SolveTests.reaction > 0 { wait(late()) } }
    func late() -> Double { SolveTests.reaction * .random(in: 0.8...1.3, using: &SolveTests.dice) }

    /// Where a finger really lands.
    func near(_ p: CGPoint) -> CGPoint {
        let far = SolveTests.trembling
        return far == 0 ? p : at(p.x + .random(in: -far...far, using: &SolveTests.dice), p.y + .random(in: -far...far, using: &SolveTests.dice))
    }

    func tapHard(_ p: CGPoint) { if !isOver { tap(near(p)) } }
    func pressHard(_ name: String) { if !isOver { tapHard(middle(name)) } }
    func dragHard(_ points: [CGPoint], in seconds: Double = 0.3, up: Bool = true) { if !isOver { drag(points.map(near), in: seconds, up: up) } }

    /// Waits for something to be seen, then for the hand to follow.
    func waitFor(_ seconds: Double = 20, _ isSeen: () -> Bool) {
        var time = 0.0
        while !isSeen(), time < seconds, !isOver { wait(1 / 60); time += 1 / 60 }
        react()
    }

    var falls: Int { game.hard.total }
    /// Won or lost: a way stops there.
    var isOver: Bool { isWon || falls > 0 }

    /// The level in its hard version, in a climb that gets there. What is won is the only level ever won, as `isWon` has it.
    func openHard(_ id: Int, size: CGSize = CGSize(width: 667, height: 375)) {
        for suite in ["solve", "solve.hard"] { UserDefaults().removePersistentDomain(forName: suite) }
        sensors = FakeSensors()
        hold = Motion()
        let store = UserDefaults(suiteName: "solve")!, own = UserDefaults(suiteName: "solve.hard")!, progress = Progress(store: store)
        game = Game(progress: progress, sensors: sensors, achievements: Achievements(store: store, progress: progress), hard: Hard(store: own, base: progress, progress: progress))
        window = GameWindow(frame: CGRect(origin: .zero, size: size))
        window.rootViewController = game
        window.isHidden = false
        game.view.frame = window.bounds
        game.view.layoutIfNeeded()
        _ = game.hard.start()
        own.set(id, forKey: "climb.next")
        game.climb()
        XCTAssertEqual(level.id, id)
        XCTAssertTrue(level.isHard)
        sensors.stopMotion()
    }

    /// Goes on without touching anything, until the level is won or lost; nil if neither came.
    private func finish(within seconds: Double) { var time = 0.0; while !isOver, time < seconds { wait(0.1); time += 0.1 } }

    private static let phone = CGSize(width: 667, height: 375)
    private static let screens = [phone, CGSize(width: 956, height: 440), CGSize(width: 1180, height: 820), CGSize(width: 678, height: 466)]

    func check(_ ways: [Int: () -> Void], old: [Int: String]) {
        for (id, way) in ways.sorted(by: { $0.key < $1.key }) {
            XCTAssertTrue(Levels.order.contains(id) , "\(id) is no level of this game")
            (SolveTests.reaction, SolveTests.trembling) = (0, 0)
            // Won by a hand that knows, on every screen, before the fuse is out
            for size in SolveTests.screens {
                openHard(id, size: size)
                way()
                finish(within: 2)
                XCTAssertTrue(isWon && falls == 0, "\(id) in \(size): won \(isWon), \(falls) falls")
            }
            // Waiting burns the fuse, and costs one fall; where there is none, the level has its own way to end
            openHard(id)
            if let tower = level as? MinuteStrike {
                tower.now = { [unowned tower] in Date(timeIntervalSince1970: 1_800_000_003 + tower.time) }
                wait(17.2)
                XCTAssertEqual(falls, 0, "the bell can still be rung")
                wait(3)
                XCTAssertEqual(falls, 1, "nobody rang it")
            } else {
                let lasts = level.fuse
                wait(Hardcore.grace + lasts - 0.5)
                let isWaitingEnough = id == 20
                // Where there is no fuse, nothing happens to who does nothing
                let isFree = isWaitingEnough || !level.hasFuse
                XCTAssertEqual(falls, 0, "\(id): a fall before the end of the fuse, for who does nothing")
                XCTAssertEqual(isWon, isWaitingEnough, "\(id): won by who does nothing")
                wait(Hardcore.rest + 0.6)
                XCTAssertEqual(falls, isFree ? 0 : 1, "\(id): what the fuse costs")
            }
            // Whatever goes wrong in the same instant, one fall
            openHard(id)
            wait(Hardcore.grace + 0.1)
            if !isOver {
                level.fall()
                level.fall()
                level.fail()
                XCTAssertEqual(falls, 1, "\(id): one fall at a time")
                XCTAssertTrue(level.isFallen)
                let fallen = level
                wait(Hardcore.rest + 0.1)
                XCTAssertFalse(level === fallen, "\(id) does not start again")
                XCTAssertEqual(level.id, id)
            }
            // The way of the game itself; three times in a row, where chance has its share
            if let why = old[id] { print("The old way still wins \(id): \(why)") } else { XCTAssertFalse((0..<3).allSatisfy { _ in winsAsBefore(id) }, "\(id) is won as in the game") }
            // A clumsy hand
            var wins = 0
            for seed in 0..<20 {
                openHard(id)
                (SolveTests.reaction, SolveTests.trembling, SolveTests.dice) = (0.25, 6, Dice(UInt64(seed)))
                way()
                finish(within: 2)
                if isWon && falls == 0 { wins += 1 }
            }
            (SolveTests.reaction, SolveTests.trembling) = (0, 0)
            print("A clumsy hand wins \(id) \(wins) times out of 20")
            XCTAssertGreaterThanOrEqual(wins, 14, "\(id) asks for a machine")
        }
    }

    private func winsAsBefore(_ id: Int) -> Bool {
        openHard(id)
        wait(0.1)
        // What the way of the game expects on its path may not be there: only whether it wins matters
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        XCTExpectFailure("the way of the game", options: options) {
            _ = [solveByPressing, solveByTiming, solveByDragging, solveByStrokes, solveWithThePhone].contains { $0(id) }
            finish(within: 2)
        }
        return isWon && falls == 0
    }

    func testHard0() { check(hard0, old: SolveTests.oldStillWins0) }
    func testHardA() { check(hardA, old: SolveTests.oldStillWinsA) }
    func testHardB() { check(hardB, old: SolveTests.oldStillWinsB) }
    func testHardC() { check(hardC, old: SolveTests.oldStillWinsC) }
    func testHardD() { check(hardD, old: SolveTests.oldStillWinsD) }
    func testHardE() { check(hardE, old: SolveTests.oldStillWinsE) }
}

/// Chance that can be played again.
struct Dice: RandomNumberGenerator {
    private var state: UInt64
    init(_ seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 &+ 1 }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
