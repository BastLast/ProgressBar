import UIKit
import XCTest
@testable import ProgressBar

/// Levels won with the phone itself: moved, plugged in, left, its settings, its keyboard or its icon, and their likely mistakes.
extension SolveTests {
    private func write(_ typed: String) {
        let field = find("field") as! UITextField
        for end in 1...typed.count where !isWon {
            field.text = String(typed.prefix(end))
            field.sendActions(for: .editingChanged)
        }
    }

    /// The phone turned clockwise by so many degrees, as a wheel held in front of oneself.
    private func wheel(_ degrees: Double) -> Motion {
        let turn = degrees * .pi / 180
        return held(-sin(turn) * 0.9, cos(turn) * 0.9, 0.43)
    }

    /// A hand that knows nothing: it turns from side to side, trembling, stops where it feels the notch, and comes
    /// back more slowly when it went past it.
    private func crack(isFlat: Bool = false, at speed: Double, trembling: Double = 1, from start: Double = 0, for seconds: Double = 60) {
        let level = self.level as! SafeCracking
        var x = start, before = start, way = 1.0, pace = speed, time = 0.0, stopped = 0.0, bolts = 0
        while time < seconds && !isWon {
            time += 1.0 / 60
            if time > 1.0 {
                if level.lock.drawn > bolts { bolts = level.lock.drawn; pace = speed; way = -way }
                if level.lock.isOn {
                    stopped = 0.35
                } else if stopped > 0 {
                    stopped -= 1.0 / 60
                    if stopped <= 0 { way = -way; pace = max(4, pace * 0.6) }
                } else {
                    x += way * pace / 60
                    if (x - start) * way > 24 { way = -way }
                }
            }
            let hand = x + (sin(time * 38) * 0.4 + sin(time * 4) * 0.6) * trembling + .random(in: -0.3...0.3)
            var now = isFlat ? held(0, 0, 1) : wheel(hand)
            now.spin = isFlat ? -(hand - before) * 60 * .pi / 180 : 0
            before = hand
            wait(1.0 / 60) { _ in now }
        }
    }

    func solveWithThePhone(_ id: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch id {
        case 6:
            wait(1)
            window.overrideUserInterfaceStyle = window.traitCollection.userInterfaceStyle == .dark ? .light : .dark
            window.layoutIfNeeded()
            wait(1)
        case 11: wait(1); hold = held(-0.97, 0.1, 0.1); wait(1)
        case 14: sensors.plugged = true; wait(0.5); XCTAssertEqual(l.filled, 50); sensors.plugged = false; wait(0.5)
        case 16: wait(0.5); sensors.light = 0.9; wait(0.5)
        case 17: for _ in 0..<3 { sensors.onVolume?(1, false) }; XCTAssertEqual(l.filled, 45); sensors.onVolume?(1, true)
        case 18: wait(4) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (Int(t * 6) % 2 == 0 ? 2.4 : 0.8)) }
        case 21:
            sensors.near = true; wait(0.4); XCTAssertEqual(l.filled, 20); sensors.near = false; wait(0.4)
            let train = l as! WavingHand
            for window in 1..<5 {
                wait(1.6)
                let pane = train.pane(window)
                // A tap is no goodbye
                tap(pane); wait(0.3); XCTAssertEqual(l.filled, Double(window) * 20)
                l.down(pane); wait(0.9); l.up(pane)
            }
        case 23: wait(4) { t in Motion(heading: max(0, 150 - t * 80)) }
        case 25: hold.spin = -3; wait(3)
        case 27: hold = held(0, 0, -1); wait(2.5)
        case 28: hold = held(0.01, 0.02, 1); wait(3.5)
        case 29: wait(1); l.slept(); l.woke(after: 6)
        case 31: let field = find("frame") as! UITextField; field.text = String(repeating: "█", count: 20); field.sendActions(for: .editingChanged)
        case 33: for _ in 0..<3 { drag([at(l.whole.minX + 6, H / 2), at(l.whole.minX + 190, H / 2)]) }
        case 35:
            let level = l as! SecretSignals, key = find("key") as! Key
            for _ in 0..<3 where !isWon {
                while !level.isListening { wait(0.1) }
                for long in level.message { key.sendActions(for: .touchDown); wait(long ? 0.5 : 0.1); key.sendActions(for: .touchUpInside); wait(0.1) }
            }
        case 36: wait(4) { t in t.truncatingRemainder(dividingBy: 0.6) < 0.12 ? Motion(force: [0, 0.1, 0.1]) : Motion() }
        case 38:
            wait(8) { t in
                var now = Motion()
                let beat = t.truncatingRemainder(dividingBy: 6)
                for knock in [2.6, 2.95, 3.3] where beat > knock && beat < knock + 0.03 { now.force += [0, 0, 1.2] }
                return now
            }
        case 42: drag([at(W / 2, l.whole.minY + 8), at(W / 2, l.whole.minY + 260)]); wait(0.5)
        case 46: wait(12) { t in self.held(sin(t * .pi) * 0.35, 0.5, 0.8) }
        case 49: wait(0.5); write("12 petits chats !"); wait(0.6)
        case 50: wait(1); XCTAssertEqual(l.filled, 50); hold = held(0, -0.9, 0.3); wait(5)
        case 54:
            wait(30) { _ in
                let to = FakeSensors.wanted ?? .zero
                return self.held(-to.x * 0.4, to.y * 0.4, 0.8)
            }
        case 61: wait(1); hold = held(-0.9, 0.1, 0.35); wait(3)
        case 66:
            for (x, y, z) in [(0, 0.1, 1), (0.95, 0, 0.2), (0, 1, 0.1), (-1, 0.1, 0), (0.1, -0.9, 0.3), (0, 0.2, -0.95)] as [(Double, Double, Double)] {
                hold = held(x, y, z)
                wait(0.8)
            }
            wait(1)
        case 74:
            wait(0.5)
            hold = held(0, 0.98, 0.17)
            wait(1.2)
            press("key")
            wait(0.6)
        case 80:
            let goal = (l as! FloatingPieces).goal
            wait(0.5)
            if W > 800 {
                let by = goal * FloatingPieces.reach / 2
                drag([at(W / 2 - CGFloat(by.x), l.below - CGFloat(by.y)), at(W / 2 + CGFloat(by.x), l.below + CGFloat(by.y))], in: 0.6)
                wait(1.5)
            } else {
                let long = (0.5 * 0.5 + 0.87 * 0.87).squareRoot(), y = 0.5 / long, z = 0.87 / long
                let turn = (goal * goal).sum().squareRoot(), way = goal / turn * sin(turn * .pi / 180), kept = cos(turn * .pi / 180)
                wait(4) { t in
                    let shaken = sin(t * 50) * 0.01
                    return self.held(way.x + shaken, y * kept + z * way.y, z * kept - y * way.y)
                }
            }
        case 83: wait(1); game.pressedOnIcon(); XCTAssertTrue(level === l); wait(1)
        case 86:
            wait(0.5)
            hold = held(0, -0.95, 0.2)
            wait(1.2)
            // Each tap also blurs for an instant where the ground is
            wait(3) { t in
                var now = self.hold
                if t.truncatingRemainder(dividingBy: 0.4) < 0.03 { now.force += [0, 0.1, 0.4]; now.up.y = 0.1 }
                return now
            }
        case 89: crack(isFlat: W > 800, at: 20)
        case 99:
            wait(6)
            XCTAssertEqual(Int(l.filled), 99)
            game.menu()
            game.play(99)
            sensors.stopMotion()
            wait(2)
        default: return false
        }
        return true
    }

    var phoneMistakes: [Int: () -> Void] {
        [
            21: { self.wait(2); for turn in 0..<9 { self.swipe(turn % 2 == 0 ? 400 : -400); self.tap(self.at(self.level.W / 2 - 100 + CGFloat(turn) * 20, 250)); self.wait(0.3) } },
            38: { for _ in 0..<4 { self.wait(2) { _ in Motion() }; for _ in 0..<3 { self.tap(self.at(200, 300)) } } },
            46: { self.wait(12) { t in self.held(sin(t * 20) * 0.5, 0.5, 0.7) } },
            49: { self.write("123456"); self.wait(1); self.write("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"); self.wait(1) },
            61: { self.wait(1); self.sensors.near = true; self.wait(6) },
            66: {
                for x in stride(from: 40, to: self.level.W - 40, by: 30) { for y in [230, 285, 340] as [CGFloat] { self.tap(self.at(x, y)) } }
                for (x, y, z) in [(1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1)] as [(Double, Double, Double)] { self.hold = self.held(x, y, z); self.wait(1) }
            },
            74: { for _ in 0..<6 { self.drag([self.at(300, 100), self.at(300, 360)]); self.tap(self.at(self.level.W / 2, 60)); self.wait(0.3) } },
            80: {
                self.wait(0.5)
                let goal = (self.level as! FloatingPieces).goal * FloatingPieces.reach, from = self.at(self.level.W / 2, self.level.below)
                self.drag([from, self.at(from.x - CGFloat(goal.x), from.y - CGFloat(goal.y))], in: 0.6)
                self.wait(5)
            },
            83: { self.drag([self.middle("icon"), self.middle("icon")], in: 1); self.wait(3) },
            86: {
                // Not broken yet, and beside it is not on it
                let pig = self.at(self.level.W / 2, self.level.H - 90)
                for _ in 0..<19 { self.tap(pig); self.wait(0.12) }
                for _ in 0..<12 { self.tap(self.at(60, self.level.H - 60)); self.wait(0.1) }
                self.wait(5) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (Int(t * 8) % 2 == 0 ? 2.4 : 0.8)) }
                self.hold = self.held(0, -0.95, 0.2)
                self.wait(6)
            },
            89: {
                self.hold = self.wheel(0)
                self.wait(6) { t in self.wheel(sin(t * 5) * 0.8) }
                XCTAssertEqual(self.level.filled, 0, "held still")
                // From side to side without a stop, then round and round
                self.wait(14) { t in self.wheel(asin(sin(t)) * 2 / .pi * 25) }
                self.wait(14) { t in self.wheel(t * 40) }
                let y = self.level.barY + 126
                for _ in 0..<4 { self.drag([self.at(self.level.W / 2, y - 60), self.at(self.level.W / 2 + 60, y), self.at(self.level.W / 2, y + 60), self.at(self.level.W / 2 - 60, y)], in: 0.5) }
            },
            99: { for _ in 0..<20 { self.tap(self.at(300, 300)); self.wait(0.7) } }
        ]
    }

    func testAnyHandOpensTheSafe() {
        for (speed, trembling, start) in [(8, 0, 0), (20, 1, 0), (60, 1, 0), (20, 2.5, 0), (20, 1, 35), (20, 1, -90), (20, 1, 180)] as [(Double, Double, Double)] {
            for isFlat in [false, true] {
                open(89)
                crack(isFlat: isFlat, at: speed, trembling: trembling, from: start)
                XCTAssertTrue(isWon, "\(speed) degrees a second, trembling \(trembling), from \(start), flat: \(isFlat)")
            }
        }
    }

    func testGoingPastTheNotchCostsNothing() {
        open(89)
        let lock = (level as! SafeCracking).lock, notch = lock.notches[0]
        wait(1) { _ in self.wheel(0) }
        wait(0.25) { _ in self.wheel(notch) }
        // Well past it, but not so far that the safe would follow
        wait(1) { _ in self.wheel(notch > 0 ? min(notch * 2.2, 30) : max(notch * 2.2, -30)) }
        XCTAssertEqual((level as! SafeCracking).lock.drawn, 0)
        XCTAssertFalse(level.filled > 33)
        wait(1.2) { _ in self.wheel(notch) }
        XCTAssertEqual((level as! SafeCracking).lock.drawn, 1)
        XCTAssertGreaterThanOrEqual(level.filled, 33)
    }

    /// Who now lies on a sofa has the notches at hand again; and lying the phone down on the way changes nothing.
    func testTheSafeFollowsWhoSettlesElsewhere() {
        open(89)
        wait(1) { _ in self.wheel(0) }
        wait(1) { t in self.wheel(t * 90) }
        wait(4) { _ in self.wheel(90) }
        XCTAssertEqual((level as! SafeCracking).lock.middle, 90, accuracy: 1)
        wait(2) { _ in self.held(0, 0, 1) }
        wait(1) { _ in self.wheel(90) }
        XCTAssertEqual((level as! SafeCracking).lock.middle, 90, accuracy: 1)
        crack(at: 20, from: 90)
        XCTAssertTrue(isWon)
    }

    /// Leaving the whole game counts as well, a mere pause does not.
    func testTheJammedBarAndThePhone() {
        open(99)
        wait(6)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        wait(3)
        XCTAssertFalse(isWon)
        level.slept()
        level.woke(after: 1)
        wait(2)
        XCTAssertTrue(isWon)
        XCTAssertFalse(game.progress.isJammed)
    }

    /// Brought back by the system for a field that is no longer there, a keyboard would cover the keys for good.
    func testAKeyboardThatBelongsToNothingGoes() {
        open(1)
        let stray = UITextField()
        window.addSubview(stray)
        XCTAssertTrue(stray.becomeFirstResponder())
        NotificationCenter.default.post(name: UIResponder.keyboardDidShowNotification, object: nil)
        XCTAssertFalse(stray.isFirstResponder)
        // That of a field on the screen stays
        level.addSubview(stray)
        XCTAssertTrue(stray.becomeFirstResponder())
        NotificationCenter.default.post(name: UIResponder.keyboardDidShowNotification, object: nil)
        XCTAssertTrue(stray.isFirstResponder)
    }

    /// In a speedrun, turning it over at once must win over breaking it, even with ten blows a second.
    func testBreakingThePiggyBankIsSlower() {
        func seconds(_ first: () -> Void) -> Double {
            open(86)
            wait(0.5)
            let start = level.time
            first()
            hold = held(0, -0.95, 0.2)
            while !isWon && level.time - start < 20 {
                wait(0.05) { _ in
                    var now = self.hold
                    if self.level.time.truncatingRemainder(dividingBy: 0.25) < 0.03 { now.force += [0, 0.1, 0.4]; now.up.y = 0.1 }
                    return now
                }
            }
            return level.time - start
        }
        let shaken = seconds {}
        let broken = seconds {
            let pig = at(level.W / 2, level.H - 90)
            for _ in 0..<60 where (level as! PiggyBank).loose.isEmpty { tap(pig); wait(0.05) }
        }
        XCTAssertLessThan(shaken, 20)
        XCTAssertGreaterThan(broken, shaken + 0.3)
    }

    /// Who would rather break the piggy bank may.
    func testThePiggyBankBreaks() {
        open(86)
        wait(0.5)
        let pig = at(level.W / 2, level.H - 90)
        for _ in 0..<20 { tap(pig); wait(0.12) }
        wait(6)
        XCTAssertEqual(level.filled, 0, "the coins lie on the floor")
        for index in 0..<2 { drag([middle("coin\(index)"), at(level.W / 2, level.barY)], in: 0.4); wait(0.3) }
        XCTAssertEqual(level.filled, 0, "no finger takes them")
        XCTAssertFalse(isWon)
        hold = held(0, -0.95, 0.2)
        wait(2.5)
        XCTAssertTrue(isWon)
    }
}
