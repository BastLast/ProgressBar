import UIKit
import XCTest
@testable import ProgressBar

extension SolveTests {
    /// The phone turned clockwise by so many degrees, as a wheel held in front of oneself.
    private func wheel(_ degrees: Double) -> Motion {
        let turn = degrees * .pi / 180
        return held(-sin(turn) * 0.9, cos(turn) * 0.9, 0.43)
    }

    /// A hand that knows nothing: it turns from side to side, trembling, stops where it feels the notch, and comes
    /// back more slowly when it went past it.
    private func crack(isFlat: Bool = false, at speed: Double, trembling: Double = 1, from start: Double = 0, for seconds: Double = 60) {
        let level = self.level as! SafeCracking
        var x = start, before = start, way = 1.0, pace = speed, time = 0.0, stopped = 0.0, bolts = 0
        while time < seconds && !isWon {
            time += 1.0 / 60
            if time > 1.0 {
                if level.lock.drawn > bolts { bolts = level.lock.drawn; pace = speed; way = -way }
                if level.lock.isOn {
                    stopped = 0.35
                } else if stopped > 0 {
                    stopped -= 1.0 / 60
                    if stopped <= 0 { way = -way; pace = max(4, pace * 0.6) }
                } else {
                    x += way * pace / 60
                    if (x - start) * way > 24 { way = -way }
                }
            }
            let hand = x + (sin(time * 38) * 0.4 + sin(time * 4) * 0.6) * trembling + .random(in: -0.3...0.3)
            var now = isFlat ? held(0, 0, 1) : wheel(hand)
            now.spin = isFlat ? -(hand - before) * 60 * .pi / 180 : 0
            before = hand
            wait(1.0 / 60) { _ in now }
        }
    }

    func testAnyHandOpensTheSafe() {
        for (speed, trembling, start) in [(8, 0, 0), (20, 1, 0), (60, 1, 0), (20, 2.5, 0), (20, 1, 35), (20, 1, -90), (20, 1, 180)] as [(Double, Double, Double)] {
            for isFlat in [false, true] {
                open(89)
                crack(isFlat: isFlat, at: speed, trembling: trembling, from: start)
                XCTAssertTrue(isWon, "\(speed) degrees a second, trembling \(trembling), from \(start), flat: \(isFlat)")
            }
        }
    }

    func testGoingPastTheNotchCostsNothing() {
        open(89)
        let lock = (level as! SafeCracking).lock, notch = lock.notches[0]
        wait(1) { _ in self.wheel(0) }
        wait(0.25) { _ in self.wheel(notch) }
        // Well past it, but not so far that the safe would follow
        wait(1) { _ in self.wheel(notch > 0 ? min(notch * 2.2, 30) : max(notch * 2.2, -30)) }
        XCTAssertEqual((level as! SafeCracking).lock.drawn, 0)
        XCTAssertFalse(level.filled > 33)
        wait(1.2) { _ in self.wheel(notch) }
        XCTAssertEqual((level as! SafeCracking).lock.drawn, 1)
        XCTAssertGreaterThanOrEqual(level.filled, 33)
    }

    /// Who now lies on a sofa has the notches at hand again; and lying the phone down on the way changes nothing.
    func testTheSafeFollowsWhoSettlesElsewhere() {
        open(89)
        wait(1) { _ in self.wheel(0) }
        wait(1) { t in self.wheel(t * 90) }
        wait(4) { _ in self.wheel(90) }
        XCTAssertEqual((level as! SafeCracking).lock.middle, 90, accuracy: 1)
        wait(2) { _ in self.held(0, 0, 1) }
        wait(1) { _ in self.wheel(90) }
        XCTAssertEqual((level as! SafeCracking).lock.middle, 90, accuracy: 1)
        crack(at: 20, from: 90)
        XCTAssertTrue(isWon)
    }

    func solveC(_ id: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch id {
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
            let level = l as! BlindSearch
            for _ in 0..<2 where !isWon {
                let spot = level.spot
                l.down(self.at(W / 2, H - 60)); wait(0.3); l.move(spot); wait(1); l.up(spot)
                wait(0.5)
            }
        case 80:
            let goal = (l as! FloatingPieces).goal
            wait(0.5)
            if W > 800 {
                let by = goal * FloatingPieces.reach / 2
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
        case 89: crack(isFlat: W > 800, at: 20)
        case 92:
            let level = l as! BehindTheWall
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
                let goal = (self.level as! FloatingPieces).goal * FloatingPieces.reach, from = self.at(self.level.W / 2, self.level.below)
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
                self.wait(6) { t in self.wheel(sin(t * 5) * 0.8) }
                XCTAssertEqual(self.level.filled, 0, "held still")
                // From side to side without a stop, then round and round
                self.wait(14) { t in self.wheel(asin(sin(t)) * 2 / .pi * 25) }
                self.wait(14) { t in self.wheel(t * 40) }
                let y = self.level.barY + 126
                for _ in 0..<4 { self.drag([self.at(self.level.W / 2, y - 60), self.at(self.level.W / 2 + 60, y), self.at(self.level.W / 2, y + 60), self.at(self.level.W / 2 - 60, y)], in: 0.5) }
            },
            92: { for _ in 0..<6 { self.wait(2.6); self.press("key") } }
        ]
    }
}
