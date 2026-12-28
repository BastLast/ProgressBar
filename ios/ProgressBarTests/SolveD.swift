import XCTest
@testable import ProgressBar

extension SolveTests {
    /// Takes the slider of the zip to these places without letting it go.
    private func zip(_ places: [CGFloat]) {
        let level = level as! Level78, from = level.slider
        drag([from] + places.map { at(level.barLeft + $0 * level.barWidth, from.y) }, in: 0.4 * Double(places.count))
    }

    func solveD(_ birth: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch birth {
        case 78: zip([0.6, 0.35, 0.95, 0.68, 1.05])
        case 82: drag([middle("far"), at(W / 2, H - 50)], in: 0.6); wait(0.6)
        case 88:
            press("key")
            XCTAssertFalse(isWon)
            let eight = middle("eight")
            drag([at(eight.x, eight.y - 30), at(eight.x + 21, eight.y - 21), at(eight.x + 30, eight.y)])
            wait(0.5); press("key"); wait(1.5)
        case 93:
            let level = l as! Level93
            // Either way round
            drag((W > 800 ? level.pattern.reversed() : level.pattern).map(level.spot), in: 1); wait(0.6)
        case 94: wait(0.5); press("switch"); for index in 0..<3 { wait(0.3); press("star\(index)") }; wait(0.6)
        case 95: drag([at(W * 0.131 + 10, l.below + 12), at(W * 0.7, l.below + 12)], in: 0.8, up: false); wait(0.6)
        case 96:
            // Dragged, then touched
            drag([middle("glass5"), middle("glass3")]); wait(1)
            press("glass5"); press("tank"); wait(1)
        case 98: for _ in 0..<2 { let key = middle("key"); drag([key, at(key.x, key.y - 60)]); wait(0.3); press("key"); wait(0.3) }
        default: return false
        }
        return true
    }

    /// The mark of the finger is seen when the phone is tilted a little, any way, or by itself where nothing is felt.
    func testTheLightCatchesTheMark() {
        func tilted(_ degrees: Double, sideways: Bool = false) -> Motion {
            let angle = (30 + (sideways ? 0 : degrees)) * .pi / 180, side = sideways ? degrees * .pi / 180 : 0
            return held(sin(side), sin(angle) * cos(side), cos(angle) * cos(side))
        }
        func gleam(_ motion: Motion) -> Double { hold = motion; wait(1.5); return (level as! Level93).gleam }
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
        for _ in 0..<50 { wait(0.1); seen = max(seen, (level as! Level93).gleam) }
        XCTAssertGreaterThan(seen, 0.9)
    }

    var mistakesD: [Int: () -> Void] {
        [
            78: { for _ in 0..<4 { self.zip([1.1]) } },
            82: { let p = self.middle("far"); for side in [-1, 1] as [CGFloat] { self.drag([p, self.at(p.x + 260 * side, p.y)]); self.wait(1) } },
            88: { for _ in 0..<60 { self.press("key"); self.wait(0.05) } },
            93: { let level = self.level as! Level93; for _ in 0..<4 { self.drag([0, 1, 2, 5, 8].map(level.spot)); self.wait(0.5) } },
            94: { for turn in 0..<9 { self.press("star\(turn % 3)"); self.wait(0.3) } },
            95: { for _ in 0..<3 { let y = self.level.below + 12, W = self.level.W; self.drag([self.at(W * 0.4, y), self.at(W * 0.75, y)]); self.wait(1) } },
            96: { self.drag([self.middle("glass5"), self.middle("tank")]); self.wait(1.5); self.press("glass5"); self.press("glass3"); self.wait(1); self.press("glass3"); self.press("tank"); self.wait(1.5) },
            98: { for _ in 0..<9 { self.press("key"); self.wait(0.2) } }
        ]
    }
}
