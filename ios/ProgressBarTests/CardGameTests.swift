import XCTest
@testable import ProgressBar

/// What the card of level 27 does besides being won, which is in SolveWithThePhone.
extension SolveTests {
    func testTheCardTurnsOverAsThePhoneDoes() {
        open(27)
        let card = level as! CardGame
        wait(0.5)
        XCTAssertEqual(card.turned, 0, accuracy: 1)
        var before = card.turned
        for degrees in [80.0, 65, 50] {
            let slope = degrees * .pi / 180
            hold = held(0, sin(slope), -cos(slope))
            wait(1)
            XCTAssertGreaterThan(card.turned, before + 10, "warmer at \(degrees)")
            XCTAssertEqual(level.filled, 0, "not face down yet")
            before = card.turned
        }
        hold = held(0, 0, -1)
        wait(0.8)
        XCTAssertGreaterThan(level.filled, 30)
        hold = Motion()
        wait(1.5)
        XCTAssertEqual(level.filled, 0, "shown again too soon")
    }

    func testNoFingerTurnsTheCard() {
        open(27)
        wait(0.5)
        let W = level.W, Y = level.barY
        for x in stride(from: 40, to: W, by: 40) {
            for y in [Y - 80, Y + 60, Y + 150] as [CGFloat] { drag([at(x, y), at(W - x, y + 30)]) }
        }
        XCTAssertEqual(level.filled, 0)
        XCTAssertEqual((level as! CardGame).turned, 0, accuracy: 1)
    }

    /// The next level waits for the phone to be up again, or for a while.
    func testTheWinIsSeen() {
        for up in [true, false] {
            open(27)
            hold = held(0, 0, -1)
            wait(2.5)
            XCTAssertTrue(isWon)
            let won = level
            func pass(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { sensors.onMotion?(hold, clock); level.advance(1 / 60) } }
            pass(2)
            XCTAssertTrue(level === won, "face down, nobody would see it go")
            if up { hold = Motion() }
            pass(up ? 1 : 1.7)
            XCTAssertTrue(level === won)
            pass(1.5)
            XCTAssertFalse(level === won)
        }
    }
}
