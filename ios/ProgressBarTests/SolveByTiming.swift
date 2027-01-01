import XCTest
@testable import ProgressBar

/// Levels won by moving at the right moment, and their likely mistakes.
extension SolveTests {
    func solveByTiming(_ id: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch id {
        case 15: for beat in 0..<12 { press(beat % 3 == 0 ? "right" : "left") }
        case 26:
            let level = l as! Melody
            for _ in 0..<3 where !isWon {
                while !level.isListening { wait(0.1) }
                for square in level.melody { press("square\(square)"); wait(0.1) }
            }
        case 32:
            let level = l as! MinuteStrike
            level.now = { Date(timeIntervalSince1970: 1_800_000_030) }
            wait(0.2); press("key"); XCTAssertFalse(isWon)
            level.now = { Date(timeIntervalSince1970: 1_800_000_058) }
            wait(2.6); press("key"); XCTAssertFalse(isWon)
            // Seeing stars, he strikes nothing, but never for so long that the minute is lost
            level.now = { Date(timeIntervalSince1970: 1_800_000_059) }
            wait(1); press("key"); XCTAssertFalse(isWon)
            wait(1.6)
            // From one second before to one after
            level.now = { Date(timeIntervalSince1970: 1_800_000_059) }
            wait(0.2); XCTAssertEqual(l.bar.value, 100); press("key")
        case 56:
            let level = l as! Popcorn, p = at(W / 2, H - 60)
            level.down(p); wait(3); level.up(p); wait(0.5)
            level.down(p)
            for _ in 0..<200 where !level.isQuiet { wait(0.1) }
            wait(0.5); XCTAssertFalse(isWon)
            level.up(p); wait(0.7)
        case 72:
            let ball = find("ball") as! Grip
            ball.start(ball.center, clock)
            var x = ball.center.x, before = 0.0
            for _ in 0..<2000 where !isWon {
                wait(1.0 / 60)
                if l.filled < before { x = ball.center.x }
                before = l.filled
                if (l as! ShutEye).isShut { x = min(x + 6, W); ball.move(at(x, l.barY), clock) }
            }
        case 92:
            let level = l as! BehindTheWall
            press("key")
            XCTAssertFalse(isWon)
            wait(1.5)
            while level.reached < 97 && !level.isFallen { wait(1.0 / 60) }
            press("key")
            wait(1)
        default: return false
        }
        return true
    }

    var timingMistakes: [Int: () -> Void] {
        [
            56: {
                let p = self.at(300, 300)
                // Let go while it pops, it stops there
                self.level.down(p); self.wait(3); self.level.up(p); self.wait(6)
                XCTAssertLessThan(self.level.filled, 90)
                self.level.down(p); self.wait(12); self.level.up(p); self.wait(3)
                for _ in 0..<5 { self.tap(p); self.wait(0.3) }
            },
            92: { for _ in 0..<6 { self.wait(2.6); self.press("key") } }
        ]
    }
}
