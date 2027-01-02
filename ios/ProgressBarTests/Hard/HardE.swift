import XCTest
@testable import ProgressBar

/// Lot E, the phone and its system, and the finale: 17 16 14 6 33 31 29 83 49 64 32 56 90 92 75 65 100. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsE: [Int: String] = [:]

    var hardE: [Int: () -> Void] {
        [
            // As soon as the cat has shut its eye again
            90: {
                let cat = self.level as! AroundTheScreen
                for way in [-200, 200, -200, 200] as [CGFloat] {
                    self.waitFor { cat.isWatched }
                    self.waitFor { !cat.isWatched }
                    self.runMouse(way)
                }
                self.wait(2.3)
            },
            56: {
                // By small touches, the eyes on the dial: neither too cold to pop, nor over the mark
                let p = self.at(self.level.W / 2, self.level.H - 60), pan = self.level as! Popcorn
                self.wait(0.5)
                while !self.isOver && !pan.isQuiet {
                    pan.down(p)
                    self.waitFor(4) { pan.heat > 0.9 || pan.isQuiet }
                    pan.up(p)
                    self.waitFor(2) { pan.heat < 0.72 || pan.isQuiet }
                }
                self.wait(1)
            }
        ]
    }

    private func runMouse(_ way: CGFloat) { let y = level.barY - 50, x = level.W / 2; dragHard([at(x - way / 2, y), at(x + way / 2, y)], in: 0.15) }

    func testTheCatSeesWhoRuns() {
        for (isRash, way) in [(true, -200), (false, 200)] as [(Bool, CGFloat)] {
            openHard(90)
            let cat = level as! AroundTheScreen
            wait(1.6)
            waitFor { !cat.isWatched }
            waitFor { cat.isWatched }
            if isRash { wait(0.6) } else { waitFor { !cat.isWatched } }
            runMouse(way)
            wait(1.5)
            XCTAssertEqual(falls, 1, isRash ? "it was about to look" : "into the cat")
        }
        // Begun while it still snored, or hardly later
        openHard(90)
        let cat = level as! AroundTheScreen
        waitFor { cat.isWatched }
        runMouse(-200)
        wait(2)
        XCTAssertEqual(falls, 0, "a run already begun has the time to end")
        XCTAssertEqual(level.filled, 25)
    }

    /// Smoke says it well before, and letting go in time costs nothing.
    func testThePanGetsTooHot() {
        openHard(56)
        let pan = level as! Popcorn, p = at(level.W / 2, level.H - 60)
        wait(0.5)
        pan.down(p)
        wait(2.6)
        XCTAssertGreaterThan(pan.heat, 1)
        XCTAssertEqual(falls, 0, "a moment over the mark is forgiven")
        pan.up(p)
        wait(2)
        XCTAssertEqual(falls, 0)
        pan.down(p)
        wait(4)
        XCTAssertEqual(falls, 1, "but not to hold on")
    }
}
