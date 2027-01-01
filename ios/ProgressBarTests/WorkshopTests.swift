import XCTest
@testable import ProgressBar

/// The levels players make: the machine that runs them, the words, the shelf, and the screens around.
final class WorkshopTests: XCTestCase {
    private let canvas = CGSize(width: 800, height: 400)
    private var file: URL!
    private var window: GameWindow!
    private var game: Game!
    private var sensors: FakeSensors!

    override func setUp() {
        file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        UserDefaults().removePersistentDomain(forName: "workshop")
        let store = UserDefaults(suiteName: "workshop")!, progress = Progress(store: store)
        sensors = FakeSensors()
        game = Game(progress: progress, sensors: sensors, achievements: Achievements(store: store, progress: progress))
        window = GameWindow(frame: CGRect(x: 0, y: 0, width: 667, height: 375))
        window.rootViewController = game
        window.isHidden = false
        game.view.frame = window.bounds
        game.view.layoutIfNeeded()
    }

    override func tearDown() { try? FileManager.default.removeItem(at: file) }

    private func machine(_ rules: [Rule], _ kinds: [Thing.Kind] = [.bar, .button]) -> Machine {
        var recipe = Recipe()
        kinds.forEach { recipe.add($0) }
        recipe.rules = rules
        XCTAssertTrue(recipe.isSound)
        return Machine(recipe, canvas: canvas)
    }

    private func wait(_ machine: Machine, _ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { machine.tick(1 / 60) } }

    // MARK: The machine

    func testTheFirstLevelIsWonInTenPresses() {
        let machine = Machine(.first(), canvas: canvas)
        for press in 1...10 {
            XCTAssertFalse(machine.isWon)
            machine.post(.press, 2)
            machine.tick(1 / 60)
            XCTAssertEqual(machine.states[1]!.value, Double(press * 10))
        }
        // The rule that wins comes after the one that fills
        XCTAssertTrue(machine.isWon)
    }

    func testWhatLastsIsDoneOnceOrAllAlong() {
        var rule = Rule(when: When(kind: .tiltLeft), then: [Step(kind: .add, thing: 1, amount: 10)])
        let once = machine([rule])
        once.world.up = [0.5, 0, 0.8]
        wait(once, 2)
        XCTAssertEqual(once.states[1]!.value, 10)
        once.world.up = [0, 0, 1]
        wait(once, 0.1)
        once.world.up = [0.5, 0, 0.8]
        wait(once, 0.1)
        XCTAssertEqual(once.states[1]!.value, 20)
        rule.goesOn = true
        let along = machine([rule])
        along.world.up = [0.5, 0, 0.8]
        wait(along, 2)
        XCTAssertEqual(along.states[1]!.value, 20, accuracy: 0.01)
    }

    func testConditionsAndTheirContrary() {
        let condition = Condition(when: When(kind: .visible, thing: 2), isNot: true)
        let machine = machine([
            Rule(when: When(kind: .tap), ifs: [condition], then: [Step(kind: .win)]),
            Rule(when: When(kind: .tap), then: [Step(kind: .hide, thing: 2)])
        ])
        machine.post(.tap)
        machine.tick(1 / 60)
        XCTAssertFalse(machine.isWon)
        machine.post(.tap)
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    func testTime() {
        let machine = machine([
            Rule(when: When(kind: .every, amount: 5), then: [Step(kind: .add, thing: 1, amount: 1)]),
            Rule(when: When(kind: .start), wait: 1.5, then: [Step(kind: .write, thing: 2, words: "bravo")]),
            Rule(when: When(kind: .still, amount: 20), then: [Step(kind: .win)])
        ])
        wait(machine, 1.4)
        XCTAssertEqual(machine.states[1]!.value, 2)
        XCTAssertEqual(machine.states[2]!.words, "ok")
        wait(machine, 0.2)
        XCTAssertEqual(machine.states[2]!.words, "bravo")
        machine.world.still = 2
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    func testThingsMoveMeetAndStayOnTheScreen() {
        let machine = machine([
            Rule(when: When(kind: .tap), then: [Step(kind: .left, thing: 1, amount: 9000)]),
            Rule(when: When(kind: .swipeRight), then: [Step(kind: .goTo, thing: 1, other: 2)]),
            Rule(when: When(kind: .touching, thing: 1, other: 2), then: [Step(kind: .win)])
        ], [.disc, .sign])
        machine.post(.tap)
        // They start one on the other, and the finger has not let them
        machine.move(1, to: CGPoint(x: 100, y: 100))
        machine.tick(1 / 60)
        XCTAssertEqual(machine.states[1]!.x, 0)
        XCTAssertFalse(machine.isWon)
        machine.post(.swipeRight)
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    func testStartingOverPutsEverythingBack() {
        let machine = machine([
            Rule(when: When(kind: .press, thing: 2), then: [Step(kind: .add, thing: 1, amount: 40), Step(kind: .hide, thing: 2)]),
            Rule(when: When(kind: .shake), then: [Step(kind: .reset)])
        ])
        machine.post(.press, 2)
        machine.tick(1 / 60)
        XCTAssertTrue(machine.states[2]!.isHidden)
        machine.post(.shake)
        machine.tick(1 / 60)
        XCTAssertEqual(machine.states[1]!.value, 0)
        XCTAssertFalse(machine.states[2]!.isHidden)
    }

    /// Rules that feed each other must neither hang nor pile up.
    func testRulesThatChaseEachOther() {
        let machine = machine([
            Rule(when: When(kind: .every, amount: 0), wait: 60, then: [Step(kind: .set, thing: 1, amount: 100)]),
            Rule(when: When(kind: .atLeast, thing: 1, amount: 100), then: [Step(kind: .set, thing: 1, amount: 0)]),
            Rule(when: When(kind: .atMost, thing: 1, amount: 0), then: [Step(kind: .set, thing: 1, amount: 100)])
        ])
        wait(machine, 90)
        XCTAssertFalse(machine.isWon)
    }

    // MARK: What is written

    func testARecipeComesBackTheSameAndStaysSmall() throws {
        for recipe in Samples.all + [Recipe.first()] {
            XCTAssertTrue(recipe.isSound)
            let data = try JSONEncoder().encode(recipe)
            XCTAssertLessThan(data.count, 2_000)
            XCTAssertEqual(try JSONDecoder().decode(Recipe.self, from: data), recipe)
        }
    }

    func testAnUnsoundRecipeIsRefused() {
        func spoilt(_ how: (inout Recipe) -> Void) -> Bool { var recipe = Recipe.first(); how(&recipe); return !recipe.isSound }
        XCTAssertTrue(spoilt { $0.clue = "call me" })
        XCTAssertTrue(spoilt { $0.things[1].words = "https://example.com" })
        XCTAssertTrue(spoilt { $0.things[0].w = 100_000 })
        XCTAssertTrue(spoilt { $0.things.append($0.things[0]) })
        XCTAssertTrue(spoilt { $0.rules[0].when.thing = 9 })
        XCTAssertTrue(spoilt { $0.rules[0].when.thing = nil })
        XCTAssertTrue(spoilt { $0.rules[0].then = [] })
        XCTAssertTrue(spoilt { $0.rules[0].ifs = [Condition(when: When(kind: .tap))] })
        XCTAssertTrue(spoilt { $0.rules = Array(repeating: $0.rules[0], count: 61) })
        XCTAssertTrue(spoilt { $0.format = 2 })
    }

    func testEveryNameHasItsText() {
        var keys = Words.groups.dropLast().flatMap(\.keys).map { "word_\($0)" } + Words.groups.map { "w_words_\($0.name)" }
        keys += When.Kind.allCases.map { "w_when_\($0.rawValue)" } + Step.Kind.allCases.map { "w_do_\($0.rawValue)" }
        keys += Thing.Kind.allCases.map { "w_\($0.rawValue)" } + Thing.Tint.allCases.map { "w_tint_\($0.rawValue)" } + When.groups.map { "w_group_\($0.name)" }
        keys += When.rare.map { "w_rare_\($0.rawValue)" }
        for key in keys { XCTAssertNotEqual(text(key), key) }
        for sign in Thing.signs { XCTAssertNotNil(UIImage(systemName: sign + ".fill"), sign) }
        let words = Words.groups.flatMap(\.keys)
        XCTAssertEqual(Set(words).count, words.count)
        // On the iPhone, every trigger that it can feel is in a menu
        XCTAssertEqual(Set(When.groups.flatMap(\.kinds)).union(When.onlyAndroid), Set(When.Kind.allCases))
    }

    func testFiguresStandSideBySide() {
        XCTAssertEqual(Words.read("4 2 !"), "42!")
        XCTAssertEqual(Words.read(""), "")
    }

    // MARK: The shelf and the draft

    func testTheShelfKeepsAndForgets() {
        let shelf = Shelf(file)
        XCTAssertEqual(shelf.received.count, Samples.all.count)
        XCTAssertTrue(shelf.mine.isEmpty)
        let draft = Draft(Shelf.Item(recipe: .first()), on: shelf)
        draft.won()
        XCTAssertTrue(Shelf(file).mine[0].isWon)
        draft.change { $0.colour = 3 }
        XCTAssertFalse(Shelf(file).mine[0].isWon)
        draft.undo()
        XCTAssertEqual(Shelf(file).mine[0].recipe, .first())
        draft.delete()
        XCTAssertTrue(Shelf(file).mine.isEmpty)
    }

    func testAThingLeavesWithItsRules() {
        let draft = Draft(Shelf.Item(recipe: .first()), on: Shelf(file))
        draft.change { $0.remove(2) }
        XCTAssertEqual(draft.recipe.rules.count, 1)
        draft.change { $0.remove(1) }
        XCTAssertTrue(draft.recipe.rules.isEmpty)
        XCTAssertTrue(draft.recipe.isSound)
    }

    // MARK: On the screen

    private var clock = 50.0

    private func play(_ recipe: Recipe) -> (level: MadeLevel, ended: () -> Bool?) {
        var end: Bool?
        let level = MadeLevel(game, recipe) { end = $0 }
        game.show(level)
        sensors.stopMotion()
        return (level, { end })
    }

    private func pass(_ seconds: Double, _ level: MadeLevel, _ motion: ((Double) -> Motion)? = nil) {
        for step in 0..<Int(seconds * 60) {
            clock += 1 / 60
            sensors.onMotion?(motion?(Double(step) / 60) ?? Motion(), clock)
            level.advance(1 / 60)
        }
    }

    func testTheSamplesCanBeWon() {
        var (level, ended) = play(Samples.all[0])
        pass(4, level, FakeSensors.gesture("shake"))
        pass(4, level, FakeSensors.gesture("shake"))
        XCTAssertNil(ended())
        pass(4, level, FakeSensors.gesture("face"))
        XCTAssertEqual(ended(), true)

        (level, ended) = play(Samples.all[1])
        for _ in 0..<12 where !level.machine.isWon {
            let frame = level.machine.frame(2), id = level.thing(at: CGPoint(x: frame.midX, y: frame.midY))
            XCTAssertEqual(id, 2)
            level.press(id)
            level.release(id)
            pass(0.1, level)
        }
        pass(1, level)
        XCTAssertEqual(ended(), true)

        (level, ended) = play(Samples.all[2])
        pass(0.1, level)
        // Only one of the two can be taken along
        level.drag(2, to: CGPoint(x: 100, y: 100))
        XCTAssertEqual(level.machine.states[2]!.x, 800)
        level.drag(1, to: CGPoint(x: level.W * 0.8, y: level.H / 2))
        pass(1, level)
        XCTAssertEqual(ended(), true)
    }

    func testWhatThePhoneFeelsReachesTheRules() {
        for (gesture, kind) in [("shake", When.Kind.shake), ("knock", .knock), ("drop", .drop), ("spin", .turnRight), ("stand", .onEnd), ("face", .faceDown), ("flat", .flat), ("upside", .upsideDown), ("north", .north)] {
            var recipe = Recipe()
            recipe.rules = [Rule(when: When(kind: kind), then: [Step(kind: .win)])]
            let (level, ended) = play(recipe)
            XCTAssertTrue(level.usesMotion)
            pass(1.5, level)
            XCTAssertNil(ended(), gesture)
            pass(8, level, FakeSensors.gesture(gesture))
            XCTAssertEqual(ended(), true, gesture)
        }
    }

    /// A made level is none of the hundred.
    func testWinningOneCountsForNothingElse() {
        var recipe = Recipe()
        recipe.rules = [Rule(when: When(kind: .start), then: [Step(kind: .win)])]
        let (level, ended) = play(recipe)
        pass(1, level)
        XCTAssertEqual(ended(), true)
        XCTAssertTrue(game.progress.won.isEmpty)
    }

    func testTheEditorMovesAndResizes() {
        let draft = Draft(Shelf.Item(recipe: .first()), on: Shelf(file))
        let stage = EditorStage(draft, Look.colour.paint(1), canvas)
        stage.refresh()
        stage.begin(CGPoint(x: 400, y: 288))
        XCTAssertEqual(draft.selected, 2)
        stage.pull(CGPoint(x: 200, y: 200))
        stage.letGo()
        XCTAssertEqual(draft.recipe.thing(2)!.x, 250)
        XCTAssertEqual(draft.recipe.thing(2)!.y, 500)
        stage.refresh()
        // The corner, just outside of the button
        stage.begin(CGPoint(x: 200 + 75 + 6, y: 200 + 32 + 6))
        stage.pull(CGPoint(x: 306, y: 256))
        stage.letGo()
        XCTAssertEqual(draft.recipe.thing(2)!.w, 200)
        XCTAssertEqual(draft.recipe.thing(2)!.h, 100)
        XCTAssertEqual(draft.recipe.thing(2)!.x, 250)
        stage.begin(CGPoint(x: 700, y: 30))
        XCTAssertNil(draft.selected)
        stage.letGo()
        draft.undo()
        draft.undo()
        XCTAssertEqual(draft.recipe, .first())
    }

    func testEveryScreenOpensWithEveryRule() {
        let draft = Draft(Shelf.Item(recipe: .first()), on: Shelf(file))
        draft.change { recipe in
            Thing.Kind.allCases.forEach { recipe.add($0) }
            recipe.rules = When.Kind.allCases.map { kind in
                Rule(when: When(kind: kind, thing: kind.takesThing ? 1 : nil, other: kind.takesOther ? 2 : nil, amount: 5),
                     ifs: kind.isState ? [Condition(when: When(kind: kind, thing: kind.takesThing ? 1 : nil, other: kind.takesOther ? 2 : nil, amount: 5), isNot: true)] : [],
                     then: [Step(kind: .add, thing: 1, amount: 5), Step(kind: .win)])
            }
            recipe.rules += Step.Kind.allCases.map { kind in
                Rule(when: When(kind: .tap), then: [Step(kind: kind, thing: kind.takesThing ? 1 : nil, other: kind.takesOther ? 2 : nil, amount: 5)])
            }
        }
        XCTAssertGreaterThan(draft.recipe.rules.count, 40)
        for thing in draft.recipe.things {
            draft.selected = thing.id
            game.show(Editor(game, draft))
        }
        game.show(RulesPage(game, draft))
        game.show(Workshop(game))
    }
}
