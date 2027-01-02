import XCTest
@testable import ProgressBar

/// Lot D, the phone in the hand: 18 11 23 28 74 27 25 50 46 38 66 61 89 80 21 22 55 35. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsD: [Int: String] = [:]

    var hardD: [Int: () -> Void] {
        [
            27: {
                let card = self.level as! CardGame
                self.wait(0.6)
                while !self.isOver {
                    self.hold = self.held(0, 0, -1)
                    self.waitFor(8) { card.buzz.late != nil }
                    // The time to turn it, and to look
                    self.wait(0.4)
                    self.hold = Motion()
                    self.wait(0.5)
                    self.react()
                }
            }
        ]
    }

    /// Shown before the buzz, the card is only to be laid down again; left after it, it is stolen.
    func testTheBuzz() {
        openHard(27)
        let card = level as! CardGame
        wait(1.6)
        for _ in 0..<3 {
            hold = held(0, 0, -1)
            wait(2.3)
            XCTAssertNil(card.buzz.late, "he never plays that soon")
            hold = Motion()
            wait(1.2)
            XCTAssertEqual(level.filled, 0, accuracy: 0.1)
        }
        XCTAssertEqual(falls, 0)
        hold = held(0, 0, -1)
        waitFor(8) { card.buzz.late != nil }
        XCTAssertFalse(isWon, "the card is still to be shown")
        wait(1.3)
        XCTAssertEqual(falls, 1, "stolen")
    }
}
