import UIKit
import XCTest
@testable import ProgressBar

extension SolveTests {
    /// The phone turned clockwise by so many degrees, as a wheel held in front of oneself.
    private func wheel(_ degrees: Double) -> Motion {
        let turn = degrees * .pi / 180
        return held(-sin(turn) * 0.9, cos(turn) * 0.9, 0.43)
    }

    func solveC(_ birth: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch birth {
        case 66:
            for (x, y, z) in [(0, 0.1, 1), (0.95, 0, 0.2), (0, 1, 0.1), (-1, 0.1, 0), (0.1, -0.9, 0.3), (0, 0.2, -0.95)] as [(Double, Double, Double)] {
                hold = held(x, y, z)
                wait(0.8)
            }
            wait(1)
        case 74:
            wait(0.5)
            hold = held(0, 0.98, 0.17)
            wait(1.2)
            press("key")
            wait(0.6)
        case 77:
            let level = l as! Level77
            for _ in 0..<2 where !isWon {
                let spot = level.spot
                l.down(self.at(W / 2, H - 60)); wait(0.3); l.move(spot); wait(1); l.up(spot)
                wait(0.5)
            }
        case 80:
            let goal = (l as! Level80).goal
            wait(0.5)
            if W > 800 {
                let by = goal * Level80.reach / 2
                drag([at(W / 2 - CGFloat(by.x), l.below - CGFloat(by.y)), at(W / 2 + CGFloat(by.x), l.below + CGFloat(by.y))], in: 0.6)
                wait(1.5)
            } else {
                let long = (0.5 * 0.5 + 0.87 * 0.87).squareRoot(), y = 0.5 / long, z = 0.87 / long
                let turn = (goal * goal).sum().squareRoot(), way = goal / turn * sin(turn * .pi / 180), kept = cos(turn * .pi / 180)
                wait(4) { t in
                    let shaken = sin(t * 50) * 0.01
                    return self.held(way.x + shaken, y * kept + z * way.y, z * kept - y * way.y)
                }
            }
        case 84: for _ in 0..<5 { wait(0.4); press("help") }
        case 86:
            wait(0.5)
            hold = held(0, -0.95, 0.2)
            wait(1.2)
            // Each tap also blurs for an instant where the ground is
            wait(3) { t in
                var now = self.hold
                if t.truncatingRemainder(dividingBy: 0.4) < 0.03 { now.force += [0, 0.1, 0.4]; now.up.y = 0.1 }
                return now
            }
        case 87:
            let y = W > 800 ? l.whole.maxY - 30 : l.whole.minY + 30
            drag([at(W / 2, l.barY), at(W / 2 + 10, y)], in: 0.5)
        case 89:
            hold = W > 800 ? held(0, 0, 1) : wheel(0)
            wait(0.6)
            wait(6) { t in
                let turn = t * .pi / 2
                guard W > 800 else { return self.wheel(sin(turn) * 70) }
                var now = self.hold
                now.spin = -70 * .pi / 180 * .pi / 2 * cos(turn)
                return now
            }
            wait(1)
        case 92:
            let level = l as! Level92
            press("key")
            XCTAssertFalse(isWon)
            wait(1.5)
            while level.reached < 97 { wait(1.0 / 60) }
            press("key")
            wait(1)
        default: return false
        }
        return true
    }

    var mistakesC: [Int: () -> Void] {
        [
            66: {
                for x in stride(from: 40, to: self.level.W - 40, by: 30) { for y in [230, 285, 340] as [CGFloat] { self.tap(self.at(x, y)) } }
                for (x, y, z) in [(1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1)] as [(Double, Double, Double)] { self.hold = self.held(x, y, z); self.wait(1) }
            },
            74: { for _ in 0..<6 { self.drag([self.at(300, 100), self.at(300, 360)]); self.tap(self.at(self.level.W / 2, 60)); self.wait(0.3) } },
            77: { for _ in 0..<3 { for x in stride(from: 60, to: self.level.W - 40, by: 60) { for y in [240, 290, 340] as [CGFloat] { self.tap(self.at(x, y)); self.wait(0.05) } } } },
            80: {
                self.wait(0.5)
                let goal = (self.level as! Level80).goal * Level80.reach, from = self.at(self.level.W / 2, self.level.below)
                self.drag([from, self.at(from.x - CGFloat(goal.x), from.y - CGFloat(goal.y))], in: 0.6)
                self.wait(5)
            },
            84: { for _ in 0..<12 { self.tap(self.at(200, 300)); self.wait(0.2) } },
            86: {
                self.wait(5) { t in Motion(up: [0, 0.5, 0.87], force: SIMD3(0, 0.5, 0.87) * (Int(t * 8) % 2 == 0 ? 2.4 : 0.8)) }
                self.hold = self.held(0, -0.95, 0.2)
                self.wait(6)
            },
            87: {
                let l = self.level
                for _ in 0..<5 { self.drag([self.at(l.barLeft + l.barWidth, l.barY), self.at(l.barLeft, l.barY)], in: 0.4); self.tap(self.at(l.W / 2, l.barY)); self.wait(0.2) }
            },
            89: {
                self.hold = self.wheel(0)
                self.wait(0.6)
                self.wait(8) { t in self.wheel(abs(sin(t)) * 60) }
                let p = self.middle("bar"), y = self.level.below
                for _ in 0..<4 { self.drag([self.at(p.x, y - 80), self.at(p.x + 80, y), self.at(p.x, y + 80), self.at(p.x - 80, y)], in: 0.5) }
            },
            92: { for _ in 0..<6 { self.wait(2.6); self.press("key") } }
        ]
    }
}
