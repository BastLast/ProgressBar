import XCTest
@testable import ProgressBar

/// Lot 5 of the great redraw: 58 40 65 85 92 49 64, and 25 30 102 32 29 31. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins5: [Int: String] = [:]

    var hard5: [Int: () -> Void] {
        [
            // All of it backwards, and no click before the arrow is there
            65: {
                let mouse = self.level as! MouseArrow
                self.wait(1.5)
                while !self.isOver {
                    self.react()
                    for _ in 0..<6 {
                        let far = self.at((mouse.key.x - mouse.tip.x) / mouse.faster, (mouse.key.y - mouse.tip.y) / mouse.faster)
                        if hypot(far.x, far.y) < 12 { break }
                        let start = self.at(self.level.W / 2 - far.x / 2, 250 - far.y / 2)
                        self.dragHard([start, self.at(start.x + far.x, start.y + far.y)], in: 0.3)
                        self.wait(0.45)
                    }
                    self.tapHard(self.at(self.level.W / 2, 60))
                    self.wait(0.5)
                }
            },
            // The sign goes by, on its way
            85: {
                let sign = self.level as! TwoZeros
                for index in 0..<2 {
                    self.waitFor { sign.one < 60 && sign.one > -140 }
                    self.dragHard([self.middle("zero\(index)"), self.at(self.level.W / 2 + sign.one + 90, self.level.barY + 90)], in: 0.3)
                    self.wait(0.4)
                }
            },
            // Two touches to skip, then one each time enough has come
            64: {
                let video = self.level as! VideoBar, right = self.at(self.level.W * 0.8, self.level.below)
                while !self.isOver {
                    self.waitFor { video.loaded - video.filled >= 11 || video.loaded == 100 }
                    self.tapHard(right); self.wait(0.15); self.tapHard(right)
                    while video.loaded - video.filled >= 11 || video.loaded == 100, !self.isOver { self.wait(0.2); self.tapHard(right) }
                    self.wait(0.7)
                }
            },
            // At the pace seen before the house, whatever it is
            92: {
                let street = self.level as! BehindTheWall
                // Counted rather than seen, so nobody is late, but never quite right
                let late = self.trembles * 0.2
                while street.reached < 100 + min(0, late) * 25, !self.isOver { self.wait(1 / 60) }
                if late > 0 { self.wait(late) }
                self.pressHard("key")
                self.wait(1)
            }
        ]
    }

    /// How far a hand of flesh is from what it means to do, from -1 to 1; 0 for the sure one.
    private var trembles: Double { Double(near(.zero).x) / 6 }

    func testHardLot5() { check(hard5, old: SolveTests.oldStillWins5) }
}
