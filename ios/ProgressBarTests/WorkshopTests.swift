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

    /// Two rules on one button: on, then off.
    func testAButtonCanSwitchOnAndOff() {
        let shown = Condition(when: When(kind: .visible, thing: 1)), hidden = Condition(when: When(kind: .visible, thing: 1), isNot: true)
        let machine = machine([
            Rule(when: When(kind: .press, thing: 2), ifs: [hidden], then: [Step(kind: .show, thing: 1)]),
            Rule(when: When(kind: .press, thing: 2), ifs: [shown], then: [Step(kind: .hide, thing: 1)])
        ])
        for isHidden in [true, false, true, false] {
            machine.post(.press, 2)
            machine.tick(1 / 60)
            XCTAssertEqual(machine.states[1]!.isHidden, isHidden)
        }
    }

    /// Whichever of the two comes last.
    func testAConditionMayComeAfter() {
        let machine = machine([Rule(when: When(kind: .faceDown), ifs: [Condition(when: When(kind: .plugged))], then: [Step(kind: .win)])])
        machine.world.up = [0, 0, -1]
        wait(machine, 0.5)
        XCTAssertFalse(machine.isWon)
        machine.world.isPlugged = true
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    func testStartingOverStartsTimeOver() {
        let machine = machine([
            Rule(when: When(kind: .after, amount: 10), then: [Step(kind: .add, thing: 1, amount: 50), Step(kind: .reset)]),
            Rule(when: When(kind: .start), then: [Step(kind: .add, thing: 1, amount: 7)])
        ])
        wait(machine, 0.5)
        XCTAssertEqual(machine.states[1]!.value, 7)
        wait(machine, 2.2)
        XCTAssertEqual(machine.states[1]!.value, 7)
        XCTAssertEqual(machine.states[2]!.value, 0)
    }

    func testABarMeasuresWhereSomethingIs() {
        let machine = machine([Rule(when: When(kind: .after), goesOn: true, then: [Step(kind: .measure, thing: 1, other: 2)])])
        // The bar is 560 wide, in the middle of 800
        machine.move(2, to: CGPoint(x: 120 + 140, y: 300))
        machine.tick(1 / 60)
        XCTAssertEqual(machine.states[1]!.value, 25, accuracy: 0.1)
    }

    /// What was just set is no longer what it was.
    func testACountPutBackWasNotJustFull() {
        let machine = machine([
            Rule(when: When(kind: .press, thing: 2), then: [Step(kind: .set, thing: 1, amount: 0), Step(kind: .show, thing: 3)]),
            Rule(when: When(kind: .atLeast, thing: 1, amount: 50), ifs: [Condition(when: When(kind: .visible, thing: 3))], then: [Step(kind: .win)]),
            Rule(when: When(kind: .start), then: [Step(kind: .set, thing: 1, amount: 60), Step(kind: .hide, thing: 3)])
        ], [.bar, .button, .disc])
        machine.tick(1 / 60)
        machine.post(.press, 2)
        wait(machine, 0.2)
        XCTAssertFalse(machine.isWon)
    }

    func testThingsGoTogetherChaseAndRoll() {
        let machine = machine([
            Rule(when: When(kind: .after), goesOn: true, then: [Step(kind: .stick, thing: 2, other: 1), Step(kind: .toward, thing: 3, other: 1, amount: 100), Step(kind: .slide, thing: 4, amount: 800)])
        ], [.disc, .sign, .box, .disc])
        let gap = Double(machine.recipe.things[1].x - machine.recipe.things[0].x), start = machine.states[4]!.x
        machine.move(1, to: CGPoint(x: 200, y: 100))
        machine.world.up = [-0.4, 0, 0.9]
        wait(machine, 0.5)
        XCTAssertEqual(machine.states[2]!.x, 250 + gap, accuracy: 0.1)
        let early = machine.states[4]!.x
        XCTAssertGreaterThan(early, start)
        wait(machine, 9)
        XCTAssertEqual(machine.states[3]!.x, 250, accuracy: 0.5)
        XCTAssertLessThanOrEqual(machine.states[4]!.x, 1000)
    }

    func testSensorsAreReadAsNumbers() {
        let machine = machine([Rule(when: When(kind: .after), goesOn: true, then: [
            Step(kind: .readLight, thing: 1), Step(kind: .readTilt, thing: 2), Step(kind: .readNorth, thing: 3), Step(kind: .readTurn, thing: 4)
        ])], [.bar, .number, .number, .number])
        machine.world.brightness = 0.3
        machine.world.up = [-0.5, 0, 0.87]
        machine.world.heading = 350
        machine.world.turned = 45
        machine.tick(1 / 60)
        machine.tick(1 / 60)
        XCTAssertEqual([1, 2, 3, 4].map { Int(machine.states[$0]!.value.rounded()) }, [30, 30, 10, 45])
    }

    func testARuleMayWaitForItsThirdTimeOrServeOnce() {
        let press = When(kind: .press, thing: 2)
        let machine = machine([
            Rule(when: press, nth: 3, then: [Step(kind: .add, thing: 1, amount: 10)]),
            Rule(when: press, isSingle: true, then: [Step(kind: .add, thing: 1, amount: 1)])
        ])
        for _ in 0..<7 { machine.post(.press, 2); machine.tick(1 / 60) }
        XCTAssertEqual(machine.states[1]!.value, 21)
    }

    /// A trap takes the thing out of the finger that holds it.
    func testATrapTearsAwayWhatIsHeld() {
        var recipe = Templates.all.first { $0.name == "heart" }!.recipe
        let trap = recipe.add(.disc)
        (recipe.things[2].x, recipe.things[2].y) = (500, 500)
        recipe.rules.append(Rule(when: When(kind: .touching, thing: 1, other: trap), then: [Step(kind: .home, thing: 1)]))
        let (level, ended) = play(recipe)
        pass(0.2, level)
        func drag(through p: CGPoint) {
            let id = level.thing(at: CGPoint(x: level.W * 0.2, y: level.H * 0.6))
            XCTAssertEqual(id, 1)
            level.press(id)
            var isHeld = true
            for step in 1...40 {
                let share = CGFloat(step) / 40
                isHeld = isHeld && !level.isTorn(1)
                if isHeld { level.drag(1, to: CGPoint(x: level.W * (0.2 + 0.6 * share), y: level.H * 0.6 + (p.y - level.H * 0.6) * sin(share * .pi) + (level.H * -0.2) * share)) }
                pass(1 / 60 + 0.001, level)
            }
            level.release(1)
        }
        drag(through: CGPoint(x: level.W / 2, y: level.H * 0.6))
        pass(1, level)
        XCTAssertNil(ended())
        XCTAssertEqual(level.machine.states[1]!.x, 200, accuracy: 1)
    }

    func testStepsMayFollowEachOther() {
        let machine = machine([Rule(when: When(kind: .tap), then: [Step(kind: .add, thing: 1, amount: 10), Step(kind: .add, thing: 1, amount: 20, after: 10)])])
        machine.post(.tap)
        wait(machine, 0.5)
        XCTAssertEqual(machine.states[1]!.value, 10)
        wait(machine, 0.6)
        XCTAssertEqual(machine.states[1]!.value, 30)
    }

    func testWhatGoesAboutComesBack() {
        var recipe = Recipe()
        recipe.add(.disc)
        (recipe.things[0].roam, recipe.things[0].y) = (.across, 500)
        let machine = Machine(recipe, canvas: canvas)
        wait(machine, 1)
        let far = machine.states[1]!.x
        XCTAssertGreaterThan(far, 650)
        wait(machine, 2)
        XCTAssertLessThan(machine.states[1]!.x, 350)
        wait(machine, 1)
        XCTAssertEqual(machine.states[1]!.x, 500, accuracy: 6)
        XCTAssertEqual(machine.states[1]!.y, 500)
    }

    /// However far it is asked to go, it stays in sight, round its place.
    func testWhatGoesRoundStaysOnTheScreen() {
        for (roam, y) in [(Thing.Roam.round, 700), (.round, 300), (.upAndDown, 850), (.across, 500)] {
            var recipe = Recipe()
            recipe.add(.sign)
            (recipe.things[0].roam, recipe.things[0].pace, recipe.things[0].y) = (roam, 500, y)
            let machine = Machine(recipe, canvas: canvas), screen = CGRect(origin: .zero, size: canvas).insetBy(dx: -2, dy: -2)
            var sum = 0.0
            for _ in 0..<240 {
                machine.tick(1 / 60)
                sum += machine.states[1]!.y
                XCTAssertTrue(screen.contains(machine.frame(1)), "\(roam) \(y) \(machine.frame(1))")
            }
            XCTAssertEqual(sum / 240, Double(y), accuracy: 15, "\(roam)")
        }
    }

    func testTouchingElsewhere() {
        let machine = machine([Rule(when: When(kind: .elsewhere, thing: 2), then: [Step(kind: .win)])], [.bar, .button, .disc])
        machine.post(.tap, 2)
        machine.tick(1 / 60)
        XCTAssertFalse(machine.isWon)
        // Another thing, as well as nothing at all
        machine.post(.tap, 3)
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    func testChance() {
        let machine = machine([Rule(when: When(kind: .press, thing: 2), nth: 3, isLucky: true, then: [Step(kind: .add, thing: 1, amount: 1)])], [.number, .button])
        for _ in 0..<900 { machine.post(.press, 2); machine.tick(1 / 60) }
        XCTAssertTrue((200...400).contains(Int(machine.states[1]!.value)), "\(machine.states[1]!.value)")
    }

    /// Nothing new hides what is there, nor is hidden by it.
    func testWhatIsAddedFindsItsPlace() {
        var recipe = Recipe.first()
        for kind in [Thing.Kind.number, .button, .box, .sign, .disc] { recipe.add(kind) }
        let machine = Machine(recipe, canvas: CGSize(width: 867, height: 400)), ids = recipe.things.map(\.id)
        for one in ids { for other in ids where one < other { XCTAssertFalse(machine.frame(one).intersects(machine.frame(other)), "\(one) \(other)") } }
    }

    func testOtherwise() {
        let isFull = Condition(when: When(kind: .atLeast, thing: 1, amount: 50))
        let machine = machine([
            Rule(when: When(kind: .press, thing: 2), ifs: [isFull], then: [Step(kind: .win)], orElse: [Step(kind: .add, thing: 1, amount: 30)]),
            Rule(when: When(kind: .faceDown), ifs: [isFull], then: [Step(kind: .win)], orElse: [Step(kind: .hide, thing: 2)])
        ])
        machine.world.up = [0, 0, -1]
        wait(machine, 0.2)
        XCTAssertTrue(machine.states[2]!.isHidden)
        machine.world.up = [0, 0, 1]
        for _ in 0..<2 { machine.post(.press, 2); machine.tick(1 / 60) }
        XCTAssertEqual(machine.states[1]!.value, 60)
        XCTAssertFalse(machine.isWon)
        machine.post(.press, 2)
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    /// Each one is whole: whoever changes nothing already has a level.
    func testTheTemplatesCanBeWon() {
        let ways: [String: (Hand) -> Void] = [
            "button": { for _ in 0..<10 { $0.play([.init(press: 2)]) } }, "cat": { for _ in 0..<13 { $0.play([.init(event: "shake")]) } },
            "crab": { for _ in 0..<5 { $0.play([.init(press: 2)]) } }, "heart": { $0.play([.init(drag: 1, to: [790, 660])]) },
            // The finger stays on it as it runs
            "mouse": { hand in for _ in 0..<400 { hand.machine.world.over = [1]; hand.pass(1 / 60) } },
            "mule": { $0.play([.init(hold: 2), .init(wait: 4)]) }, "snail": { $0.pass(9) }, "bear": { for _ in 0..<4 { $0.play([.init(press: 2)]) } },
            "penguins": { hand in
                // Steered as a hand would: towards the other one, and not too fast
                for _ in 0..<600 where !hand.machine.isWon {
                    let goal = hand.machine.states[1]!, one = hand.machine.states[2]!
                    let x = ((goal.x - one.x) * 0.002 - one.vx * 0.003).clamped(-0.5, 0.5), y = ((goal.y - one.y) * 0.002 - one.vy * 0.003).clamped(-0.5, 0.5)
                    hand.machine.world.up = [-x, y, 0.85]
                    hand.pass(1 / 60)
                }
            },
            "fox": { $0.play([.init(wait: 3, up: [0, 0, -1])]) }, "mole": { $0.play([.init(press: 1), .init(brightness: 0.1), .init(press: 1)]) }
        ]
        // The obvious wrong way
        let wrong: [String: (Hand) -> Void] = [
            "cat": { $0.pass(20) }, "mouse": { $0.pass(20) }, "mule": { $0.play([.init(hold: 2), .init(wait: 2), .init(release: 2), .init(hold: 2), .init(wait: 2), .init(release: 2)]) },
            "snail": { for _ in 0..<10 { $0.pass(3); $0.play([.init(press: 1)]) } }, "bear": { for _ in 0..<8 { $0.play([.init(press: 2), .init(press: 3)]) } },
            "fox": { $0.pass(20) }, "mole": { for _ in 0..<20 { $0.play([.init(press: 1)]) } }
        ]
        for (name, recipe) in Templates.all {
            XCTAssertTrue(recipe.isSound, name)
            XCTAssertNotEqual(text("w_from_\(name)"), "w_from_\(name)")
            guard let way = ways[name] else { XCTAssertEqual(name, "empty"); continue }
            let hand = Hand(recipe, CGSize(width: 867, height: 400))
            XCTAssertFalse(hand.machine.isWon, name)
            way(hand)
            // Its joy is seen first
            hand.pass(1)
            XCTAssertTrue(hand.machine.isWon, "\(name) \(hand.values) \(hand.machine.states.mapValues { [Int($0.x), Int($0.y)] })")
            let other = Hand(recipe, CGSize(width: 867, height: 400))
            wrong[name]?(other)
            XCTAssertFalse(other.machine.isWon, name)
        }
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
            XCTAssertLessThan(data.count, 2_500)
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
        XCTAssertTrue(spoilt { $0.things[0].value = 9999 })
        XCTAssertTrue(spoilt { $0.decor = "moon" })
        XCTAssertTrue(spoilt { let id = $0.add(.actor); $0.things[id - 1].words = "dragon" })
        XCTAssertTrue(spoilt { let id = $0.add(.actor); $0.things[id - 1].words = "hello" })
        XCTAssertTrue(spoilt { $0.things[1].words = "penguin" })
        XCTAssertTrue(spoilt { $0.rules[0].then = [Step(kind: .mood, thing: 1)] })
        XCTAssertTrue(spoilt { $0.rules[0].when = When(kind: .mood, thing: 1) })
        XCTAssertTrue(spoilt { $0.rules[0].then = [Step(kind: .mood, mood: .happy)] })
        XCTAssertTrue(spoilt { $0.clue = "hello" + String(repeating: " ", count: 500) })
        XCTAssertTrue(spoilt { recipe in for _ in 0..<20 { let id = recipe.add(.words); recipe.things[id - 1].w = 1000; recipe.things[id - 1].h = 1000 } })
    }

    /// What a later version adds: a name, or a field that says something. One that says nothing stops nobody.
    func testWhatALaterVersionAddsIsNotPassedOver() {
        func reads(_ json: String) -> Bool { (try? JSONDecoder().decode(Recipe.self, from: Data(json.utf8)))?.isSound == true }
        for blank in ["null", "false", "0", "\"\"", "[]"] {
            XCTAssertTrue(reads("{\"format\":1,\"weather\":\(blank),\"things\":[{\"id\":1,\"kind\":\"bar\",\"glow\":\(blank)}]}"), blank)
        }
        for json in [#"{"format":1,"weather":"rain"}"#, #"{"format":1,"things":[{"id":1,"kind":"bar","glow":3}]}"#, #"{"format":1,"things":[{"id":1,"kind":"bar","glow":{"a":1}}]}"#,
                     #"{"format":1,"things":[{"id":1,"kind":"cloud"}]}"#, #"{"format":1,"things":[{"id":1,"kind":"actor","mood":"angry"}]}"#,
                     #"{"format":1,"rules":[{"when":{"kind":"tap"},"then":[{"kind":"win","loud":true}]}]}"#, #"{"format":1,"rules":[{"when":{"kind":"tap","twice":true},"then":[{"kind":"win"}]}]}"#] {
            XCTAssertFalse(reads(json), json)
        }
    }

    /// With all that there is of them.
    static let company: Recipe = {
        var recipe = Recipe()
        (recipe.decor, recipe.colour) = ("circus", 4)
        for (index, name) in Thing.actors.enumerated() {
            recipe.add(.actor)
            recipe.things[index].be(name, 80 + index * 90, 500, 64)
            (recipe.things[index].mood, recipe.things[index].isMirrored) = (Thing.Mood.allCases[index % 4], index % 2 == 1)
        }
        recipe.rules = Thing.Mood.allCases.enumerated().map { index, mood in
            Rule(when: When(kind: .mood, thing: index + 1, mood: mood), ifs: [Condition(when: When(kind: .mood, thing: 10, mood: mood), isNot: true)], wait: 0.5,
                 then: [Step(kind: .mood, thing: index + 1, mood: .happy), Step(kind: .win, after: 8)])
        }
        return recipe
    }()

    /// Both games read and write this file the same: the Android one has the same test (FormatTest). When a level of ours
    /// changes, delete the file, and run this twice.
    func testLevelsAreWrittenAsOnAndroid() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Written.txt")
        let all = Templates.all.map(\.recipe) + Samples.all + [Self.company], encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let lines = try all.map { String(decoding: try encoder.encode($0), as: UTF8.self) }
        guard let written = try? String(contentsOf: file, encoding: .utf8) else {
            try (lines.joined(separator: "\n") + "\n").write(to: file, atomically: true, encoding: .utf8)
            return XCTFail("written anew")
        }
        let before = written.split(separator: "\n").map(String.init)
        XCTAssertEqual(before, lines)
        XCTAssertEqual(try before.map { try JSONDecoder().decode(Recipe.self, from: Data($0.utf8)) }, all)
        XCTAssertTrue(all.allSatisfy(\.isSound))
    }

    // MARK: Characters

    func testACharacterFeelsAndIsAsked() {
        let machine = machine([
            Rule(when: When(kind: .tap), ifs: [Condition(when: When(kind: .mood, thing: 2, mood: .asleep), isNot: true)], then: [Step(kind: .win)]),
            Rule(when: When(kind: .shake), then: [Step(kind: .mood, thing: 2, mood: .asleep)]),
            Rule(when: When(kind: .mood, thing: 2, mood: .asleep), then: [Step(kind: .add, thing: 1, amount: 10)]),
            Rule(when: When(kind: .turnLeft), then: [Step(kind: .reset)])
        ], [.bar, .actor])
        XCTAssertEqual(machine.states[2]!.mood, .calm)
        wait(machine, 1)
        for _ in 0..<2 { machine.post(.shake); wait(machine, 0.5) }
        // Since it fell asleep, not since it was told to again; and once
        XCTAssertEqual(machine.time - machine.states[2]!.moodSince, 1, accuracy: 0.05)
        XCTAssertEqual(machine.states[1]!.value, 10)
        machine.post(.tap)
        machine.tick(1 / 60)
        XCTAssertFalse(machine.isWon)
        machine.post(.turnLeft)
        machine.tick(1 / 60)
        XCTAssertEqual(machine.states[2]!.mood, .calm)
        machine.post(.tap)
        machine.tick(1 / 60)
        XCTAssertTrue(machine.isWon)
    }

    func testACharacterWalksTurnsAndLooks() {
        let state = Machine(Self.company, canvas: canvas).states[1]!
        var gait = Gait(), x = 400.0
        func go(_ speed: Double, _ seconds: Double, looking: CGPoint? = nil, isMirrored: Bool = false) {
            for _ in 0..<Int(seconds * 60) { x += speed / 60; gait.follow(state, at: CGPoint(x: x, y: 200), isMirrored: isMirrored, to: looking, now: 0, 1 / 60) }
        }
        go(0, 1)
        XCTAssertEqual(gait.walk, 0)
        XCTAssertEqual(gait.facing, 1)
        go(-60, 1)
        XCTAssertEqual(gait.facing, -1)
        // 64 points wide, told as if it were 100
        XCTAssertEqual(gait.walk, 60 * 100 / 64, accuracy: 2)
        // What is before it is ahead, whichever way it faces
        go(-60, 1, looking: CGPoint(x: -500, y: 200))
        XCTAssertGreaterThan(gait.gaze.x, 0.9)
        // Put elsewhere, it has not walked there, nor turned
        let walked = gait.walk
        x += 300
        go(0, 0.5)
        XCTAssertEqual(gait.walk, walked)
        XCTAssertEqual(gait.facing, -1)
        // Drawn the other way round, it goes left without turning
        gait = Gait()
        go(-60, 1, isMirrored: true)
        XCTAssertEqual(gait.facing, 1)
    }

    func testEveryCharacterAndBackdropIsDrawn() {
        let paint = Look.colour.paint(2)
        let nobody = Thing.portrait("", .calm, paint).pngData()
        var seen: Set<Data> = []
        for name in Thing.actors { for mood in Thing.Mood.allCases { Thing.portrait(name, mood, paint, 60).pngData().map { seen.insert($0) } } }
        XCTAssertEqual(seen.count, Thing.actors.count * 4)
        XCTAssertNotNil(nobody)
        for decor in Recipe.decors {
            var recipe = Recipe()
            recipe.decor = decor
            XCTAssertNotNil(recipe.backdrop(paint, canvas), decor)
        }
        XCTAssertNil(Recipe().backdrop(paint, canvas))
    }

    func testEveryNameHasItsText() {
        var keys = Words.groups.dropLast().flatMap(\.keys).map { "word_\($0)" } + Words.groups.map { "w_words_\($0.name)" }
        keys += When.Kind.allCases.filter { $0 != .mood }.map { "w_when_\($0.rawValue)" } + Step.Kind.allCases.filter { $0 != .mood }.map { "w_do_\($0.rawValue)" }
        keys += Thing.Mood.allCases.flatMap { ["w_mood_\($0.rawValue)", "w_when_mood_\($0.rawValue)", "w_do_mood_\($0.rawValue)"] } + Thing.actors.map { "w_actor_\($0)" } + (["none"] + Recipe.decors).map { "w_decor_\($0)" }
        keys += Thing.Kind.allCases.map { "w_\($0.rawValue)" } + Thing.Tint.allCases.map { "w_tint_\($0.rawValue)" } + Thing.Loose.allCases.map { "w_loose_\($0.rawValue)" } + Thing.Roam.allCases.map { "w_roam_\($0.rawValue)" } + Thing.signs.map { "w_sign_\($0)" } + When.groups.map { "w_group_\($0.name)" }
        keys += Step.Tune.allCases.map { "w_tune_\($0.rawValue)" } + ["count", "read", "move", "look", "feel", "actor"].map { "w_steps_\($0)" }
        keys += When.rare.map { "w_rare_\($0.rawValue)" }
        for key in keys { XCTAssertNotEqual(text(key), key) }
        for sign in Thing.signs { XCTAssertNotNil(Thing.image(sign), sign) }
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
        let draft = Draft(Shelf.Item([.first()]), on: shelf)
        draft.won()
        XCTAssertTrue(Shelf(file).mine[0].isWon)
        draft.change { $0.colour = 3 }
        XCTAssertTrue(Shelf(file).mine[0].isWon)
        draft.undo()
        draft.change { $0.rules[0].then[0].amount = 1 }
        XCTAssertFalse(Shelf(file).mine[0].isWon)
        draft.undo()
        XCTAssertEqual(Shelf(file).mine[0].recipes, [.first()])
        draft.delete()
        XCTAssertTrue(Shelf(file).mine.isEmpty)
    }

    /// What this version cannot read is for the one that could.
    func testTheShelfKeepsWhatItCannotRead() throws {
        let json = """
        [{"id":"00000000-0000-0000-0000-000000000001","recipes":[{"format":1,"things":[{"id":1,"kind":"bar"}]}]},
         {"id":"00000000-0000-0000-0000-000000000002","recipes":[{"format":9}],"more":[1,2]}, "nonsense"]
        """
        try Data(json.utf8).write(to: file)
        let shelf = Shelf(file)
        // Only its bar is told, all the rest being as usual
        XCTAssertEqual(shelf.mine.map(\.recipes), [[{ var recipe = Recipe(); recipe.add(.bar); return recipe }()]])
        shelf.save(Shelf.Item([.first()]))
        let after = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [Any])
        XCTAssertEqual(after.count, 4)
        XCTAssertTrue(after.contains { (($0 as? [String: Any])?["more"] as? [Int]) == [1, 2] })
        try Data("{".utf8).write(to: file)
        XCTAssertTrue(Shelf(file).items.isEmpty)
        let aside = try FileManager.default.contentsOfDirectory(atPath: file.deletingLastPathComponent().path).filter { $0.hasPrefix(file.lastPathComponent + ".") }
        XCTAssertEqual(aside.count, 1)
    }

    func testAChainIsPlayedInARow() {
        func level(_ colour: Int) -> Recipe { var recipe = Recipe(); recipe.colour = colour; recipe.rules = [Rule(when: When(kind: .start), then: [Step(kind: .win)])]; return recipe }
        let shelf = Shelf(file), item = Shelf.Item([level(1), level(2), level(3)], isChain: true)
        shelf.save(item)
        var isBack = false
        Workshop.play(item, from: Workshop(game), on: shelf) { [game] in isBack = true; game!.show(Workshop(game!)) }
        for colour in 1...3 {
            XCTAssertEqual((game.screen as? MadeLevel)?.recipe.colour, colour)
            XCTAssertEqual(Shelf(file).chains[0].reached, colour - 1)
            let now = game.screen!
            sensors.stopMotion()
            for _ in 0..<60 where game.screen === now { now.advance(1 / 60) }
        }
        XCTAssertTrue(isBack)
        XCTAssertTrue(Shelf(file).chains[0].isWon)
        XCTAssertNotNil(game.screen.question)
    }

    /// Who leaves halfway finds the chain where it was.
    func testAChainGoesOnWhereItWasLeft() {
        var item = Shelf.Item([.first(), Samples.all[0]], isChain: true)
        XCTAssertFalse(item.win())
        XCTAssertEqual(item.next, Samples.all[0])
        XCTAssertTrue(item.win())
        XCTAssertEqual(item.next, .first())
    }

    func testWhatIsTurnedTouchesAsItLooks() {
        for (turn, touches) in [(0, false), (90, true), (30, false)] {
            var recipe = Recipe()
            recipe.add(.bar)
            recipe.add(.disc)
            (recipe.things[0].turn, recipe.things[0].y, recipe.things[1].x, recipe.things[1].y) = (turn, 500, 500, 950)
            recipe.rules = [Rule(when: When(kind: .touching, thing: 1, other: 2), then: [Step(kind: .win)])]
            let machine = Machine(recipe, canvas: canvas)
            machine.tick(1 / 60)
            XCTAssertEqual(machine.isWon, touches, "\(turn)")
        }
    }

    /// Each view of the editor is made again at every movement.
    func testTheEditorLetsItsViewsGo() {
        let stage = EditorStage(Draft(Shelf.Item([.first()]), on: Shelf(file)), Look.colour.paint(1), canvas)
        stage.refresh()
        weak var old: ThingView?
        old = stage.subviews.compactMap { $0 as? ThingView }.first
        XCTAssertNotNil(old)
        autoreleasepool { stage.refresh() }
        XCTAssertNil(old)
    }

    func testAThingLeavesWithItsRules() {
        let draft = Draft(Shelf.Item([.first()]), on: Shelf(file))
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
        // The screen goes off, then on again
        level.slept()
        level.woke(after: 3)
        pass(0.2, level)
        XCTAssertEqual(level.machine.states[2]!.mood, .asleep)
        pass(1.5, level)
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
        // Only the mouse can be taken along
        level.drag(3, to: CGPoint(x: 100, y: 100))
        XCTAssertEqual(level.machine.states[3]!.x, 500)
        // Into the cat, which sends it home
        level.drag(1, to: CGPoint(x: level.W * 0.5, y: level.machine.frame(3).midY))
        pass(0.1, level)
        XCTAssertEqual(level.machine.states[1]!.x, 150)
        // Then past it, once it is away
        for _ in 0..<300 where level.machine.states[3]!.y < 800 { pass(1.1 / 60, level) }
        for step in 1...20 {
            level.drag(1, to: CGPoint(x: level.W * (0.15 + 0.7 * CGFloat(step) / 20), y: level.H / 2))
            pass(1.1 / 60, level)
        }
        pass(1.5, level)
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
        let draft = Draft(Shelf.Item([.first()]), on: Shelf(file))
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
        let draft = Draft(Shelf.Item([.first()]), on: Shelf(file))
        for half in 0...1 {
        draft.change { recipe in
            if half == 0 { Thing.Kind.allCases.forEach { recipe.add($0) } }
            recipe.rules = half == 1 ? [] : When.Kind.allCases.map { kind in
                Rule(when: When(kind: kind, thing: kind.takesThing ? 1 : nil, other: kind.takesOther ? 2 : nil, amount: 5, mood: kind.takesMood ? .happy : nil),
                     ifs: kind.isState ? [Condition(when: When(kind: kind, thing: kind.takesThing ? 1 : nil, other: kind.takesOther ? 2 : nil, amount: 5, mood: kind.takesMood ? .happy : nil), isNot: true)] : [],
                     then: [Step(kind: .add, thing: 1, amount: 5), Step(kind: .win)])
            }
            if half == 1 {
                recipe.rules = Step.Kind.allCases.map { kind in
                    Rule(when: When(kind: .tap), then: [Step(kind: kind, thing: kind.takesThing ? 1 : nil, other: kind.takesOther ? 2 : nil, amount: 5, mood: kind.takesMood ? .happy : nil)])
                }
            }
        }
        XCTAssertEqual(draft.recipe.rules.count, half == 0 ? When.Kind.allCases.count : Step.Kind.allCases.count)
        for thing in draft.recipe.things {
            draft.selected = thing.id
            game.show(Editor(game, draft))
        }
        game.show(RulesPage(game, draft))
        WordPad.open(on: game.screen, "hello") { _ in }
        }
        game.show(Workshop(game))
        game.show(TemplatesPage(game))
        game.show(ChainPage(game, Shelf.Item(Samples.all, isChain: true)))
    }
}
