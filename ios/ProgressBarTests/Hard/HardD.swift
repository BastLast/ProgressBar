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
                    self.waitFor(5) { card.hands.late != nil }
                    // The time to turn it, and to look
                    self.wait(0.4)
                    self.hold = Motion()
                    self.wait(0.5)
                    self.react()
                }
            }
        ]
    }

    /// Shown before the buzz, a hand is only to be played again; left after it, the card is stolen, but not without warning.
    func testTheThreeHands() {
        openHard(27)
        let card = level as! CardGame
        wait(1.6)
        for _ in 0..<4 {
            hold = held(0, 0, -1)
            wait(0.7)
            XCTAssertNil(card.hands.late, "no hand is that short")
            hold = Motion()
            wait(0.7)
            XCTAssertEqual(level.filled, 0, accuracy: 0.1)
        }
        hold = held(0, 0, -1)
        waitFor(3) { card.hands.late != nil }
        XCTAssertEqual(level.filled, 100 / 3, accuracy: 0.1)
        wait(1.5)
        XCTAssertEqual(falls, 0)
        hold = Motion()
        wait(3)
        XCTAssertEqual(level.filled, 100 / 3, accuracy: 0.1, "a hand won is won")
        hold = held(0, 0, -1)
        waitFor(3) { card.hands.late != nil }
        wait(1.8)
        XCTAssertEqual(falls, 1, "stolen")
        XCTAssertFalse(isWon)
    }
}
