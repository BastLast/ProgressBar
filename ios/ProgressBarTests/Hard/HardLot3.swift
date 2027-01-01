import XCTest
@testable import ProgressBar

/// The third lot of the great redraw: 79 62 63 44 81 50 59, and 23 34 28 22 14. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins3: [Int: String] = [:]

    var hard3: [Int: () -> Void] {
        [
            79: {
                let trapezes = (self.level as! RubberBand).trapezes, W = self.level.W, y = self.level.barY
                self.wait(1)
                while !self.isOver {
                    let from = self.near(self.at(W / 2 + trapezes.home, y))
                    self.react()
                    self.level.down(from)
                    // Follows the ring, a little late, then lets go
                    for step in 1...40 where !self.isOver {
                        self.level.move(self.at(from.x, from.y + trapezes.depth * CGFloat(step) / 40))
                        self.wait(0.02)
                    }
                    self.level.move(self.at(from.x, from.y + trapezes.depth + self.near(.zero).y))
                    self.wait(0.05)
                    self.level.up(from)
                    self.wait(2)
                }
            },
            62: {
                let pond = self.level as! PondReflection
                self.wait(0.6)
                while !self.isOver {
                    // Where it was when the hand made up its mind
                    let to = pond.ghost
                    self.react()
                    self.tapHard(self.at(self.level.W / 2 + to.x, self.level.barY + to.y))
                    self.wait(1.1)
                }
            },
            63: {
                self.wait(0.5)
                while !self.isOver {
                    self.react()
                    self.dragHard([self.middle("corner"), self.at(self.level.W / 2, self.level.H / 2)], in: 0.5)
                    self.wait(0.8)
                }
            }
        ]
    }

    func testHardLot3() { check(hard3, old: SolveTests.oldStillWins3) }

    func testTheTrapezes() {
        for depth in [0.45, 1.6] as [CGFloat] {
            openHard(79)
            let trapezes = (level as! RubberBand).trapezes, from = at(level.W / 2 + trapezes.home, level.barY)
            wait(2)
            level.down(from)
            level.move(at(from.x, from.y + trapezes.depth * depth))
            wait(0.2)
            level.up(from)
            wait(0.6)
            XCTAssertEqual(falls, 1, depth < 1 ? "too weak" : "too strong")
        }
    }

    func testAGhostIsNotToBeMissed() {
        openHard(62)
        wait(2)
        let to = (level as! PondReflection).ghost
        tap(at(level.W / 2 + to.x, level.barY - to.y))
        XCTAssertEqual(falls, 0, "the water only ripples")
        tap(at(level.W / 2 + to.x + 90, level.barY + to.y))
        XCTAssertEqual(falls, 1)
    }

    func testAPinnedCornerIsTorn() {
        openHard(63)
        wait(2)
        let corner = middle("corner"), W = level.W, H = level.H
        // Across from the loose one, a pin holds
        drag([at(W - corner.x, H - corner.y), at(W - corner.x, H - corner.y + 8)])
        XCTAssertEqual(falls, 0)
        drag([at(W - corner.x, H - corner.y), at(W / 2, H / 2)])
        XCTAssertEqual(falls, 1)
    }
}
