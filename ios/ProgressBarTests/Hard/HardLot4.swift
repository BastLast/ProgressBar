import XCTest
@testable import ProgressBar

/// The great redraw, lot 4: 68 46 52 39 54 43 38, and 74 21 57 33 6. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsLot4: [Int: String] = [
        68: "the hand of the tests taps nineteen bubbles in a second: that of a player has to slide",
        6: "nothing harder there, on purpose: twice into the settings of the phone would be a chore",
        54: "the slope the tests are told goes round the holes of the mole: testTheMoleHasDugOtherHoles goes straight"
    ]

    var hardLot4: [Int: () -> Void] {
        [
            // A slide along each row, then the one of the number
            68: {
                self.react()
                self.slide("bubble0", "bubble9")
                self.slide("bubble18", "bubble10")
                self.wait(0.2)
                self.react()
                self.tapHard(self.middle("loop"))
            },
            46: { self.wait(22) { t in self.held(sin(t * .pi) * 0.35, 0.5, 0.8) } },
            52: {
                let padlock = self.level as! NumberPadlock
                self.wait(1.6)
                self.react()
                for (index, digit) in padlock.code.enumerated() {
                    let shown = (self.find("digit\(index)") as! Key).title
                    for _ in 0..<(digit.wholeNumberValue! - Int(shown)! + 10) % 10 { self.pressHard("digit\(index)"); self.wait(0.18) }
                }
                self.wait(0.5)
            },
            39: {
                let tape = self.level as! TapeMeasure
                self.pressHard("brake")
                for mark in tape.marks {
                    let hook = self.middle("hook")
                    self.dragHard([hook, self.at(tape.barLeft + 100 + mark * tape.most, hook.y)], in: 0.6)
                    self.wait(0.3)
                    self.react()
                }
            },
            54: {
                self.wait(55) { _ in
                    let to = FakeSensors.wanted ?? .zero
                    return self.held(-to.x * 0.4, to.y * 0.4, 0.8)
                }
            },
            // Where it comes back, which is where it is the slowest
            43: {
                let level = self.level as! SliceBar
                self.waitFor { level.content > 0.696 }
                let x = level.barLeft + (level.content + 0.005) * level.barWidth
                self.dragHard([self.at(x, level.barY - 60), self.at(x, level.barY + 60)], in: 0.1)
                self.wait(1.2)
            },
            38: {
                let door = self.level as! KnockKnock
                for _ in 0..<2 {
                    self.waitFor { door.isListening }
                    for _ in 0..<door.asked { self.wait(0.4) { t in t < 0.04 ? Motion(force: [0, 0.5, 2.07]) : Motion() } }
                    self.wait(1.5)
                }
            },
            // Up, down again, and up
            74: {
                self.wait(0.5)
                for turn in 0..<3 {
                    self.hold = turn % 2 == 0 ? self.held(0, 0.98, 0.17) : Motion()
                    self.wait(1.3)
                    self.react()
                    self.pressHard("key")
                    self.wait(0.7)
                }
            },
            21: {
                let train = self.level as! WavingHand
                for window in 0..<5 {
                    self.waitFor { train.isAwaited }
                    let pane = train.pane(window)
                    self.dragHard([pane, pane], in: 0.95)
                    self.wait(0.1)
                }
            },
            // A little at a time, between two visits of the bird
            57: {
                let level = self.level as! SlowSnail
                for _ in 0..<9 where !self.isOver {
                    self.waitFor { level.safeFor > 2.4 }
                    let snail = self.middle("snail")
                    self.drag((0...9).map { self.at(snail.x + level.barWidth * 0.28 * CGFloat($0) / 9, snail.y) }, in: 1.8)
                }
            },
            33: {
                let level = self.level as! GoBack
                for _ in 0..<3 {
                    self.waitFor { !level.isUp }
                    self.waitFor { level.isUp }
                    self.drag([self.at(level.whole.minX + 6, level.H / 2), self.at(level.whole.minX + 190, level.H / 2)])
                }
                self.wait(0.5)
            },
            6: { _ = self.solveWithThePhone(6) }
        ]
    }

    private func slide(_ from: String, _ to: String) { dragHard([middle(from), middle(to)], in: 0.7) }

    /// A finger jumps as it takes the snail: that is not hurrying it. Nothing else is forgiven, not even at first.
    func testTheSnailIsTaken() {
        for isHurried in [false, true] {
            openHard(57)
            wait(1.6)
            let snail = find("snail") as! Grip, p = middle("snail"), jump = level.barWidth * 0.05
            snail.start(p, clock)
            snail.move(at(p.x + jump, p.y), clock)
            wait(0.1)
            for step in 1...6 where isHurried { snail.move(at(p.x + jump * CGFloat(step + 1), p.y), clock); wait(1 / 60) }
            wait(0.3)
            XCTAssertEqual(falls, isHurried ? 1 : 0)
            if !isHurried { XCTAssertEqual(level.filled, 0, accuracy: 0.1, "a jump is no way to go") }
        }
    }

    /// The phone is put down, or hits something: that is over at once.
    func testAJoltDoesNotWakeTheSloth() {
        openHard(46)
        wait(1.6)
        for _ in 0..<3 { wait(0.03) { _ in Motion(force: [0, 2, 1]) }; wait(0.3) }
        XCTAssertEqual(falls, 0)
    }

    /// A hand on the window before theirs waits for it; once theirs has gone, it is too late.
    func testTheHandThatComesFirst() {
        openHard(21)
        let train = level as! WavingHand
        level.down(train.pane(0))
        waitFor { train.isAwaited }
        XCTAssertEqual(falls, 0)
        wait(0.9)
        XCTAssertEqual(level.filled, 20)
    }

    /// Straight to the flag, there is a hole of the mole.
    func testTheMoleHasDugOtherHoles() {
        openHard(54)
        wait(1.6)
        let golf = level as! CameraHole
        wait(20) { _ in
            let to = golf.straight
            return self.held(-to.x * 0.4, to.y * 0.4, 0.8)
        }
        XCTAssertGreaterThan(falls, 0)
    }

    func testHardLot4() { check(hardLot4, old: SolveTests.oldStillWinsLot4) }

    /// Tapped one by one, at the pace of a hand, the first ones are back before the last one is flat.
    func testTheBubblesSwellAgain() {
        openHard(68)
        wait(0.5)
        for index in 0..<19 { press("bubble\(index)"); wait(0.25) }
        XCTAssertLessThan(level.filled, 95)
        wait(4)
        XCTAssertEqual(level.filled, 0)
        XCTAssertEqual(falls, 0)
    }

    /// The number that changes is enough: a wrong code only makes the shackle hold, as in the game.
    func testAWrongCodeIsNoFall() {
        openHard(52)
        wait(1.6)
        press("digit0")
        wait(4)
        XCTAssertEqual(falls, 0)
    }

    /// A phone that bounces under the knuckles has not been knocked twice.
    func testAKnockThatRebounds() {
        openHard(38)
        let door = level as! KnockKnock
        for _ in 0..<2 {
            waitFor { door.isListening }
            for _ in 0..<door.asked { wait(0.4) { t in t < 0.04 || t > 0.11 && t < 0.15 ? Motion(force: [0, 0.5, 2.07]) : Motion() } }
            wait(1.5)
        }
        wait(0.5)
        XCTAssertEqual(falls, 0)
        XCTAssertTrue(isWon)
    }

    /// Each of these is told before, and costs a fall.
    func testWhatIsAFallInLot4() {
        func lose(_ id: Int, _ why: String, _ play: () -> Void) {
            openHard(id)
            wait(1.6)
            play()
            XCTAssertEqual(falls, 1, "\(id): \(why)")
        }
        lose(46, "shaken") { wait(0.5) { _ in Motion(force: [0, 2, 1]) } }
        lose(39, "without the brake") { let hook = middle("hook"); drag([hook, at(hook.x + 200, hook.y)]); wait(0.2) }
        lose(43, "too far") { let x = level.barLeft + level.barWidth * 0.9; drag([at(x, level.barY - 60), at(x, level.barY + 60)]) }
        lose(38, "one too many") {
            let door = level as! KnockKnock
            waitFor { door.isListening }
            for _ in 0...door.asked { wait(0.4) { t in t < 0.04 ? Motion(force: [0, 0.5, 2.07]) : Motion() } }
        }
        lose(21, "nobody behind the pane") { let train = level as! WavingHand; waitFor { train.isAwaited }; waitFor { !train.isAwaited }; level.down(train.pane(0)); wait(0.8) }
        lose(57, "under the bird") {
            let snail = level as! SlowSnail
            waitFor { snail.safeFor > 2.4 }
            let from = middle("snail")
            drag((0...17).map { at(from.x + level.barWidth * 0.5 * CGFloat($0) / 17, from.y) }, in: 3.4)
        }
        lose(33, "the barrier down") {
            let road = level as! GoBack
            waitFor { road.isUp }
            waitFor { !road.isUp }
            drag([at(level.whole.minX + 6, level.H / 2), at(level.whole.minX + 190, level.H / 2)])
        }
    }
}
