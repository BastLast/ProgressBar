import XCTest
@testable import ProgressBar

/// Plays every level, with a hand and a phone that are not real but go through the same code: its own clock, so
/// that the sixty of them take a few seconds.
final class SolveTests: XCTestCase {
    var window: GameWindow!
    var game: Game!
    var sensors: FakeSensors!
    private var clock = 1000.0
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
    func wait(_ seconds: Double, _ how: ((Double) -> Motion)? = nil) {
        var time = 0.0
        while time < seconds - 0.001 && !isWon {
            time += 1.0 / 60
            clock += 1.0 / 60
            sensors.onMotion?(how?(time) ?? hold, clock)
            level.advance(1.0 / 60)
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

    private func solve(_ id: Int) {
        let l = level, W = l.W, H = l.H
        switch id {
        case 1: for _ in 0..<5 { press("key") }
        case 2: for turn in 0..<8 { press(turn % 2 == 0 ? "left" : "right") }
        case 3: for _ in 0..<5 { press("key"); wait(1) }
        case 4: for _ in 0..<5 { swipe(200); wait(0.4) }
        case 5: for _ in 0..<16 { press("key"); wait(0.1) }
        case 6:
            wait(1)
            window.overrideUserInterfaceStyle = window.traitCollection.userInterfaceStyle == .dark ? .light : .dark
            window.layoutIfNeeded()
            wait(1)
        case 7: press("key58"); press("key42")
        case 8:
            let thumb = middle("thumb")
            drag([thumb, at(thumb.x + 320 * 0.8, thumb.y)])
        case 9: for _ in 0..<12 { press("key"); wait(0.2) }
        case 10: for turn in 0..<6 { swipe(turn % 2 == 0 ? 200 : -200); wait(0.2) }
        case 11: wait(1); hold = held(-0.97, 0.1, 0.1); wait(1)
        case 12: (find("key") as! Key).isHighlighted = true; wait(4)
        case 13:
            for index in 0..<3 {
                var best = (-1.0, 0)
                for turn in 0..<10 { if l.filled > best.0 { best = (l.filled, turn) }; press("digit\(index)") }
                for _ in 0..<best.1 { press("digit\(index)") }
            }
        case 14: sensors.plugged = true; wait(0.5); XCTAssertEqual(l.filled, 50); sensors.plugged = false; wait(0.5)
        case 15: for beat in 0..<12 { press(beat % 3 == 0 ? "right" : "left") }
        case 16: wait(0.5); sensors.light = 0.9; wait(0.5)
        case 17: for _ in 0..<3 { sensors.onVolume?(1, false) }; XCTAssertEqual(l.filled, 45); sensors.onVolume?(1, true)
        case 18: wait(4) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (Int(t * 6) % 2 == 0 ? 2.4 : 0.8)) }
        case 19: for _ in 0..<5 { press("number") }
        case 20: wait(4); tap(at(W / 2, H - 20)); XCTAssertEqual(l.filled, 0); wait(9)
        case 21:
            sensors.near = true; wait(0.4); XCTAssertEqual(l.filled, 20); sensors.near = false; wait(0.4)
            for _ in 0..<4 { swipe(400); wait(0.3) }
        case 22: l.filled = 100 // Two fingers: played by the interface tests
        case 23: wait(4) { t in Motion(heading: max(0, 150 - t * 80)) }
        case 24: (find("left") as! Key).isHighlighted = true; (find("right") as! Key).isHighlighted = true; wait(3)
        case 25: hold.spin = -3; wait(3)
        case 26:
            let level = l as! Melody
            for _ in 0..<3 where !isWon {
                while !level.isListening { wait(0.1) }
                for square in level.melody { press("square\(square)"); wait(0.1) }
            }
        case 27: hold = held(0, 0, -1); wait(2.5)
        case 28: hold = held(0.01, 0.02, 1); wait(3.5)
        case 29: wait(1); l.slept(); l.woke(after: 6)
        case 31: let field = find("frame") as! UITextField; field.text = String(repeating: "█", count: 20); field.sendActions(for: .editingChanged)
        case 32:
            let level = l as! MinuteStrike
            level.now = { Date(timeIntervalSince1970: 1_800_000_030) }
            wait(0.2); press("key"); XCTAssertFalse(isWon)
            level.now = { Date(timeIntervalSince1970: 1_800_000_060) }
            wait(0.2); press("key")
        case 33: for _ in 0..<5 { drag([at(l.whole.minX + 6, H / 2), at(l.whole.minX + 190, H / 2)]) }
        case 34: drag([at(l.barLeft + l.barWidth, l.barY), at(l.barLeft, l.barY)], in: 0.5)
        case 35:
            let level = l as! SecretSignals, key = find("key") as! Key
            for _ in 0..<3 where !isWon {
                while !level.isListening { wait(0.1) }
                for long in level.message { key.sendActions(for: .touchDown); wait(long ? 0.5 : 0.1); key.sendActions(for: .touchUpInside); wait(0.1) }
            }
        case 36: wait(4) { t in t.truncatingRemainder(dividingBy: 0.6) < 0.12 ? Motion(force: [0, 0.1, 0.1]) : Motion() }
        case 37: drag([middle("piece"), at(W / 2 + 12, l.barY - 8)]); wait(0.6)
        case 38:
            wait(8) { t in
                var now = Motion()
                let beat = t.truncatingRemainder(dividingBy: 3.9)
                for knock in [2.6, 2.95, 3.3] where beat > knock && beat < knock + 0.03 { now.force += [0, 0, 1.2] }
                return now
            }
        case 41:
            for hole in [0.35, 0.62, 0.86] as [CGFloat] {
                wait(2)
                let p = at(l.barLeft + l.barWidth * hole, l.barY)
                l.down(p); wait(1.2); l.up(p)
            }
            wait(2)
        case 42: drag([at(W / 2, l.whole.minY + 8), at(W / 2, l.whole.minY + 260)]); wait(0.5)
        case 43: let x = l.barLeft + l.barWidth * 0.63; drag([at(x, l.barY - 60), at(x, l.barY + 60)]); wait(1.2)
        case 44: drag([middle("weight"), at(W - 90, 100)], in: 0.8); wait(4)
        case 46: wait(12) { t in self.held(sin(t * .pi) * 0.35, 0.5, 0.8) }
        case 50: wait(1); XCTAssertEqual(l.filled, 50); hold = held(0, -0.9, 0.3); wait(5)
        case 52: for (index, digit) in String(l.place).enumerated() { for _ in 0..<digit.wholeNumberValue! { press("digit\(index)") } }; wait(0.5)
        case 53: let p = middle("umbrella"); drag([p, at(p.x, p.y - 90)]); wait(6)
        case 54:
            wait(30) { _ in
                let to = FakeSensors.wanted ?? .zero
                return self.held(-to.x * 0.4, to.y * 0.4, 0.8)
            }
        case 58:
            let level = l as! WrongClock
            level.now = { Date(timeIntervalSince1970: 1_800_000_000) }
            let dial = level.middle, parts = Calendar.current.dateComponents([.hour, .minute], from: level.now())
            // The long hand, round and round until the right hour, then the right minute
            let wanted = "\(parts.hour! % 12 == 0 ? 12 : parts.hour! % 12):" + String(format: "%02d", parts.minute!)
            func minutes(_ text: String) -> Int { let p = text.split(separator: ":").map { Int($0)! }; return p[0] % 12 * 60 + p[1] }
            let shown = minutes((find("reading") as! Text).text!), turns = Double((minutes(wanted) - shown + 720) % 720) / 60
            let from = Double(shown % 60) / 60 * 2 * .pi
            let path = (0...Int(turns * 12) + 1).map { step -> CGPoint in
                let angle = from + min(Double(step) / 12, turns) * 2 * .pi
                return at(dial.x + CGFloat(sin(angle)) * 110, dial.y - CGFloat(cos(angle)) * 110)
            }
            drag(path, in: 3); wait(2)
        case 60: for _ in 0..<3 {
            let ball = middle("ball"), hoop = at(l.number.frame.maxX - 34, l.number.center.y)
            drag([ball, at(ball.x + (hoop.x - ball.x) * 0.3, ball.y + (hoop.y - ball.y) * 0.3)], in: 0.09); wait(2.5)
        }
        case 61: wait(1); hold = held(-0.9, 0.1, 0.35); wait(3)
        case 62: for (x, y) in [(0.24, 54), (0.14, 100), (0.33, 76)] as [(CGFloat, CGFloat)] { tap(at(W * x, l.barY - y)); wait(0.4) }
        case 63: let corner = middle("corner"); drag([at(corner.x + 20, corner.y + 20), at(W * 0.3, H * 0.3)], in: 0.5); wait(1)
        case 65:
            // The finger goes less far than the arrow
            var tip = at(W * 0.2, l.below - 50)
            for button in [at(W * 0.76, l.below), at(W * 0.27, l.below + 20), at(W * 0.55, l.below - 20)] {
                let far = at((button.x - tip.x) / 1.3, (button.y - tip.y) / 1.3), start = at(far.x > 0 ? 100 : W - 100, 100)
                drag([start, at(start.x + far.x, start.y + far.y)]); tap(at(W / 2, 60)); wait(0.2)
                tip = button
            }
        case 71:
            wait(0.5)
            XCTAssertEqual(l.filled, 59)
            drag([middle("digit0"), at(middle("digit1").x + 10, middle("digit1").y)]); wait(0.5)
            XCTAssertEqual(l.filled, 95)
            drag([middle("digit0"), at(W * 0.7, l.barY)]); wait(0.5)
        case 72:
            let ball = find("ball") as! Grip
            ball.start(ball.center, clock)
            var x = ball.center.x, before = 0.0
            for _ in 0..<2000 where !isWon {
                wait(1.0 / 60)
                if l.filled < before { x = ball.center.x }
                before = l.filled
                if (l as! ShutEye).isShut { x = min(x + 6, W); ball.move(at(x, l.barY), clock) }
            }
        case 73: for _ in 0..<6 { press("left") }
        case 81:
            func push() { drag([middle("plug"), at(W * 0.52, l.barY + 46)]); wait(0.6) }
            push(); press("plug"); push(); XCTAssertFalse(isWon); press("plug"); push()
        case 85: for index in 0..<2 { drag([middle("zero\(index)"), at(W / 2 + 140, l.barY + 34)]); wait(0.3) }
        case 90: swipe(-200); wait(4)
        case 91: let end = at(W / 2 + 210, l.barY + 150); drag([end, at(end.x + 60, end.y + 50)]); wait(1)
        case 97:
            let y = H - 138
            drag([at(W / 2 + 150, y), at(W / 2 + 200, y - 30), at(W / 2 + 150, y - 60), at(W / 2 + 200, y - 90), at(W / 2 + 150, y - 130),
                  at(W / 2 + 200, 80), at(W / 2 + 140, 60), at(W / 2 + 200, 80), at(W / 2 + 140, 60), at(W / 2 + 200, 80)], in: 5)
        default: if !solveA(id) && !solveB(id) && !solveC(id) && !solveD(id) && !solveE(id) { XCTFail("No one knows how to win \(id)") }
        }
    }

    func testEveryLevelIsWon() {
        play([CGSize(width: 667, height: 375), CGSize(width: 956, height: 440), CGSize(width: 1180, height: 820)])
    }

    /// An iPad held upright, half and a third of its screen, a window as flat as can be and the smallest one.
    func testEveryLevelIsWonInAnyWindow() {
        play([CGSize(width: 820, height: 1180), CGSize(width: 590, height: 820), CGSize(width: 375, height: 820), CGSize(width: 1180, height: 340), CGSize(width: 320, height: 320)])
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
        let wrongs: [Int: () -> Void] = [
            2: { for _ in 0..<9 { self.press("left") } },
            4: { for _ in 0..<9 { self.swipe(-200); self.wait(0.4) } },
            38: { for _ in 0..<4 { self.wait(2) { _ in Motion() }; for _ in 0..<3 { self.tap(self.at(200, 300)) } } },
            46: { self.wait(12) { t in self.held(sin(t * 20) * 0.5, 0.5, 0.7) } },
            52: { for _ in 0..<7 { self.press("digit0"); self.wait(2) } },
            53: { let p = self.middle("umbrella"); self.drag([p, self.at(p.x + 150, p.y)]); self.wait(10) },
            60: { let ball = self.middle("ball"); for _ in 0..<2 { self.drag([ball, self.at(ball.x - 40, ball.y - 70)], in: 0.09); self.wait(3) } },
            61: { self.wait(1); self.sensors.near = true; self.wait(6) },
            62: { for _ in 0..<9 { self.tap(self.at(self.level.W * 0.24, self.level.barY + 54)) } },
            65: { for _ in 0..<9 { self.tap(self.at(self.level.W * 0.76, self.level.below)); self.wait(0.3) } },
            71: {
                // Too soon, then the wrong one, then there and back
                for digit in ["digit0", "digit1"] { self.drag([self.middle(digit), self.at(300, self.level.barY)]); self.wait(0.5) }
                XCTAssertEqual(self.level.filled, 59)
                for _ in 0..<2 {
                    self.press("digit0"); self.press("digit1"); self.wait(0.5)
                    XCTAssertEqual(self.level.filled, 95)
                    self.drag([self.middle("digit1"), self.at(300, self.level.barY)]); self.wait(0.5)
                    XCTAssertEqual(self.level.filled, 95)
                    self.press("digit1"); self.press("digit0"); self.wait(0.5)
                    XCTAssertEqual(self.level.filled, 59)
                }
            },
            73: { for turn in 0..<12 { self.press(turn % 2 == 0 ? "left" : "right") } },
            90: { for _ in 0..<5 { self.swipe(200); self.wait(5) } },
            91: { for _ in 0..<6 { let p = self.at(self.level.W / 2 - 90, self.level.barY + 60); self.drag([p, self.at(p.x - 90, p.y)]) } }
        ]
        for (id, mistake) in [wrongs, mistakesA, mistakesB, mistakesC, mistakesD, mistakesE].flatMap({ $0 }) {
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
        wait(9)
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
        // The door knocks at 0.8, 1.06 and 1.32 seconds, then again 3.9 later; the phone feels each a little after
        wait(9) { t in
            let since = (t - 0.8).truncatingRemainder(dividingBy: 3.9)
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
        XCTAssertEqual(heard(20) { wait(9) }, ["win"])
    }

    func testWhatIsHeardInALevel() {
        XCTAssertEqual(heard(5) { wait(3) }, [])
        XCTAssertEqual(heard(1) { wait(0.1); press("key") }, ["press", "step"])
        XCTAssertEqual(heard(7) { wait(0.1); press("key58"); press("key58") }.last, "fail")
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
        wait(89)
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
        (level.clues!.subviews.compactMap { $0 as? HelpSign }.first)!.onPress!()
        XCTAssertEqual((find("clue") as! Text).text, text("hint_37_1"))
        press("hint_yes")
        XCTAssertEqual((find("clue") as! Text).text, text("hint_37_2"))
        XCTAssertTrue(level.clues!.subviews.compactMap { $0 as? HelpSign }.isEmpty)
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
}
