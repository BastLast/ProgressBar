import XCTest
@testable import ProgressBar

extension SolveTests {
    /// Takes the slider of the zip to these places without letting it go.
    private func zip(_ places: [CGFloat]) {
        let level = level as! ZipFastener, from = level.slider
        drag([from] + places.map { at(level.barLeft + $0 * level.barWidth, from.y) }, in: 0.4 * Double(places.count))
    }

    /// Pulls the road towards oneself, that many times.
    func pullRoad(_ times: Int) {
        let H = level.H
        for _ in 0..<times { drag([at(level.W * 0.7, H * 0.45), at(level.W * 0.7, H - 30)], in: 0.35); wait(0.2) }
    }

    /// Takes the lamp from an end of the bar to the other, without hurry.
    func sweepLamp() {
        let y = middle("lamp").y, end = level.barLeft + level.barWidth
        drag([middle("lamp"), at(level.barLeft, y)], in: 1); wait(0.3)
        drag([middle("lamp"), at(end, y)], in: 4); wait(0.3)
    }

    private var tubeY: CGFloat { level.below + 12 }

    /// Squeezes the tube, from there to there along the width of the screen.
    private func squeeze(_ from: CGFloat, _ to: CGFloat, up: Bool = true) {
        drag([at(level.W * from, tubeY), at(level.W * to, tubeY)], in: 0.8, up: up)
    }

    func solveD(_ birth: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch birth {
        case 78: zip([0.6, 0.35, 0.95, 0.68, 1.05])
        case 82:
            pullRoad(2)
            XCTAssertFalse(isWon)
            // Upwards, it goes back
            let before = l.filled
            drag([at(W * 0.3, H - 40), at(W * 0.3, H * 0.6)]); wait(0.5)
            XCTAssertLessThan(l.filled, before)
            pullRoad(6); wait(0.6)
        case 88:
            press("key")
            XCTAssertFalse(isWon)
            let eight = middle("eight")
            drag([at(eight.x, eight.y - 30), at(eight.x + 21, eight.y - 21), at(eight.x + 30, eight.y)])
            wait(0.5); press("key"); wait(1.5)
        case 93:
            let level = l as! GreasyPattern
            // Either way round
            drag((W > 800 ? level.pattern.reversed() : level.pattern).map(level.spot), in: 1); wait(0.6)
        case 94:
            sweepLamp()
            XCTAssertEqual(l.filled, 0, "the light shows nothing")
            press("lamp"); wait(2)
        case 95:
            // Pulled off, or unscrewed
            let cap = middle("cap")
            if W > 800 { drag([cap, at(cap.x + 80, cap.y + 40)]) } else { tap(cap); wait(0.5); tap(cap) }
            wait(1)
            squeeze(0.145, 0.7, up: false); wait(0.6)
        case 96:
            // Dragged, or touched
            for (from, to) in [("tank", "glass5"), ("glass3", "glass5"), ("glass5", "tank")] {
                XCTAssertFalse(isWon)
                if W > 800 { press(from); press(to) } else { drag([middle(from), middle(to)]) }
                wait(1.8)
            }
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

    /// What the bar and the glasses of level 96 say they hold.
    private var holdings: [String?] { ["tank", "glass5", "glass3"].map { find($0).accessibilityValue } }

    func testAfterAnOverflowTheGlassesCanStillBeWon() {
        open(96)
        drag([middle("glass3"), middle("tank")]); wait(3)
        XCTAssertFalse(isWon)
        XCTAssertTrue(solveD(96))
        XCTAssertTrue(isWon)
    }

    /// The glow fades, first where the light came first: the lamp then completes it.
    func testWhatHasFadedIsLitAgain() {
        open(94)
        sweepLamp()
        wait(9.5)
        press("lamp"); wait(1)
        XCTAssertGreaterThan(level.filled, 10)
        XCTAssertLessThan(level.filled, 90)
        wait(12)
        XCTAssertEqual(level.filled, 0, "all has faded")
        press("lamp"); wait(1)
        sweepLamp()
        XCTAssertFalse(isWon)
        // Pulled this time, not touched
        let lamp = middle("lamp")
        drag([lamp, at(lamp.x, lamp.y + 60)]); wait(2)
        XCTAssertTrue(isWon)
    }

    var mistakesD: [Int: () -> Void] {
        [
            78: { for _ in 0..<4 { self.zip([1.1]) } },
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
            88: { for _ in 0..<60 { self.press("key"); self.wait(0.05) } },
            93: { let level = self.level as! GreasyPattern; for _ in 0..<4 { self.drag([0, 1, 2, 5, 8].map(level.spot)); self.wait(0.5) } },
            94: {
                // Off at once, there is only a bit of light; and none is seen while the lamp is on
                self.press("lamp"); self.wait(2)
                XCTAssertGreaterThan(self.level.filled, 15)
                XCTAssertLessThan(self.level.filled, 25)
                self.press("lamp"); self.wait(1)
                self.sweepLamp(); self.wait(4)
                XCTAssertEqual(self.level.filled, 0)
            },
            95: {
                // The cap is on, then loose; and off, but squeezed from the middle
                for _ in 0..<3 { self.squeeze(0.145, 0.68); XCTAssertEqual(self.level.filled, 0); self.wait(1) }
                self.press("cap"); self.wait(0.5)
                self.squeeze(0.145, 0.68); self.wait(1)
                XCTAssertEqual(self.level.filled, 0)
                self.press("cap"); self.wait(1)
                for _ in 0..<3 { self.squeeze(0.4, 0.75); self.wait(1) }
            },
            96: {
                // One too many, dragged then touched: it overflows, and all is as it was
                self.drag([self.middle("glass3"), self.middle("tank")]); self.wait(3)
                XCTAssertEqual(self.holdings, ["3/5", "0/5", "3/3"])
                self.press("glass3"); self.press("tank"); self.wait(3)
                XCTAssertEqual(self.holdings, ["3/5", "0/5", "3/3"])
                XCTAssertEqual(self.level.filled, 60)
                // What does not fit stays
                self.press("tank"); self.press("glass5"); self.wait(1.8)
                XCTAssertEqual(self.level.filled, 0)
                self.press("glass3"); self.press("glass5"); self.wait(1.8)
                XCTAssertEqual(self.holdings, ["0/5", "5/5", "1/3"])
                self.press("glass5"); self.press("glass3"); self.wait(1.8)
                XCTAssertEqual(self.holdings, ["0/5", "3/5", "3/3"])
            },
            98: { for _ in 0..<9 { self.press("key"); self.wait(0.2) } }
        ]
    }
}
