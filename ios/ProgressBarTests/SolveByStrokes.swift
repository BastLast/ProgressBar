import XCTest
@testable import ProgressBar

/// Levels won by a movement of the finger on the bar or across the screen, and their likely mistakes.
extension SolveTests {
    /// From one end of the bar to the other, at these heights.
    private func scratch(_ heights: StrideTo<CGFloat>) {
        for y in heights { drag([at(level.barLeft + 10, y), at(level.barLeft + level.barWidth - 10, y)], in: 0.5) }
    }

    /// Pulls the road towards oneself, that many times.
    private func pullRoad(_ times: Int) {
        let H = level.H
        for _ in 0..<times { drag([at(level.W * 0.7, H * 0.45), at(level.W * 0.7, H - 30)], in: 0.35); wait(0.2) }
    }

    func solveByStrokes(_ id: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch id {
        case 4: for _ in 0..<5 { swipe(200); wait(0.4) }
        case 8:
            let thumb = middle("thumb")
            drag([thumb, at(thumb.x + SliderStop.travel * 0.62, thumb.y)])
        case 10: for turn in 0..<6 { swipe(turn % 2 == 0 ? 200 : -200); wait(0.2) }
        case 22: l.filled = 100 // Two fingers: played by the interface tests
        case 34: drag([at(l.barLeft + l.barWidth, l.barY), at(l.barLeft, l.barY)], in: 0.5); wait(0.7)
        case 43: let x = l.barLeft + l.barWidth * (l.isHard ? 0.63 : (l as! SliceBar).content + 0.02); drag([at(x, l.barY - 60), at(x, l.barY + 60)]); wait(1.2)
        case 45: wait(1); drag([middle("note0"), middle("note6")], in: 0.4); wait(0.1)
        case 48: scratch(stride(from: l.barY - 30, to: 24, by: -26)); wait(3)
        case 51:
            let a = middle("dot0"), b = middle("dot1")
            // The pen is dry long before the other end, and there is as much ink there
            drag([a, b], in: 0.6); wait(0.6)
            XCTAssertFalse(isWon)
            XCTAssertEqual(l.filled, 60, accuracy: 3)
            drag([b, at((a.x + b.x) / 2, a.y + 20)], in: 0.5); wait(0.6)
        case 55:
            wait(1.6)
            for _ in 0..<5 where !isWon { let p = at(W / 2, H / 2); tap(p); wait(0.1); tap(p); wait(0.7) }
            wait(0.5)
        case 57:
            // Slowly, in small steps, with a rest halfway
            for share in [0.5, 0.6] as [CGFloat] {
                let from = middle("snail")
                drag((0...30).map { at(from.x + l.barWidth * share * CGFloat($0) / 30, from.y) }, in: 6)
                wait(0.5)
            }
        // Straight, in a lob and too flat: no hand aims better than that
        case 60: for askew in [0, 0.55, 1.5] as [CGFloat] {
            let ball = middle("ball"), hoop = at(l.number.frame.maxX - 34, l.number.center.y), wide = askew == 0 ? 1 : askew
            drag([ball, at(ball.x + (hoop.x - ball.x) * 0.3 * wide, ball.y + (hoop.y - ball.y) * 0.3)], in: 0.09); wait(2.5)
        }
        case 79: wait(0.5); drag([at(W / 2, l.barY), at(W / 2 + 20, l.barY + 140)]); wait(1)
        case 82:
            pullRoad(2)
            XCTAssertFalse(isWon)
            // Upwards, it goes back
            let before = l.filled
            drag([at(W * 0.3, H - 40), at(W * 0.3, H * 0.6)]); wait(0.5)
            XCTAssertLessThan(l.filled, before)
            pullRoad(6); wait(0.6)
        case 87:
            let y = W > 800 ? l.whole.maxY - 30 : l.whole.minY + 30
            drag([at(W / 2, l.barY), at(W / 2 + 10, y)], in: 0.5)
        case 90: for way in [-200, 200, -200, 200] as [CGFloat] { swipe(way); wait(2) }; wait(1)
        case 93:
            let level = l as! GreasyPattern
            // Either way round
            drag((W > 800 ? level.pattern.reversed() : level.pattern).map(level.spot), in: 1); wait(0.6)
        default: return false
        }
        return true
    }

    var strokeMistakes: [Int: () -> Void] {
        [
            4: { for _ in 0..<9 { self.swipe(-200); self.wait(0.4) } },
            45: { for turn in 0..<28 { self.press("note\(turn % 7)"); self.wait(0.13) } },
            48: { self.scratch(stride(from: self.level.barY, to: self.level.H - 15, by: 26)); self.wait(3); XCTAssertLessThan(self.level.filled, 3) },
            51: {
                let a = self.middle("dot0"), b = self.middle("dot1")
                let middle = self.at((a.x + b.x) / 2, a.y)
                self.tap(a); self.wait(0.5); self.tap(b); self.wait(0.5)
                // The same half again and again, then from where it stopped
                for _ in 0..<3 { self.drag([a, b]); self.wait(0.5) }
                self.drag([self.at(a.x + (b.x - a.x) * 0.58, a.y), b]); self.wait(1)
                self.drag([middle, b]); self.drag([middle, a]); self.wait(1)
                // A doodle drinks the ink up: from both ends, the halves are far from each other
                for (dot, way) in [(a, 1.0), (b, -1.0)] { self.drag((0..<16).map { self.at(dot.x + CGFloat($0) * way * 12, a.y + ($0 % 2 == 0 ? 0 : 60)) }); self.wait(0.5) }
                XCTAssertLessThan(self.level.filled, 75)
                // The eraser wipes both, and scribbling draws nothing
                self.tap(self.at(self.level.W / 2 + Board.eraser, self.level.barY + Board.tray - 15)); self.wait(0.6)
                XCTAssertEqual(self.level.filled, 0)
                var dice = Dice(51)
                for _ in 0..<40 {
                    let points = (0..<5).map { _ in self.at(.random(in: a.x + 60...b.x - 60, using: &dice), .random(in: 60...self.level.barY + 130, using: &dice)) }
                    self.drag(points); self.wait(0.1)
                }
                XCTAssertEqual(self.level.filled, 0)
            },
            55: { self.wait(2); for _ in 0..<12 { self.tap(self.at(300, 200)); self.wait(0.12) }; self.wait(1); for _ in 0..<6 { self.tap(self.at(300, 200)); self.wait(0.6) }; self.drag([self.at(300, 100), self.at(300, 300)]); self.wait(1) },
            57: { for _ in 0..<4 { let p = self.middle("snail"); self.drag([p, self.at(p.x + self.level.barWidth, p.y)], in: 0.5); self.wait(1) } },
            60: { let ball = self.middle("ball"); for _ in 0..<2 { self.drag([ball, self.at(ball.x - 40, ball.y - 70)], in: 0.09); self.wait(3) } },
            79: { for _ in 0..<6 { self.drag([self.at(300, self.level.barY), self.at(300, self.level.barY + 70)]); self.wait(0.2) }; self.wait(2) },
            82: {
                // The bar does not come, however long it is dragged
                let p = self.middle("far"), H = self.level.H
                for _ in 0..<12 { self.drag([p, self.at(p.x, H - 40)], in: 0.5); self.wait(0.3) }
                XCTAssertEqual(self.level.filled, 0)
                // Left alone, the road rolls back
                self.pullRoad(2)
                let far = self.level.filled
                self.wait(10)
                XCTAssertLessThan(self.level.filled, far)
            },
            87: {
                let l = self.level
                for _ in 0..<5 { self.drag([self.at(l.barLeft + l.barWidth, l.barY), self.at(l.barLeft, l.barY)], in: 0.4); self.tap(self.at(l.W / 2, l.barY)); self.wait(0.2) }
            },
            90: {
                for _ in 0..<5 { self.swipe(200); self.wait(4) }
                XCTAssertEqual(self.level.filled, 0)
                let l = self.level
                for x in [l.W / 2, l.barLeft + l.barWidth - 84, l.barLeft + 50] { for _ in 0..<2 { self.tap(self.at(x, l.barY + 110)); self.wait(0.5) } }
                XCTAssertEqual(l.filled, 0)
                // To the cheese, then the same way again: the cat is on that side now
                for _ in 0..<2 { self.swipe(-200); self.wait(4) }
                XCTAssertEqual(l.filled, 25)
            },
            93: { let level = self.level as! GreasyPattern; for _ in 0..<4 { self.drag([0, 1, 2, 5, 8].map(level.spot)); self.wait(0.5) } }
        ]
    }

    /// What is lost beside the bar never makes the level impossible, and a stroke gives what it has only once.
    func testTheCoatIsAlwaysEnough() {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 1180, height: 820)] {
            open(48, size: size)
            let y = level.barY - 90
            scratch(stride(from: y, to: y + 1, by: 26))
            wait(3)
            let once = level.filled
            XCTAssertTrue((10...50).contains(once), "\(once) %")
            scratch(stride(from: y, to: y + 1, by: 26))
            wait(3)
            XCTAssertEqual(level.filled, once, accuracy: 0.5)
            scratch(stride(from: level.barY, to: level.H - 15, by: 26))
            XCTAssertFalse(isWon)
            scratch(stride(from: level.barY - 30, to: 24, by: -26))
            wait(3)
            XCTAssertTrue(isWon, "\(level.filled) %")
        }
    }

    /// The mark of the finger is seen when the phone is tilted a little, any way, or by itself where nothing is felt.
    func testTheLightCatchesTheMark() {
        func tilted(_ degrees: Double, sideways: Bool = false) -> Motion {
            let angle = (30 + (sideways ? 0 : degrees)) * .pi / 180, side = sideways ? degrees * .pi / 180 : 0
            return held(sin(side), sin(angle) * cos(side), cos(angle) * cos(side))
        }
        func gleam(_ motion: Motion) -> Double { hold = motion; wait(1.5); return (level as! GreasyPattern).gleam }
        open(93)
        XCTAssertEqual(gleam(tilted(0)), 0)
        XCTAssertEqual(gleam(tilted(4)), 0, "a hand that trembles")
        let little = gleam(tilted(13))
        XCTAssertTrue((0.05...0.6).contains(little), "\(little)")
        for way in [tilted(25), tilted(-25), tilted(25, sideways: true), tilted(-25, sideways: true)] { XCTAssertEqual(gleam(way), 1, accuracy: 0.01) }
        XCTAssertEqual(gleam(tilted(60)), 0, "too far")
        // Held another way when the game comes back
        level.slept()
        level.woke(after: 5)
        XCTAssertEqual(gleam(tilted(60)), 0)
        XCTAssertEqual(gleam(tilted(35)), 1, accuracy: 0.01)

        open(93)
        sensors.onMotion = nil
        var seen = 0.0
        for _ in 0..<50 { wait(0.1); seen = max(seen, (level as! GreasyPattern).gleam) }
        XCTAssertGreaterThan(seen, 0.9)
    }
}
