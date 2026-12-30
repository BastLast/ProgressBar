import XCTest
@testable import ProgressBar

extension SolveTests {
    func solveA(_ birth: Int) -> Bool {
        let l = level, W = l.W
        switch birth {
        case 39: press("brake"); pullTape(); wait(0.6)
        case 40: for _ in 0..<6 { press("bottom"); wait(0.2) }
        case 45: wait(1); drag([middle("note0"), middle("note6")], in: 0.4); wait(0.1)
        case 47: for piece in [0, 2, 3] { press("piece\(piece)"); wait(0.2) }; wait(0.5)
        case 48: scratch(stride(from: l.barY - 30, to: 24, by: -26)); wait(3)
        case 51: drag([middle("dot0"), middle("dot1")], in: 0.6); wait(0.6)
        case 57:
            // Slowly, in small steps, with a rest halfway
            for share in [0.5, 0.6] as [CGFloat] {
                let from = middle("snail")
                drag((0...30).map { at(from.x + l.barWidth * share * CGFloat($0) / 30, from.y) }, in: 6)
                wait(0.5)
            }
        case 59:
            let level = l as! MarbleHerding, door = level.door
            var isDown = false
            for _ in 0..<3600 where !isWon {
                // Always behind the one that is nearest to the pen
                if let ball = level.strays.max(by: { $0.x < $1.x }) {
                    let isBeside = ball.x > door.x - 110 && abs(ball.y - door.y) > 40
                    let goal = isBeside ? at(door.x - 160, door.y) : at(door.x + 40, door.y)
                    let way = at(goal.x - ball.x, goal.y - ball.y), far = max(1, hypot(way.x, way.y))
                    let finger = at(ball.x - way.x / far * 90, ball.y - way.y / far * 90)
                    if isDown { level.move(finger) } else { level.down(finger); isDown = true }
                }
                wait(1.0 / 60)
            }
        case 64: for _ in 0..<12 { tap(at(W * 0.8, l.below)); wait(0.15) }
        default: return false
        }
        return true
    }

    /// From one end of the bar to the other, at these heights.
    private func scratch(_ heights: StrideTo<CGFloat>) {
        for y in heights { drag([at(level.barLeft + 10, y), at(level.barLeft + level.barWidth - 10, y)], in: 0.5) }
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

    private func pullTape() { let hook = middle("hook"); drag([hook, at(level.barLeft + level.barWidth + 10, hook.y)]) }

    var mistakesA: [Int: () -> Void] {
        [
            39: { for _ in 0..<4 { self.pullTape(); self.wait(1) } },
            40: { for _ in 0..<15 { self.press("top"); self.wait(0.3) } },
            45: { for turn in 0..<28 { self.press("note\(turn % 7)"); self.wait(0.13) } },
            47: { self.press("piece0"); self.press("piece4"); self.wait(1) },
            48: { self.scratch(stride(from: self.level.barY, to: self.level.H - 15, by: 26)); self.wait(3); XCTAssertLessThan(self.level.filled, 3) },
            51: {
                let a = self.middle("dot0"), b = self.middle("dot1")
                self.tap(a); self.wait(0.5); self.tap(b); self.wait(0.5)
                self.drag([a, self.at((a.x + b.x) / 2, a.y)]); self.wait(1)
                self.drag([self.at((a.x + b.x) / 2, a.y), b]); self.wait(1)
            },
            57: { for _ in 0..<4 { let p = self.middle("snail"); self.drag([p, self.at(p.x + self.level.barWidth, p.y)], in: 0.5); self.wait(1) } },
            // Running after them, from the side of the pen
            59: {
                let level = self.level as! MarbleHerding
                level.down(self.at(level.W - 100, level.door.y))
                for _ in 0..<600 { if let ball = level.strays.last { level.move(self.at(ball.x + 40, ball.y)) }; self.wait(1.0 / 60) }
            },
            64: {
                for _ in 0..<5 { self.tap(self.at(self.level.W * 0.8, self.level.below)); self.wait(1) }
                for _ in 0..<9 { self.tap(self.at(self.level.W * 0.2, self.level.below)); self.wait(0.2) }
                self.drag([self.at(self.level.barLeft + 5, self.level.barY), self.at(self.level.W - 80, self.level.barY)])
            }
        ]
    }
}
