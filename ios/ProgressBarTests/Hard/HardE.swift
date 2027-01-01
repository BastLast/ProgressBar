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
            if !isRash { waitFor { !cat.isWatched } }
            runMouse(way)
            wait(1.5)
            XCTAssertEqual(falls, 1, isRash ? "it was about to look" : "into the cat")
        }
    }
}
