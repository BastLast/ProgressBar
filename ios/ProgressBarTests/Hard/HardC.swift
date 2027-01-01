import XCTest
@testable import ProgressBar

/// Lot C, strokes and patience: 45 42 53 62 57 41 51 59 43 68 60 72 48 82 93 94 77 97 54 63 102. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsC: [Int: String] = [:]

    var hardC: [Int: () -> Void] {
        [
            51: {
                // Over the magnet of below, under that of above, close by both; then the same from the other end
                self.wait(0.5)
                self.react()
                for side in [-1, 1] as [CGFloat] { self.windBetweenTheMagnets(side, 38); self.wait(0.3); self.react() }
            }
        ]
    }

    /// From one end to the middle, this far from the straight way at each magnet.
    private func windBetweenTheMagnets(_ side: CGFloat, _ wide: CGFloat) {
        let end = level.barWidth / 2 - 8, first = side < 0 ? -wide : wide
        dragHard([(1, 0), (0.66, first), (0.33, -first), (-0.02, 0)].map { at(level.W / 2 + side * end * $0.0, level.barY + $0.1) }, in: 1.5)
    }

    func testTheMagnets() {
        openHard(51)
        wait(2)
        let end = level.barWidth / 2 - 8, W = level.W, y = level.barY
        // Too wide, it runs dry; no fall, and it may be tried again
        for side in [-1, 1] as [CGFloat] { windBetweenTheMagnets(side, 90); wait(0.3) }
        XCTAssertEqual(falls, 0)
        XCTAssertFalse(isWon)
        // Nor does a dry pen fall on them
        drag([at(W / 2, y), at(W / 2 + end * 0.66, y)])
        XCTAssertEqual(falls, 0)
        drag([at(W / 2 - end, y), at(W / 2 - end * 0.5, y)])
        XCTAssertEqual(falls, 1, "straight into the first one")
    }
}
