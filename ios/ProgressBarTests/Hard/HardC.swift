import XCTest
@testable import ProgressBar

/// Lot C, strokes and patience: 45 42 53 62 57 41 51 59 43 68 60 72 48 82 93 94 77 97 54 63 102. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsC: [Int: String] = [:]

    var hardC: [Int: () -> Void] {
        [
            53: {
                let umbrella = self.level as! Umbrella, p = self.at(self.level.W / 2, self.level.barY + 40)
                while !self.isOver {
                    if !umbrella.isBowl { self.react(); self.dragHard([p, self.at(p.x, p.y - 150)], in: 0.4); continue }
                    self.waitFor { umbrella.isWarned || !umbrella.isBowl }
                    guard umbrella.isWarned, !self.isOver else { continue }
                    // Into the wind, until it has gone by
                    umbrella.down(self.near(p))
                    umbrella.move(self.near(self.at(p.x + umbrella.wind * 75, p.y)))
                    self.waitFor { !umbrella.isWarned }
                    umbrella.up(p)
                }
            },
            41: {
                let pipe = self.level as! LeakyBar
                while !self.isOver {
                    self.waitFor { pipe.trouble != nil }
                    guard let hole = pipe.trouble, !self.isOver else { continue }
                    pipe.down(self.near(self.at(self.level.W / 2 + pipe.x(hole), self.level.barY)))
                    self.waitFor { !hole.isOpen && hole.loose == 0 }
                    pipe.up(.zero)
                }
            },
            51: {
                // Over the magnet of below, under that of above, close by both; then the same from the other end
                self.wait(0.5)
                self.react()
                for side in [-1, 1] as [CGFloat] { self.windBetweenTheMagnets(side, 38); self.wait(0.3); self.react() }
            }
        ]
    }

    /// Leaned the wrong way, or not at all, the wind turns it back; and a bowl that leans spills.
    func testTheWindTurnsTheUmbrellaBack() {
        openHard(53)
        let umbrella = level as! Umbrella, p = at(level.W / 2, level.barY + 40)
        drag([p, at(p.x, p.y - 150)], in: 0.4)
        XCTAssertTrue(umbrella.isBowl)
        waitFor { umbrella.isWarned }
        XCTAssertTrue(umbrella.isBowl, "warned first")
        umbrella.down(p)
        umbrella.move(at(p.x - umbrella.wind * 75, p.y))
        wait(1.6)
        XCTAssertFalse(umbrella.isBowl)
        XCTAssertEqual(falls, 0, "the fuse is punishment enough")
    }

    /// There is room between what holds and what spills.
    func testALeaningBowlKeepsItsWater() {
        openHard(53)
        let umbrella = level as! Umbrella, p = at(level.W / 2, level.barY + 40)
        drag([p, at(p.x, p.y - 150)], in: 0.4)
        waitFor { umbrella.isWarned }
        umbrella.down(p)
        umbrella.move(at(p.x + umbrella.wind * 60, p.y))
        wait(1.6)
        XCTAssertTrue(umbrella.isBowl)
        XCTAssertEqual(abs(umbrella.lean), 12, accuracy: 0.5)
        XCTAssertLessThan(abs(umbrella.lean), umbrella.spills)
    }

    /// What nobody tightens bursts again, and the bar goes down to it.
    func testTheClampsWorkLoose() {
        openHard(41)
        let pipe = level as! LeakyBar
        func mend() {
            waitFor { pipe.trouble != nil }
            guard let hole = pipe.trouble else { return }
            pipe.down(at(level.W / 2 + pipe.x(hole), level.barY))
            waitFor { !hole.isOpen }
            pipe.up(.zero)
        }
        mend()
        mend()
        waitFor { pipe.holes.contains { $0.loose > 0 } }
        let high = pipe.level
        XCTAssertFalse(pipe.holes[0].isOpen, "it trembles first")
        wait(2.5)
        XCTAssertTrue(pipe.holes[0].isOpen)
        wait(1)
        XCTAssertLessThan(pipe.level, high + 10)
        XCTAssertEqual(falls, 0)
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
