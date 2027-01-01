import XCTest
@testable import ProgressBar

/// Levels won by pressing the right thing, the right number of times, or by leaving it alone, and their likely mistakes.
extension SolveTests {
    private func popAll() { for index in 0..<19 { press("bubble\(index)"); wait(0.05) } }

    func solveByPressing(_ id: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch id {
        case 1: for _ in 0..<5 { press("key") }
        case 2: for turn in 0..<8 { press(turn % 2 == 0 ? "left" : "right") }
        case 3: for _ in 0..<5 { press("key"); wait(1) }
        case 5: for _ in 0..<16 { press("key"); wait(0.1) }
        // The best two, then the number itself
        case 7:
            for name in ["hippo", "giraffe", "eight"] { press(name); wait(1) }
            XCTAssertFalse(isWon, "the lift is on its way")
            wait(1.5)
        case 9: for _ in 0..<12 { press("key"); wait(0.2) }
        case 12: (find("key") as! Key).isHighlighted = true; wait(4)
        case 13:
            for index in 0..<3 {
                var best = (-1.0, 0)
                for turn in 0..<10 { if l.filled > best.0 { best = (l.filled, turn) }; press("digit\(index)") }
                for _ in 0..<best.1 { press("digit\(index)") }
            }
            // It whistles first
            wait(1.2)
        case 19: for _ in 0..<5 { press("number") }
        case 20: wait(4); tap(at(W / 2, H - 20)); XCTAssertEqual(l.filled, 0); wait(0.9); XCTAssertEqual(l.filled, 0, "a second of calm first"); wait(10)
        case 24: (find("left") as! Key).isHighlighted = true; (find("right") as! Key).isHighlighted = true; wait(3)
        case 40:
            for _ in 0..<3 { press("bottom"); wait(0.2) }
            // It has changed queue
            wait(1)
            for _ in 0..<3 { press("top"); wait(0.2) }
        case 41:
            for hole in [0.35, 0.62, 0.86] as [CGFloat] {
                wait(2.2)
                let p = at(l.barLeft + l.barWidth * hole, l.barY)
                l.down(p); wait(1.2); l.up(p)
            }
            wait(2)
        case 47: for piece in [0, 2, 3] { press("piece\(piece)"); wait(0.2) }; wait(0.5)
        case 52: for (index, digit) in String(l.place).enumerated() { for _ in 0..<digit.wholeNumberValue! { press("digit\(index)") } }; wait(0.5)
        case 62: for (x, y) in [(0.24, 54), (0.14, 100), (0.33, 76)] as [(CGFloat, CGFloat)] { tap(at(W * x, l.barY - y)); wait(0.4) }
        case 64: for _ in 0..<12 { tap(at(W * 0.8, l.below)); wait(0.15) }
        case 68: popAll(); XCTAssertEqual(l.filled, 95); wait(0.5); press("loop")
        case 73: for _ in 0..<5 { press((find("left") as! Key).title == "−" ? "left" : "right") }
        case 75: wait(5); press("stuck"); wait(0.6)
        case 77:
            let level = l as! BlindSearch
            for _ in 0..<2 where !isWon {
                let spot = level.spot
                l.down(self.at(W / 2, H - 60)); wait(0.3); l.move(spot); wait(1); l.up(spot)
                wait(0.5)
            }
        case 84: for _ in 0..<5 { wait(0.4); press("help") }; XCTAssertFalse(isWon, "the ship is on its way"); wait(3)
        default: return false
        }
        return true
    }

    var pressingMistakes: [Int: () -> Void] {
        [
            2: { for _ in 0..<9 { self.press("left") } },
            // Every set of the three animals, and everybody at once; the last one leaves the right two waiting
            7: {
                let animals = ["hippo", "giraffe", "penguin"]
                for set in [[0], [1], [2], [0, 2], [1, 2], [0, 1, 2], [0, 1]] {
                    for name in set { self.press(animals[name]); self.wait(0.7) }
                    self.wait(2)
                    if set.count < 3 && set != [0, 1] { for name in set { self.press(animals[name]) }; self.wait(0.8) }
                }
                self.wait(6)
                self.tap(self.at(self.level.W - 120, self.level.H - 120))
                XCTAssertEqual(self.level.filled, 92)
            },
            40: {
                for _ in 0..<15 { self.press("top"); self.wait(0.3) }
                for turn in 0..<14 { self.press(turn % 2 == 0 ? "bottom" : "top"); self.wait(0.15) }
                for _ in 0..<15 { self.press("bottom"); self.wait(0.3) }
            },
            47: { self.press("piece0"); self.press("piece4"); self.wait(1) },
            52: { for _ in 0..<7 { self.press("digit0"); self.wait(2) } },
            62: { for _ in 0..<9 { self.tap(self.at(self.level.W * 0.24, self.level.barY + 54)) } },
            64: {
                for _ in 0..<5 { self.tap(self.at(self.level.W * 0.8, self.level.below)); self.wait(1) }
                for _ in 0..<9 { self.tap(self.at(self.level.W * 0.2, self.level.below)); self.wait(0.2) }
                self.drag([self.at(self.level.barLeft + 5, self.level.barY), self.at(self.level.W - 80, self.level.barY)])
            },
            68: { self.popAll(); self.popAll(); self.wait(3) },
            73: {
                for _ in 0..<14 { self.press("left") }
                for _ in 0..<6 { self.press((self.find("left") as! Key).title == "+" ? "left" : "right") }
            },
            75: { self.wait(5); self.press("again"); self.wait(5); for x in 3..<9 { self.tap(self.at(self.level.W / 2 - 200 + CGFloat(x) * 50, 100)); self.wait(0.2) } },
            77: { for _ in 0..<3 { for x in stride(from: 60, to: self.level.W - 40, by: 60) { for y in [240, 290, 340] as [CGFloat] { self.tap(self.at(x, y)); self.wait(0.05) } } } },
            84: {
                // The castaway, the palm tree, the ship, the sea, the number: a joke each
                let l = self.level, right = l.barLeft + l.barWidth
                for (x, y) in [(right - 84, l.barY + 20), (right - 18, l.barY - 30), (l.barLeft + 44, l.barY - 14), (l.W / 2, l.below), (l.W / 2, l.barY / 2), (200, 300)] {
                    for _ in 0..<5 { self.tap(self.at(x, y)); self.wait(0.3) }
                }
            }
        ]
    }
}
