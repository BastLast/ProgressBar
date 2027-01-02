import XCTest
@testable import ProgressBar

/// The great redraw, lot 2. See HardHarness.
extension SolveTests {
    static let oldStillWinsLot2: [Int: String] = [
        16: "nothing harder there, on purpose: each phone has its own range, and light that changes by itself",
        26: "the test is told the melody: a player has to keep seven notes in mind",
        20: "nothing to do but wait, longer"
    ]

    var hardLot2: [Int: () -> Void] {
        [
            // Let go where the hole is, as it slides
            37: {
                let level = self.level as! MissingPiece
                self.wait(1.6)
                self.waitFor { abs(level.swing) > 146 }
                let side: CGFloat = level.swing > 0 ? 1 : -1
                self.dragHard([self.middle("piece"), self.at(level.W / 2 + side * 138, level.barY)], in: 0.4)
                self.wait(1.2)
            },
            15: {
                self.wait(1)
                for beat in 0..<24 {
                    self.pressHard(["right", "left", "left", "third", "third", "third"][beat % 6])
                    self.wait(0.3)
                }
            },
            // Both, but for the one that gets too far ahead
            24: {
                let level = self.level as! BothButtons, keys = ["left", "right"].map { self.find($0) as! Key }
                func hold(_ left: Bool, _ right: Bool) { keys[0].isHighlighted = left; keys[1].isHighlighted = right }
                while !self.isOver {
                    hold(true, true)
                    self.waitFor(6) { abs(level.leaning) > 6 }
                    hold(level.leaning < 0, level.leaning > 0)
                    self.waitFor(3) { abs(level.leaning) < 2 }
                }
            },
            26: {
                let level = self.level as! Melody
                for _ in 0..<3 where !self.isOver {
                    self.waitFor { level.isListening }
                    for singer in level.melody { self.pressHard("square\(singer)"); self.wait(0.35) }
                }
            },
            // There, back and there again
            45: {
                self.wait(1)
                let first = self.middle("note0"), last = self.middle("note6")
                self.dragHard([first, last, first, last], in: 1.2)
            },
            // Carried over its place, and let go as soon as it stands
            70: {
                let level = self.level as! LongBrick
                for _ in 0..<2 where !self.isOver {
                    self.wait(0.8)
                    let piece = self.middle("piece")
                    self.drag([piece, self.at(level.well, piece.y)], in: 0.4, up: false)
                    self.waitFor(4) { level.isReady }
                    if !self.isOver { self.drag([self.at(level.well, piece.y), self.at(level.well + 1, piece.y)], in: 0.05) }
                    self.wait(1.6)
                }
            },
            // As the number does
            18: {
                let level = self.level as! ShakePhone
                while !self.isOver {
                    self.waitFor { level.isTrembling }
                    var isStopping = 0.0
                    while !self.isOver, isStopping < 0.2 {
                        self.wait(0.1) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (t < 0.05 ? 2 : 0.8)) }
                        isStopping = level.isTrembling ? 0 : isStopping + 0.1
                    }
                }
            },
            17: {
                let level = self.level as! VolumeUp
                self.wait(1)
                for _ in 0..<7 where !self.isOver {
                    self.wait(0.5)
                    self.react()
                    self.sensors.onVolume?(level.isUp ? 1 : -1, false)
                }
            },
            // One end, then the other
            11: {
                let level = self.level as! StandUp
                self.wait(1)
                self.hold = self.held(-0.97, 0.1, 0.1)
                self.waitFor(8) { level.left == 1 }
                self.hold = Motion()
                self.wait(1)
                self.hold = self.held(0.97, 0.1, 0.1)
                self.wait(3)
            },
            16: { _ = self.solveWithThePhone(16) },
            20: { self.wait(29) },
            // Down and up again, before the wind
            42: {
                let level = self.level as! HiddenBar
                for _ in 0..<3 {
                    self.waitFor { level.calmFor > 2 }
                    self.dragHard([self.at(level.W / 2, 12), self.at(level.W / 2, 262)], in: 0.3)
                    self.wait(1.3)
                }
            }
        ]
    }

    func testHardLot2() { check(hardLot2, old: SolveTests.oldStillWinsLot2) }

    /// A button held down repeats: it was pressed once.
    func testAVolumeButtonHeldDown() {
        openHard(17)
        wait(1.6)
        let way = (level as! VolumeUp).isUp ? 1 : -1
        for _ in 0..<12 { sensors.onVolume?(way, false); wait(0.1) }
        XCTAssertEqual(falls, 0)
        XCTAssertEqual(level.filled, 100 / 7, accuracy: 0.1)
    }

    /// A hand takes its time to stop.
    func testTheShakingThatStopsLate() {
        openHard(18)
        let level = level as! ShakePhone
        wait(1.6)
        waitFor { !level.isTrembling }
        wait(0.6) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (Int(t * 10) % 2 == 0 ? 2.4 : 0.8)) }
        wait(0.3)
        XCTAssertEqual(falls, 0)
    }

    /// Each of these is told before, and costs a fall.
    func testWhatIsAFallInLot2() {
        func lose(_ id: Int, _ why: String, _ play: () -> Void) {
            openHard(id)
            wait(1.6)
            play()
            XCTAssertEqual(falls, 1, "\(id): \(why)")
        }
        lose(37, "beside the hole") {
            let level = level as! MissingPiece
            waitFor { level.swing > 140 }
            drag([middle("piece"), at(level.W / 2 - 100, level.barY)])
        }
        lose(15, "out of rhythm") { for name in ["right", "right"] { press(name); wait(0.2) } }
        lose(15, "too slow") { press("right"); wait(1.1) }
        lose(24, "never let go") { for name in ["left", "right"] { (find(name) as! Key).isHighlighted = true }; wait(8) }
        lose(26, "a wrong note") {
            let level = level as! Melody
            waitFor { level.isListening }
            press("square\((level.melody[0] + 1) % 4)")
        }
        lose(70, "let go lying") { wait(0.7); let piece = middle("piece"); drag([piece, at(piece.x - 90, piece.y)]); wait(1) }
        lose(18, "shaken while it is calm") {
            let level = level as! ShakePhone
            waitFor { !level.isTrembling }
            wait(0.9) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (Int(t * 6) % 2 == 0 ? 2.4 : 0.8)) }
        }
        lose(17, "the wrong way") { sensors.onVolume?((level as! VolumeUp).isUp ? -1 : 1, false) }
        lose(17, "too late") { sensors.onVolume?((level as! VolumeUp).isUp ? 1 : -1, false); wait(2.6) }
        lose(11, "down before it left") { hold = held(-0.97, 0.1, 0.1); wait(1); hold = Motion(); wait(0.3) }
        lose(20, "touched") { tap(middle("key")) }
        lose(42, "in the wind") {
            let level = level as! HiddenBar
            waitFor { level.calmFor < 0 }
            drag([at(level.W / 2, 12), at(level.W / 2, 262)])
        }
    }
}
