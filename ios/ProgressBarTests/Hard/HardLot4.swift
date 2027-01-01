import XCTest
@testable import ProgressBar

/// The great redraw, lot 4: 68 46 52 39 54 43 38, and 74 21 57 33 6. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsLot4: [Int: String] = [
        68: "the hand of the tests taps nineteen bubbles in a second: that of a player has to slide"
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
            }
        ]
    }

    private func slide(_ from: String, _ to: String) { dragHard([middle(from), middle(to)], in: 0.7) }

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
}
