import XCTest
@testable import ProgressBar

/// Plays every level, with a hand and a phone that are not real but go through the same code: its own clock, so
/// that the sixty of them take a few seconds.
final class SolveTests: XCTestCase {
    var window: GameWindow!
    var game: Game!
    var sensors: FakeSensors!
    private(set) var clock = 1000.0
    var hold = Motion()
    var level: Level { game.screen as! Level }

    func open(_ id: Int, size: CGSize = CGSize(width: 667, height: 375)) {
        UserDefaults().removePersistentDomain(forName: "solve")
        sensors = FakeSensors()
        hold = Motion()
        let store = UserDefaults(suiteName: "solve")!, progress = Progress(store: store)
        game = Game(progress: progress, sensors: sensors, achievements: Achievements(store: store, progress: progress))
        window = GameWindow(frame: CGRect(origin: .zero, size: size))
        window.rootViewController = game
        window.isHidden = false
        game.view.frame = window.bounds
        game.view.layoutIfNeeded()
        game.play(id)
        // Played by hand from here on
        sensors.stopMotion()
    }

    var isWon: Bool { game.progress.won.count == 1 }

    /// Lets the time pass, the phone held as `hold` says or as told at each instant.
    func wait(_ seconds: Double, at rate: Double = 60, _ how: ((Double) -> Motion)? = nil) {
        var time = 0.0
        while time < seconds - 0.001 && !isWon {
            time += 1 / rate
            clock += 1 / rate
            sensors.onMotion?(how?(time) ?? hold, clock)
            level.advance(1 / rate)
        }
    }

    func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    /// A finger along these points, on whatever lies under the first one.
    func drag(_ points: [CGPoint], in seconds: Double = 0.2, up: Bool = true) {
        guard !isWon, let start = points.first, let end = points.last else { return }
        level.touched(start)
        var hit = level.hitTest(start, with: nil)
        while let one = hit, !(one is Grip), !(one is UIControl), one !== level { hit = one.superview }
        let grip = hit as? Grip, isFree = !(hit is UIControl)
        if let grip { grip.start(start, clock) } else if isFree { level.down(start) }
        let steps = 12 * max(1, points.count - 1)
        for step in 1...steps {
            let along = Double(step) / Double(steps) * Double(points.count - 1), index = min(points.count - 2, Int(along))
            guard index >= 0 else { break }
            let share = CGFloat(along - Double(index)), a = points[index], b = points[index + 1]
            let p = at(a.x + (b.x - a.x) * share, a.y + (b.y - a.y) * share)
            wait(seconds / Double(steps))
            if let grip { grip.move(p, clock) } else if isFree { level.move(p) }
        }
        guard up, !isWon else { return }
        if let grip { grip.end(end, clock) } else if isFree { level.up(end) }
    }

    func tap(_ p: CGPoint) {
        guard !isWon else { return }
        level.touched(p)
        var hit = level.hitTest(p, with: nil)
        while let one = hit, !(one is Grip), !(one is UIControl), one !== level { hit = one.superview }
        if let grip = hit as? Grip { grip.start(p, clock); grip.end(p, clock) }
        else if let key = hit as? UIControl { key.sendActions(for: .touchDown); key.sendActions(for: .touchUpInside) }
        else { level.down(p); level.up(p) }
    }

    func find(_ name: String) -> UIView {
        func search(_ view: UIView) -> UIView? {
            if view.accessibilityIdentifier == name { return view }
            for child in view.subviews { if let found = search(child) { return found } }
            return nil
        }
        return search(level)!
    }

    func middle(_ name: String) -> CGPoint { let view = find(name); return view.superview!.convert(view.center, to: level) }
    func press(_ name: String) { tap(middle(name)) }
    func swipe(_ dx: CGFloat) { let y = level.H - 60; drag([at(level.W / 2 - dx / 2, y), at(level.W / 2 + dx / 2, y)]) }
    func held(_ x: Double, _ y: Double, _ z: Double) -> Motion { Motion(up: [x, y, z], force: [x, y, z]) }

    // MARK: How each level is won

    /// The ways are in the files SolveBy… and SolveWithThePhone; GrandFinale, which asks for a bit of each, is below.
    private func solve(_ id: Int) {
        if id == 100 { return solveTheFinale() }
        let ways = [solveByPressing, solveByTiming, solveByDragging, solveByStrokes, solveWithThePhone]
        if !ways.contains(where: { $0(id) }) { XCTFail("No one knows how to win \(id)") }
    }

    private func solveTheFinale() {
        let l = level, W = l.W
        let last = l as! GrandFinale
        for expected in GrandFinale.Move.allCases where !isWon {
            XCTAssertEqual(last.move, expected)
            wait(0.3)
            switch expected {
            case .press: press("key")
            case .swipe: swipe(200); wait(0.3)
            case .hold: (find("key") as! Key).isHighlighted = true; wait(1.5)
            case .number: press("number")
            case .stretch: last.stretched(1.2); last.stretched(1.8)
            case .volume: sensors.onVolume?(-1, false)
            case .stand: let before = hold; hold = held(-0.97, 0.1, 0.1); wait(0.3); hold = before
            case .nothing: wait(3)
            case .leak: let p = middle("hole"); l.down(p); wait(1.2); l.up(p)
            case .pour: drag([at(W / 2, l.barY), at(W / 2, l.barY + 90)]); XCTAssertFalse(isWon); drag([at(W / 2, l.barY), at(W / 2, l.barY + 185)])
            }
        }
    }

    func testEveryLevelIsWon() {
        play([CGSize(width: 667, height: 375), CGSize(width: 956, height: 440), CGSize(width: 1180, height: 820)])
    }

    /// An iPad held upright, half and a third of its screen, a window as flat as can be and the smallest one.
    func testEveryLevelIsWonInAnyWindow() {
        play([CGSize(width: 820, height: 1180), CGSize(width: 590, height: 820), CGSize(width: 375, height: 820), CGSize(width: 1180, height: 340), CGSize(width: 320, height: 320)])
    }

    /// The two screens of an iPhone that folds: the small one outside, the large one inside. Unfolded while it lies on
    /// its side, the large one stands upright.
    private static let duo = (closed: CGSize(width: 678, height: 466), open: CGSize(width: 951, height: 669), upright: CGSize(width: 669, height: 951))

    func testEveryLevelIsWonOnAPhoneThatFolds() { play([SolveTests.duo.closed, SolveTests.duo.open, SolveTests.duo.upright]) }

    /// Folded or unfolded in the middle of any level, it stays whole on the other screen, and can still be won.
    func testEveryLevelSurvivesTheFold() {
        for (from, to) in [(SolveTests.duo.closed, SolveTests.duo.open), (SolveTests.duo.open, SolveTests.duo.closed), (SolveTests.duo.closed, SolveTests.duo.upright)] {
            for id in Levels.order {
                open(id, size: from)
                wait(0.5)
                guard !isWon else { continue }
                window.frame.size = to
                game.view.frame = window.bounds
                game.view.setNeedsLayout()
                game.view.layoutIfNeeded()
                let shown = level.convert(level.bounds, to: game.view)
                XCTAssertTrue(game.view.bounds.insetBy(dx: -1, dy: -1).contains(shown), "\(id) is cut")
                XCTAssertGreaterThan(shown.width, to.width * 0.97, "\(id) leaves the screen empty")
                solve(id)
                XCTAssertTrue(isWon, "\(id) from \(from)")
            }
        }
    }

    /// The camera of the small screen is in a corner, on either side: nothing to press may be hidden by it.
    func testNothingToPressIsUnderTheCamera() {
        let size = SolveTests.duo.closed
        for id in Levels.order {
            open(id, size: size)
            wait(0.5)
            for onTheLeft in [true, false] {
                let insets = UIEdgeInsets(top: 0, left: onTheLeft ? 84 : 0, bottom: 34, right: onTheLeft ? 0 : 84)
                let camera = CameraHole.cutout(in: size, insets: insets, onTheLeft: onTheLeft)!
                func look(_ view: UIView) {
                    if view is UIControl, !view.isHidden, view.bounds.width < 300 {
                        let middle = view.convert(CGPoint(x: view.bounds.midX, y: view.bounds.midY), to: game.view)
                        XCTAssertGreaterThan(middle.distance(to: camera.middle), camera.size.width / 2, "\(id): \(type(of: view)) \(view.accessibilityIdentifier ?? "")")
                    }
                    view.subviews.forEach(look)
                }
                look(level)
            }
        }
    }

    /// As measured on each kind of iPhone, lying on either side.
    func testTheCameraIsWhereThePhoneHasIt() {
        func found(_ window: CGSize, _ inset: CGFloat, _ onTheLeft: Bool) -> CameraHole.Cutout? {
            CameraHole.cutout(in: window, insets: UIEdgeInsets(top: 0, left: onTheLeft ? inset : 0, bottom: 34, right: onTheLeft ? 0 : inset), onTheLeft: onTheLeft)
        }
        let folded = SolveTests.duo.closed
        XCTAssertEqual(found(folded, 84, true)?.middle, CGPoint(x: 48, y: 48))
        XCTAssertEqual(found(folded, 84, false)?.middle, CGPoint(x: 630, y: 418))
        XCTAssertNil(found(SolveTests.duo.open, 0, true), "none on the screen inside")
        XCTAssertEqual(found(CGSize(width: 874, height: 402), 62, true)?.middle, CGPoint(x: 33, y: 201))
        XCTAssertEqual(found(CGSize(width: 844, height: 390), 47, false)?.middle, CGPoint(x: 828, y: 195))
        XCTAssertNil(found(CGSize(width: 667, height: 375), 0, true))
    }

    /// The window may change while a level is played: it stays whole, and what is under the finger stays there.
    func testALevelSurvivesItsWindow() {
        for id in [37, 44, 62, 90] {
            open(id, size: CGSize(width: 1180, height: 820))
            wait(0.5)
            window.frame.size = CGSize(width: 420, height: 820)
            game.view.frame = window.bounds
            game.view.setNeedsLayout()
            game.view.layoutIfNeeded()
            let shown = level.convert(level.bounds, to: game.view)
            XCTAssertTrue(game.view.bounds.insetBy(dx: -1, dy: -1).contains(shown), "\(id)")
            XCTAssertEqual(shown.width, 420, accuracy: 1)
            solve(id)
            XCTAssertTrue(isWon, "\(id)")
        }
    }

    /// An iPad held upright from the start: its screen may turn with it, the axes of the level do not.
    func testTheLevelsPlayedUpright() {
        func tablet(_ start: SIMD3<Double>, live: SIMD3<Double>? = nil) -> Motion {
            Motion(up: live ?? start, fromStart: start, isPortrait: true, force: start)
        }
        let size = CGSize(width: 820, height: 1180)
        open(11, size: size)
        hold = tablet([0, 0.3, 0.95]); wait(1)
        XCTAssertFalse(isWon)
        hold = tablet([0, 0.98, 0.1]); wait(1)
        XCTAssertTrue(isWon, "raised")
        open(11, size: size)
        hold = tablet([0, 0.95, 0.3]); wait(3)
        XCTAssertFalse(isWon, "already standing")
        hold = tablet([0.98, 0.1, 0.1], live: [0, 0.98, 0.1]); wait(1)
        XCTAssertTrue(isWon, "turned")
        open(50, size: size)
        hold = tablet([0, 0.8, 0.6]); wait(3)
        XCTAssertEqual(level.filled, 50)
        hold = tablet([0, -0.9, 0.3], live: [0, 0.9, 0.3]); wait(5)
        XCTAssertTrue(isWon, "upside down")
        open(61, size: size)
        hold = tablet([0, 0.3, 0.95]); wait(3)
        XCTAssertFalse(isWon)
        hold = tablet([0, 0.9, 0.4]); wait(3)
        XCTAssertTrue(isWon, "at the ear")
    }

    /// A hurried player, on every key of a level already won.
    private func pressEverything(in view: UIView) {
        for _ in 0..<3 { (view as? Key)?.sendActions(for: .touchDown); (view as? Key)?.sendActions(for: .touchUpInside) }
        view.subviews.forEach(pressEverything)
    }

    private func play(_ sizes: [CGSize]) {
        for size in sizes {
            for id in Levels.order {
                open(id, size: size)
                solve(id)
                XCTAssertTrue(isWon, "\(id) at \(Int(size.width)) x \(Int(size.height)): \(level.filled) %")
                pressEverything(in: level)
            }
        }
    }

    /// None is won by a phone simply held in the hands, but the one that asks for just that.
    func testNoLevelIsWonByItself() {
        for id in Levels.order where id != 20 {
            open(id)
            wait(12)
            XCTAssertFalse(isWon, "\(id)")
        }
    }

    // MARK: Mistakes

    func testMistakesDoNotWin() {
        for (id, mistake) in [pressingMistakes, timingMistakes, draggingMistakes, strokeMistakes, phoneMistakes].flatMap({ $0 }) {
            open(id)
            mistake()
            XCTAssertFalse(isWon, "\(id)")
        }
    }

    /// The rhythm, joined at any of its three beats; the first wrong press is seen and counted, once.
    func testTheRhythmIsJoinedAnywhere() {
        func beat(_ key: Character) { press(key == "R" ? "right" : "left") }
        var mistakes: Int { game.achievements.steps(.mistakes) }
        for beats in ["RLL", "LLR", "LRL"] {
            open(15)
            let before = mistakes
            for turn in 0..<12 { beat(Array(beats)[turn % 3]) }
            XCTAssertTrue(isWon, beats)
            XCTAssertEqual(mistakes, before, beats)
        }
        for wrong in ["RR", "LLL", "RLR", "LRR", "RLLL", "LLRLR"] {
            open(15)
            wait(0.5)
            let before = mistakes
            for key in wrong.dropLast() { beat(key) }
            XCTAssertEqual(level.filled, Double(wrong.count - 1) * 9, wrong)
            XCTAssertNil(level.bar.layer.animation(forKey: "shake"), wrong)
            beat(wrong.last!)
            XCTAssertEqual(level.filled, 0, wrong)
            XCTAssertNotNil(level.bar.layer.animation(forKey: "shake"), wrong)
            XCTAssertEqual(mistakes, before + 1, wrong)
        }
    }

    /// Lowered by twenty to thirty centimetres then stopped, in the hand, and put back up slowly: a few times win.
    /// Neither a walk nor putting the phone down does.
    func testWeighingNothing() {
        func felt(_ force: Double) -> Motion { Motion(force: [0, 0, abs(force)]) }
        for (strength, time) in [(0.6, 0.25), (0.8, 0.2), (1, 0.2), (1.2, 0.2), (1.4, 0.15)] {
            open(36)
            wait(1)
            wait(7.5) { t in
                let now = t.truncatingRemainder(dividingBy: 1.5)
                return felt(1 - (now < 2 * time ? strength * sin(.pi * now / time) : 0))
            }
            XCTAssertTrue(isWon, "\(strength) g for \(time) s: \(level.filled) %")
        }
        open(36)
        wait(60) { t in felt(1 + 0.3 * sin(2 * .pi * 1.9 * t) + 0.1 * sin(2 * .pi * 3.8 * t + 1) + .random(in: -0.05...0.05)) }
        XCTAssertEqual(level.filled, 0, "walking")
        wait(30) { t in
            let now = t.truncatingRemainder(dividingBy: 1.5), knock = now - 0.45
            return felt(1 + (knock < 0 ? -0.3 * sin(.pi * now / 0.25) : 1.5 * exp(-knock / 0.03) * sin(2 * .pi * 35 * knock)))
        }
        XCTAssertEqual(level.filled, 0, "put down")
    }

    /// On an iPhone the ball waits under the bar, and is told to: not on it, as in the Android game.
    func testTheBallIsToldWhereItIs() throws {
        open(60)
        XCTAssertGreaterThan(middle("ball").y, level.barY)
        let told = level.subviews.first { $0.isAccessibilityElement && $0.accessibilityTraits.contains(.image) }
        XCTAssertEqual(told?.accessibilityLabel, text("scene60"))
        let under = ["en": "under the bar", "fr": "sous la barre", "de": "unter dem Balken", "es": "bajo la barra", "id": "di bawah bar",
                     "it": "sotto la barra", "ja": "バーの下", "ko": "막대 아래", "nl": "onder de balk", "pl": "pod paskiem",
                     "pt": "embaixo da barra", "ru": "под полосой", "tr": "Çubuğun altında", "zh-Hans": "进度条下面"]
        for (language, words) in under {
            let bundle = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)), language)
            XCTAssertTrue(bundle.localizedString(forKey: "scene60", value: nil, table: nil).contains(words), language)
        }
    }

    /// One set only weighs 100, and the number is in it: wherever the level is, and however the weights are dealt.
    func testTheLiftLeavesInOneWayOnly() {
        for place in 1...30 {
            let weights = Load.inTheGame(place).map(\.1)
            XCTAssertEqual(Load.exact(weights, place), [[weights[0], weights[1], place]], "\(place)")
        }
        for seed in 0..<200 {
            var dice = Dice(UInt64(seed))
            let weights = Load.dealt(8, using: &dice).map(\.1), right = Load.exact(weights, 8)
            XCTAssertEqual(right.count, 1)
            XCTAssertEqual(right[0].last, 8)
            XCTAssertFalse(weights.contains(8))
        }
    }

    /// The number may get in first, and anybody may get out again; too many are thrown out, and may come back.
    func testWhoTakesTheLift() {
        open(7)
        press("eight"); wait(1)
        XCTAssertEqual(level.filled, 8)
        press("eight"); wait(1.2)
        XCTAssertEqual(level.filled, 0)
        XCTAssertEqual(level.number.center.y, level.barY / 2 + 2, accuracy: 1, "back in its place")
        for name in ["penguin", "hippo"] { press(name); wait(0.8) }
        XCTAssertEqual(level.filled, 87)
        press("eight"); wait(1)
        XCTAssertEqual(level.filled, 95)
        press("giraffe"); wait(0.6)
        XCTAssertEqual(level.filled, 0)
        XCTAssertTrue(find("hippo").accessibilityTraits.contains(.selected))
        wait(1.5)
        XCTAssertFalse(find("hippo").accessibilityTraits.contains(.selected))
        for name in ["hippo", "giraffe"] { press(name); wait(0.8) }
        wait(8)
        XCTAssertEqual(level.filled, 92, "the best two are not enough")
        press("eight"); wait(2.5)
        XCTAssertTrue(isWon)
    }

    /// A wrong code says nothing; the number only nods at the sixth stop.
    func testTheNumberNodsAfterSixWrongCodes() {
        open(52)
        for stop in 1...6 {
            press("digit0")
            wait(2)
            XCTAssertEqual(level.number.layer.animation(forKey: "hop") != nil, stop == 6, "stop \(stop)")
        }
        XCTAssertFalse(isWon)
    }

    // MARK: What the levels themselves reward

    private func has(_ achievement: Achievement) -> Bool { game.achievements.steps(achievement) == achievement.steps }

    func testColdBloodSteadyHandAndPurr() {
        open(20)
        wait(11)
        XCTAssertTrue(isWon)
        XCTAssertTrue(has(.coolHead))
        open(20)
        solve(20)
        XCTAssertTrue(isWon)
        XCTAssertFalse(has(.coolHead))

        open(43)
        solve(43)
        XCTAssertTrue(has(.steadyHand))
        open(43)
        let x = level.barLeft + level.barWidth * 0.8
        drag([at(x, level.barY - 60), at(x, level.barY + 60)])
        wait(0.7)
        XCTAssertEqual((level as! SliceBar).content, 0.77, accuracy: 0.02, "shorter, so fuller")
        solve(43)
        XCTAssertTrue(isWon)
        XCTAssertFalse(has(.steadyHand))

        open(97)
        let cat = at(level.W / 2, level.H - 138)
        for _ in 0..<4 { drag([cat, at(cat.x + 40, cat.y), cat], in: 1) }
        XCTAssertTrue(has(.purr))
        XCTAssertFalse(isWon)
    }

    /// Whatever makes the cat purr counts, and none of it wins the level nor keeps from winning it.
    func testTheCatIsStroked() {
        open(97)
        var cat: SleepingCat { level as! SleepingCat }
        let on = at(level.W / 2, level.H - 138)
        // A finger that rests, then nothing for a while
        level.down(on)
        wait(1.4)
        level.up(on)
        XCTAssertGreaterThan(cat.stroked, 1.3)
        wait(3)
        let kept = cat.stroked
        XCTAssertGreaterThan(kept, 1.3)
        XCTAssertLessThan(kept, 2, "it does not count once the cat is silent")
        XCTAssertFalse(has(.purr))
        // Strokes that go slightly beyond its body
        drag([at(on.x - 140, on.y), at(on.x + 140, on.y), at(on.x - 140, on.y)], in: 1)
        XCTAssertGreaterThan(cat.stroked, kept + 0.9)
        XCTAssertNil(cat.rolled)
        level.down(on)
        wait(1)
        XCTAssertNotNil(cat.rolled)
        XCTAssertTrue(has(.purr))
        wait(3)
        XCTAssertEqual(level.filled, 0)
        XCTAssertFalse(isWon)
        level.up(on)
        solve(97)
        XCTAssertTrue(isWon)
    }

    func testTheLightWakesTheCatOnItsBack() {
        open(97)
        let on = at(level.W / 2, level.H - 138)
        level.down(on)
        wait(3.5)
        level.up(on)
        XCTAssertNotNil((level as! SleepingCat).rolled)
        solve(97)
        XCTAssertTrue(isWon)
    }

    /// A hand is never quite still, and shifts its hold, tilts the phone or puts it down: none of that is a knock.
    /// As a hand does it: unequal, askew, ringing for a while, on a phone that is never quite still.
    func testTheDoorHearsClumsyKnocks() {
        for (name, blows) in ["soft": [0.32, 0.28, 0.35], "askew": [0.6, 0.45, 0.8], "one too weak": [0.6, 0.12, 0.7, 0.5]] {
            for askew in name == "askew" ? [0.7, -0.7] : [0.2] {
                open(38)
                wait(3)
                // As often as the phone tells it: a knock is over in a few of these
                wait(3.5, at: 100) { t in
                    var now = Motion()
                    now.force = now.up + [sin(t * 9) * 0.03, cos(t * 7) * 0.03, sin(t * 11) * 0.04]
                    for (index, blow) in blows.enumerated() {
                        let since = t - 0.3 - Double(index) * 0.45
                        guard since >= 0, since < 0.2 else { continue }
                        now.force += SIMD3(askew, 0, 1) * (blow * exp(-since / 0.025) * cos(since * 130))
                    }
                    return now
                }
                XCTAssertTrue(isWon, "\(name) \(askew)")
            }
        }
    }

    func testOnlyKnocksOpenTheDoor() {
        func shaken(_ name: String, _ force: @escaping (Double) -> SIMD3<Double>) {
            open(38)
            var most = 0.0
            wait(16) { t in
                most = max(most, self.level.filled)
                var now = Motion()
                now.force = now.up + force(t)
                return now
            }
            XCTAssertFalse(isWon, name)
            XCTAssertLessThan(most, 60, name)
        }
        shaken("trembling") { t in [sin(t * 57) * 0.06, cos(t * 43) * 0.05, sin(t * 71) * 0.07] }
        shaken("shifting its hold") { t in [0, 0, t.truncatingRemainder(dividingBy: 0.5) < 0.16 ? sin(t * 40) * 0.6 : 0] }
        shaken("tilting") { t in [sin(t * 3) * 0.5, 0, cos(t * 4) * 0.4] }
        shaken("bumped on its side") { t in t.truncatingRemainder(dividingBy: 0.4) < 0.03 ? [1, 0.4, 0.1] : [0, 0, 0] }
        shaken("walking") { t in [0.1 * sin(t * 12), 0, max(0, sin(t * 12)) * 0.5] }
    }

    /// Nobody is stuck for want of a charger: the way out comes soon, and leaves the token alone.
    func testTheChargerCanBeDoneWithout() {
        open(14)
        wait(10)
        XCTAssertNil(level.clues)
        wait(6)
        XCTAssertNotNil(level.clues)
        XCTAssertEqual(level.rank, 0, "no clue was given")
        press("skip")
        press("leave")
        XCTAssertEqual(game.progress.skipped[14], .free)
        XCTAssertEqual(game.progress.tokens, 1)
    }

    /// A phone that buzzes feels it: neither the door that knocks nor the bottle that is tapped answers itself.
    func testTheGameDoesNotFeelItself() {
        func jolted(_ way: Motion) -> Motion {
            var now = way
            now.force = now.up + [0, 0, 0.6]
            return now
        }
        open(38)
        // The door knocks at 0.8, 1.06 and 1.32 seconds, then again 6 later; the phone feels each a little after
        wait(9) { t in
            let since = (t - 0.8).truncatingRemainder(dividingBy: 6)
            return t > 0.8 && (0..<3).contains { since > Double($0) * 0.26 + 0.17 && since < Double($0) * 0.26 + 0.22 } ? jolted(Motion()) : Motion()
        }
        XCTAssertFalse(isWon)
        XCTAssertEqual(level.filled, 0)

        open(86)
        wait(0.5)
        hold.up = [0, -0.95, 0.2]
        hold.fromStart = hold.up
        hold.force = hold.up
        wait(1.2)
        tap(at(level.W / 2, level.H - 80))
        let one = self.hold
        wait(2) { t in t.truncatingRemainder(dividingBy: 0.3) > 0.24 && t < 0.4 ? jolted(one) : one }
        XCTAssertEqual(level.filled, 20, accuracy: 0.01, "one tap, one drop")
    }

    func testAMistakeCountsOnce() {
        open(2)
        press("left"); press("right"); press("right")
        XCTAssertEqual(game.achievements.steps(.mistakes), 1)
        open(73)
        press("left"); press("left")
        XCTAssertEqual(game.achievements.steps(.mistakes), 0)
        open(52)
        press("digit0")
        wait(2)
        XCTAssertEqual(game.achievements.steps(.mistakes), 1)
    }

    // MARK: Sound

    private func heard(_ id: Int, _ play: () -> Void) -> [String] {
        open(id)
        var files: [String] = []
        Sounds.shared.onPlay = { files.append($0) }
        play()
        Sounds.shared.onPlay = nil
        return files
    }

    /// None may help, disturb what the phone feels, or be loud against an ear.
    func testTheLevelsThatKeepQuiet() {
        XCTAssertEqual(heard(17) { solve(17) }, ["win"])
        XCTAssertEqual(level.loudness(of: .win), 0.25)
        XCTAssertEqual(Set(heard(61) { solve(61) }), ["level_61_ring", "win"])
        XCTAssertEqual(level.loudness(of: .win), 0.25)
        XCTAssertEqual(Set(heard(38) { solve(38) }), ["level_38_knock", "win"])
        XCTAssertFalse(heard(35) { solve(35) }.contains("press"))
        XCTAssertEqual(heard(20) { wait(11) }, ["win"])
    }

    func testWhatIsHeardInALevel() {
        XCTAssertEqual(heard(5) { wait(3) }, [])
        XCTAssertEqual(heard(1) { wait(0.1); press("key") }, ["press", "step"])
        XCTAssertEqual(heard(7) { wait(0.1); for name in ["hippo", "giraffe", "penguin"] { press(name) }; wait(0.8) }.last, "fail")
        XCTAssertEqual(heard(13) {}, [])
        // Little by little: one note after the other, never the same twice
        XCTAssertLessThanOrEqual(heard(12) { solve(12) }.filter { $0 == "step" }.count, 6)
        XCTAssertFalse(heard(53) { solve(53) }.contains("step"))
        XCTAssertTrue(heard(97) { solve(97) }.contains("win"))
        func purrs(_ seconds: Double) -> [String] {
            heard(97) { level.down(at(level.W / 2, level.H - 138)); wait(seconds); level.closed() }.filter { $0.contains("purr") }
        }
        // Left each time, which silences it
        XCTAssertEqual(purrs(1.5), ["level_97_purr_sleepy"])
        XCTAssertEqual(purrs(3.5), ["level_97_purr_sleepy", "level_97_purr_active"])
    }

    // MARK: Clues and the way out

    func testCluesComeOneAfterTheOther() {
        open(37)
        wait(59)
        XCTAssertNil(level.helpSign)
        wait(2)
        XCTAssertNotNil(level.helpSign)
        press("help")
        XCTAssertNotNil(level.question)
        press("stay")
        XCTAssertNil(level.clues)
        XCTAssertFalse(has(.nudge), "a no is no clue read")
        press("help")
        press("hint_yes")
        XCTAssertTrue(has(.nudge))
        XCTAssertEqual((find("clue") as! Text).text, text("hint_37_1"))
        (find("more") as! Link).onPress!()
        XCTAssertEqual((find("clue") as! Text).text, text("hint_37_1"))
        press("hint_yes")
        XCTAssertEqual((find("clue") as! Text).text, text("hint_37_2"))
        XCTAssertEqual((find("clue_before") as! Text).text, text("hint_37_1"), "the first one stays in sight")
        XCTAssertFalse(level.clues!.subviews.contains { $0 is Link })
    }

    /// Who leaves a level and comes back does not wait for its clues all over again, and finds those already read where they were.
    func testTheCluesAreThereForWhoComesBack() {
        open(37)
        wait(40)
        level.closed()
        game.play(37)
        wait(10)
        XCTAssertNil(level.helpSign)
        wait(15)
        press("help")
        press("hint_yes")
        game.play(37)
        wait(1)
        XCTAssertNil(level.question)
        XCTAssertEqual((find("clue") as! Text).text, text("hint_37_1"))
        (find("more") as! Link).onPress!()
        XCTAssertNotNil(level.question, "the second one was not read yet")
    }

    /// Nothing that helps lies on the bar, whether one clue is shown or both.
    func testTheCluesStayAboveTheBar() {
        for id in Levels.order where ![84, 100, 75].contains(id) {
            open(id)
            level.offerHelp()
            for _ in 1...2 {
                level.help()
                XCTAssertLessThan(level.clues!.frame.maxY, level.clueFloor + 10, "\(id)")
            }
        }
    }

    func testSkippingAsksFirst() {
        open(1)
        wait(91)
        press("help")
        press("hint_yes")
        press("skip")
        XCTAssertNotNil(level.question)
        press("stay")
        XCTAssertNil(level.question)
        XCTAssertEqual(game.progress.tokens, 1)
        press("skip")
        press("leave")
        XCTAssertEqual(game.progress.tokens, 0)
        XCTAssertEqual(level.id, 2)
    }

    /// Without a token, the game leads to the level that holds it, and tells when it comes back.
    func testTheWayToTheTokenLent() {
        open(1)
        game.progress.skip(1)
        game.play(2)
        wait(91)
        press("help")
        press("hint_yes")
        press("skip")
        press("go_to_level")
        XCTAssertEqual(level.id, 1)
        for _ in 0..<5 { press("key") }
        XCTAssertTrue(isWon)
        XCTAssertEqual(game.progress.tokens, 1)
    }

    /// The button on the icon wins its level again and again, but takes nobody there once it is won.
    func testTheIconWinsItsLevelPlayedAgain() {
        open(83)
        game.progress.win(83)
        func pass() { for _ in 0..<60 { level.advance(1.0 / 60) } }
        pass()
        XCTAssertLessThan(level.filled, 100)
        game.pressedOnIcon()
        pass()
        XCTAssertEqual((level as? AppShortcut)?.filled, 100)
        open(1)
        game.progress.win(83)
        game.pressedOnIcon()
        XCTAssertEqual(level.id, 1)
    }

    /// The way back is the level: no other one is shown, and leaving the game leads to the menu.
    func testTheLevelOfTheWayBackHasNoOther() {
        open(33)
        XCTAssertFalse(level.subviews.contains { $0 is BackSign || $0 is UIButton })
        level.slept()
        level.woke(after: 2)
        XCTAssertTrue(game.screen is Menu)
    }

    func testTheWayBackLeadsWhereTheLevelWasOpened() {
        open(1)
        (find("back") as! BackSign).onPress!()
        XCTAssertTrue(game.screen is Menu)
        game.show(LevelChoice(game))
        game.play(1)
        (find("back") as! BackSign).onPress!()
        XCTAssertTrue(game.screen is LevelChoice)
    }

    func testTheListIsFoundWhereItWasLeft() {
        func list() -> UIScrollView { game.show(LevelChoice(game)); return game.screen.subviews.first { $0 is UIScrollView } as! UIScrollView }
        open(1)
        Levels.order.forEach(game.progress.win)
        XCTAssertEqual(list().contentOffset.y, 0)
        (game.screen.subviews.first { $0 is UIScrollView } as! UIScrollView).contentOffset.y = 200
        game.play(83)
        XCTAssertEqual(list().contentOffset.y, 200, accuracy: 1)
        open(1)
        Levels.order.prefix(80).forEach(game.progress.win)
        let there = list().contentOffset.y
        (game.screen.subviews.first { $0 is UIScrollView } as! UIScrollView).contentOffset.y = 0
        game.progress.win(Levels.order[80])
        XCTAssertGreaterThanOrEqual(list().contentOffset.y, there, "a new level is shown")
    }

    func testTheListOfLevels() {
        func scroll(_ size: CGSize, won: Int) -> (UIScrollView, CGFloat) {
            open(1, size: size)
            Levels.order.prefix(won).forEach(game.progress.win)
            game.show(LevelChoice(game))
            let scroll = game.screen.subviews.first { $0 is UIScrollView } as! UIScrollView
            return (scroll, game.screen.H)
        }
        func tile(_ place: Int, _ scroll: UIScrollView) -> UIView { scroll.subviews.first { $0.accessibilityIdentifier == "level\(place)" }! }
        for size in [CGSize(width: 667, height: 375), CGSize(width: 1180, height: 820), CGSize(width: 820, height: 1180)] {
            let (new, _) = scroll(size, won: 0)
            XCTAssertEqual(new.contentOffset.y, 0)
            XCTAssertGreaterThan(tile(1, new).center.y - tile(1, new).bounds.height / 2, 0)
            for won in [9, 45, 72, 99, 100] {
                let (list, high) = scroll(size, won: won), seen = list.contentOffset.y...(list.contentOffset.y + high)
                XCTAssertGreaterThan(list.contentSize.height, tile(100, list).center.y + tile(100, list).bounds.height / 2)
                guard won < 100 else { XCTAssertEqual(list.contentOffset.y, 0); continue }
                XCTAssertTrue(seen.contains(tile(won + 1, list).center.y), "\(won) \(size)")
                if won >= 10 { XCTAssertTrue(seen.contains(tile(won + 1 - 10, list).center.y), "the row above \(won)") }
            }
        }
    }

    func testTheChoiceIsDimUntilALevelIsBehind() {
        open(1)
        game.hard.isOn = false
        func choice() -> Key { game.menu(); return search(game.screen, "levels") as! Key }
        XCTAssertFalse(choice().isEnabled)
        game.progress.skip(1)
        XCTAssertTrue(choice().isEnabled)
    }

    private func search(_ view: UIView, _ name: String) -> UIView? {
        view.accessibilityIdentifier == name ? view : view.subviews.lazy.compactMap { self.search($0, name) }.first
    }

    func testAForgottenPhoneIsNotStuck() {
        open(20)
        // Every touch empties the bar, so that the level goes on
        for _ in 0..<30 { wait(4); tap(at(300, 380)); level.felt([]) }
        XCTAssertGreaterThan(game.progress.searched(20), 110)
        open(1)
        wait(600)
        XCTAssertLessThan(game.progress.searched(1), 66)
        XCTAssertNil(level.question)
    }

    func testStuckIsAskedOnceAndForFreeWithoutAToken() {
        open(2)
        game.progress.skip(1)
        game.progress.search(2, for: 20 * 60)
        wait(12)
        XCTAssertNotNil(level.question)
        press("stay")
        wait(20)
        XCTAssertNil(level.question)
        level.offerHelp()
        press("help")
        press("hint_yes")
        press("skip")
        press("leave")
        XCTAssertEqual(game.progress.skipped[2], .free)
    }

    /// On the right note, but for the little way a finger slips as it leaves.
    func testTheSlideForgivesAFingerThatSlips() {
        for (slip, isEnough) in [(20, true), (-60, false)] as [(CGFloat, Bool)] {
            open(8)
            wait(0.5)
            let thumb = middle("thumb"), right = at(thumb.x + SliderStop.travel * 0.62, thumb.y)
            drag([thumb, right], in: 0.4, up: false)
            wait(isEnough ? 0.05 : 0.5)
            let grip = find("thumb") as! Grip
            grip.move(at(right.x + slip, right.y), clock)
            if !isEnough { wait(0.3) }
            grip.end(at(right.x + slip, right.y), clock)
            wait(0.3)
            XCTAssertEqual(isWon, isEnough)
        }
    }

    /// A stroke need not go from one side of the bar to the other.
    func testAShortStrokeCutsTheBar() {
        for (top, bottom) in [(-40, 5), (-5, 50), (30, -8)] as [(CGFloat, CGFloat)] {
            open(43)
            wait(0.3)
            let x = level.barLeft + level.barWidth * 0.63
            drag([at(x, level.barY + top), at(x, level.barY + bottom)], in: 0.1)
            wait(1.2)
            XCTAssertTrue(isWon, "\(top) to \(bottom)")
        }
    }
}
