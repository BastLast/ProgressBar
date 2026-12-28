import XCTest
@testable import ProgressBar

extension SolveTests {
    func solveE(_ birth: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch birth {
        case 83: wait(1); game.pressedOnIcon(); XCTAssertTrue(level === l); wait(1)
        case 99:
            wait(6)
            XCTAssertEqual(Int(l.filled), 99)
            game.menu()
            game.play(99)
            sensors.stopMotion()
            wait(2)
        case 100:
            let last = l as! Level100
            for expected in Level100.Move.allCases where !isWon {
                XCTAssertEqual(last.move, expected)
                wait(0.3)
                switch expected {
                case .press: press("key")
                case .swipe: swipe(200)
                case .hold: (find("key") as! Key).isHighlighted = true; wait(1.5)
                case .number: press("number")
                case .stretch: last.stretched(1.2); last.stretched(1.8)
                case .volume: sensors.onVolume?(-1, false)
                case .stand: let before = hold; hold = held(-0.97, 0.1, 0.1); wait(0.3); hold = before
                case .nothing: wait(3)
                case .leak: let p = middle("hole"); l.down(p); wait(1.2); l.up(p)
                case .pour: drag([at(W / 2, l.barY), at(W / 2, l.barY + 90)]); XCTAssertFalse(isWon); drag([at(W / 2, l.barY), at(W / 2, l.barY + 185)])
                }
            }
        case 101:
            // Into the lower outer corners, then up to the holes
            let a = at(W * 0.25, l.barY + 60)
            drag([a, at(a.x - 400, a.y + 400)])
            let ball = middle("ball0"), wide = l.barWidth / 2 - 14, high = H - 24 - l.barY - 34
            drag([ball, at(W / 2 - 14 - wide * 0.6, l.barY + 34 + high * 0.42)])
            wait(0.6)
        case 102: let p = at(W / 2, H * 0.43 + 50 + 30); drag([p, at(p.x + 40, p.y)], in: 0.8); wait(1)
        default: return false
        }
        return true
    }

    var mistakesE: [Int: () -> Void] {
        [
            83: { self.drag([self.middle("icon"), self.middle("icon")], in: 1); self.wait(3) },
            99: { for _ in 0..<20 { self.tap(self.at(300, 300)); self.wait(0.7) } },
            101: {
                // One ball straight into its hole: the other one is elsewhere
                let ball = self.middle("ball0"), l = self.level, wide = l.barWidth / 2 - 14, high = l.H - 24 - l.barY - 34
                self.drag([ball, self.at(l.W / 2 - 14 - wide * 0.6, l.barY + 34 + high * 0.42)])
                XCTAssertEqual(l.filled, 50)
                self.wait(2)
            },
            102: { let p = self.at(self.level.W / 2, self.level.barY + 60); self.drag([p, self.at(p.x + 20, p.y)]); self.wait(3) }
        ]
    }

    /// Leaving the whole game counts as well, a mere pause does not.
    func testTheJammedBarAndThePhone() {
        open(99)
        wait(6)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        wait(3)
        XCTAssertFalse(isWon)
        level.slept()
        level.woke(after: 1)
        wait(2)
        XCTAssertTrue(isWon)
        XCTAssertFalse(game.progress.isJammed)
    }
}
