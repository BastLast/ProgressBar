import XCTest
@testable import ProgressBar

/// Lot A, keys and codes: 1 2 4 19 7 9 10 13 12 20 15 24 26 52 40 73 98 47 84 99. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsA: [Int: String] = [:]

    var hardA: [Int: () -> Void] {
        [
            // The sums first, all of them; then everybody in before the lamps are out
            7: {
                self.wait(1.5)
                let riders = (self.level as! ExactSum).riders, number = riders.last!
                for weight in Load.exact(riders.dropLast().map(\.weight), number.weight)[0] {
                    self.react()
                    self.pressHard(riders.first { $0.weight == weight }!.accessibilityIdentifier!)
                    self.wait(0.35)
                }
                self.wait(2.5)
            }
        ]
    }

    /// The first one in lights the lamps: with the wrong load when they are out, or with too many, it is a fall.
    func testTheLiftDoesNotWait() {
        openHard(7)
        wait(1.6)
        press("penguin")
        wait(5.5)
        XCTAssertEqual(falls, 0)
        wait(1.5)
        XCTAssertEqual(falls, 1, "the lamps are out")
        openHard(7)
        wait(1.6)
        for name in ["hippo", "giraffe", "turtle", "penguin", "eight"] { press(name) }
        wait(1.2)
        XCTAssertEqual(falls, 1, "an overload")
    }
}
