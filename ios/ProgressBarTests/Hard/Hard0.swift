import XCTest
@testable import ProgressBar

/// The first five, one of each kind: a small rule, numbers, a trap for the memory, a long rule with objects, nothing.
extension SolveTests {
    static let oldStillWins0 = [36: "nothing harder there, on purpose: nobody must be invited to throw a phone"]

    var hard0: [Int: () -> Void] {
        [
            3: {
                for _ in 0..<5 {
                    self.waitFor { self.find("key").alpha == 1 }
                    self.pressHard("key")
                    self.wait(0.1)
                }
            },
            5: { while !self.isOver { self.pressHard("key"); self.wait(.random(in: 0.13...0.17, using: &SolveTests.dice)) } },
            76: {
                let lock = self.level as! UnlockedPadlock
                self.waitFor { !lock.isLoose }
                self.waitFor { lock.isLoose }
                let shackle = self.middle("shackle")
                self.dragHard([shackle, self.at(shackle.x, shackle.y - 80)], in: 0.15)
                self.wait(1)
            },
            86: {
                let pig = self.at(self.level.W / 2, self.level.H - 90), bank = self.level as! PiggyBank
                self.wait(0.5)
                for _ in 0..<28 { self.tapHard(pig); self.wait(0.2) }
                self.wait(2)
                // The button over the side, then all the rest at once
                self.react()
                let button = self.middle(PiggyBank.button)
                self.dragHard([button, self.at(button.x, button.y - 30), self.at(button.x < self.level.W / 2 ? 20 : self.level.W - 20, button.y - 30)], in: 0.4)
                self.waitFor(3) { bank.loose.count == 5 }
                self.hold = self.held(0, -0.95, 0.2)
                self.wait(3)
            },
            36: { self.wait(4) { t in t.truncatingRemainder(dividingBy: 0.6) < 0.12 ? Motion(force: [0, 0.1, 0.1]) : Motion() } }
        ]
    }

    /// Tipped with the button still there, or carried to the bar, it is a fall; the coins cannot be carried.
    func testTheTrouserButton() {
        func broken() -> PiggyBank {
            openHard(86)
            wait(0.5)
            for _ in 0..<28 { tap(at(level.W / 2, level.H - 90)); wait(0.2) }
            wait(2)
            return level as! PiggyBank
        }
        XCTAssertEqual(broken().loose.count, 6)
        hold = held(0, -0.95, 0.2)
        wait(3)
        XCTAssertEqual(falls, 1, "all at once")
        XCTAssertFalse(isWon)
        _ = broken()
        drag([middle(PiggyBank.button), at(level.W / 2, level.barY)], in: 0.4)
        wait(0.2)
        XCTAssertEqual(falls, 1, "carried")
        let pig = broken()
        for coin in pig.loose.map(\.coin) where coin.accessibilityIdentifier != PiggyBank.button { drag([coin.center, at(level.W / 2, level.barY)], in: 0.4); wait(0.3) }
        XCTAssertEqual(pig.loose.count, 6, "no finger takes the coins")
        XCTAssertFalse(isWon)
        XCTAssertEqual(falls, 0)
    }

    func testTheLockedPadlock() {
        openHard(76)
        let lock = level as! UnlockedPadlock
        waitFor { lock.isLoose }
        waitFor { !lock.isLoose }
        drag([middle("shackle"), at(middle("shackle").x, middle("shackle").y - 80)])
        XCTAssertEqual(falls, 1, "whoever pulls falls")
        // No code opens it
        openHard(76)
        wait(0.5)
        for (digit, presses) in [(2, 9), (3, 1)] { for _ in 0..<presses { press("digit\(digit)"); wait(0.1) } }
        wait(2)
        XCTAssertFalse(isWon)
        XCTAssertEqual(falls, 0)
    }
}
