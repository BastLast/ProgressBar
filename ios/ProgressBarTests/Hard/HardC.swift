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
}
