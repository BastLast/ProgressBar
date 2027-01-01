import XCTest
@testable import ProgressBar

/// The end of the game: 93 96 97 98 99 100, by their places. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins8 = [93: "that way knows the pattern without looking: what is harder is to learn it in four seconds"]

    var hard8: [Int: () -> Void] {
        [
            // The only way in five pours
            96: {
                self.wait(1.5)
                for (from, to) in [("glass5", "tank"), ("glass3", "glass5"), ("tank", "glass3"), ("glass3", "glass5"), ("glass5", "tank")] {
                    self.react()
                    self.pressHard(from)
                    self.react()
                    self.pressHard(to)
                    self.wait(1.9)
                }
            },
            // The cap off, the tube from its very end, and the cap back on
            95: {
                let paste = self.level as! Toothpaste
                self.wait(1.5)
                let cap = self.middle("cap"), y = paste.neck.y
                self.dragHard([cap, self.at(cap.x + 80, cap.y + 40)])
                self.wait(0.8)
                self.dragHard([self.at(self.level.W * 0.14, y), self.at(self.level.W * 0.71, y)], in: 0.8)
                self.waitFor(3) { paste.isToClose }
                self.react()
                self.dragHard([self.middle("cap"), paste.neck], in: 0.5)
                self.wait(0.5)
            },
            // Learnt in the light, then drawn
            93: {
                let phone = self.level as! GreasyPattern
                self.hold = self.held(0, 0, 1)
                self.wait(1)
                self.hold = self.held(0, 0.34, 0.94)
                self.wait(3)
                self.react()
                self.dragHard(phone.pattern.map(phone.spot), in: 2)
                self.hold = self.held(0, 0, 1)
                self.wait(0.6)
            },
            // One side, then at once the other
            87: {
                self.wait(1.5)
                for y in [self.level.whole.minY + 24, self.level.whole.maxY - 24] {
                    self.dragHard([self.at(self.level.W / 2, self.level.barY), self.at(self.level.W / 2, y)], in: 0.5)
                    self.react()
                }
            },
            // Left twice
            99: {
                for _ in 0..<2 {
                    self.wait(5)
                    self.game.menu()
                    self.game.climb()
                    self.sensors.stopMotion()
                }
                self.wait(3)
            }
        ]
    }

    func testHardLot8() { check(hard8, old: SolveTests.oldStillWins8) }

    /// One too many, another pattern, the middle of the tube, and the paste that goes back in: each is a fall, and only one.
    func testTheEndHasItsFalls() {
        openHard(96)
        wait(1.6)
        press("glass3"); press("tank"); wait(2)
        XCTAssertEqual(falls, 1, "it overflows")
        openHard(93)
        wait(1.6)
        drag([0, 1, 2].map((level as! GreasyPattern).spot)); wait(0.2)
        XCTAssertEqual(falls, 1, "another pattern")
        for start in [0.5, 0.14] as [CGFloat] {
            openHard(95)
            wait(1.6)
            let cap = middle("cap"), y = (level as! Toothpaste).neck.y
            drag([cap, at(cap.x + 80, cap.y + 40)]); wait(0.8)
            drag([at(level.W * start, y), at(level.W * 0.71, y)], in: 0.8)
            wait(start == 0.5 ? 0.2 : 5.5)
            XCTAssertEqual(falls, 1, "squeezed from \(start)")
        }
    }

    /// The mark is seen for four seconds in all, then never again.
    func testTheMarkIsWipedOff() {
        openHard(93)
        let phone = level as! GreasyPattern
        hold = held(0, 0, 1)
        wait(1)
        hold = held(0, 0.34, 0.94)
        wait(2)
        XCTAssertGreaterThan(phone.gleam, 0.5)
        wait(4)
        XCTAssertEqual(phone.gleam, 0)
        hold = held(0, 0, 1)
    }
}
