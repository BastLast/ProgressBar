import XCTest
@testable import ProgressBar

/// Levels won by taking something somewhere, and their likely mistakes.
extension SolveTests {
    private func pullTape() { let hook = middle("hook"); drag([hook, at(level.barLeft + level.barWidth + 10, hook.y)]) }

    /// Takes the slider of the zip to these places without letting it go.
    private func zip(_ places: [CGFloat]) {
        let level = level as! ZipFastener, from = level.slider
        drag([from] + places.map { at(level.barLeft + $0 * level.barWidth, from.y) }, in: 0.4 * Double(places.count))
    }

    /// Takes the lamp from an end of the bar to the other, without hurry.
    private func sweepLamp() {
        let y = middle("lamp").y, end = level.barLeft + level.barWidth
        drag([middle("lamp"), at(level.barLeft, y)], in: 1); wait(0.3)
        drag([middle("lamp"), at(end, y)], in: 4); wait(0.3)
    }

    private var tubeY: CGFloat { level.below + 12 }

    /// Squeezes the tube, from there to there along the width of the screen.
    private func squeeze(_ from: CGFloat, _ to: CGFloat, up: Bool = true) {
        drag([at(level.W * from, tubeY), at(level.W * to, tubeY)], in: 0.8, up: up)
    }

    /// What the bar and the glasses of PouringGlasses say they hold.
    private var holdings: [String?] { ["tank", "glass5", "glass3"].map { find($0).accessibilityValue } }

    func solveByDragging(_ id: Int) -> Bool {
        let l = level, W = l.W, H = l.H
        switch id {
        case 37: drag([middle("piece"), at(W / 2 + 12, l.barY - 8)]); wait(1.2)
        case 39: press("brake"); pullTape(); wait(0.6)
        case 44: drag([middle("weight"), at((l as! Seesaw).even, 100)], in: 0.8); wait(4)
        case 53:
            let p = at(W / 2, l.barY + 40)
            // A flick stretches it, and no more
            drag([p, at(p.x, p.y - 60)]); wait(0.5); XCTAssertFalse((l as! Umbrella).isBowl); XCTAssertEqual(l.filled, 0)
            drag([p, at(p.x, p.y - 150)], in: 0.5); XCTAssertTrue((l as! Umbrella).isBowl)
            // It takes the time the rain does
            wait(2); XCTAssertFalse(isWon)
            wait(8)
        case 58:
            let level = l as! WrongClock
            level.now = { Date(timeIntervalSince1970: 1_800_000_000) }
            let dial = level.middle, parts = Calendar.current.dateComponents([.hour, .minute], from: level.now())
            // The long hand, round and round until the right hour, then the right minute
            let wanted = "\(parts.hour! % 12 == 0 ? 12 : parts.hour! % 12):" + String(format: "%02d", parts.minute!)
            func minutes(_ text: String) -> Int { let p = text.split(separator: ":").map { Int($0)! }; return p[0] % 12 * 60 + p[1] }
            let shown = minutes((find("reading") as! Text).text!), turns = Double((minutes(wanted) - shown + 720) % 720) / 60
            let from = Double(shown % 60) / 60 * 2 * .pi
            let path = (0...Int(turns * 12) + 1).map { step -> CGPoint in
                let angle = from + min(Double(step) / 12, turns) * 2 * .pi
                return at(dial.x + CGFloat(sin(angle)) * 110, dial.y - CGFloat(cos(angle)) * 110)
            }
            drag(path, in: 3); wait(2)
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
        case 63: let corner = middle("corner"); drag([at(corner.x + 20, corner.y + 20), at(W * 0.3, H * 0.3)], in: 0.5); wait(1)
        case 65:
            let mouse = l as! MouseArrow
            // The finger goes less far than the arrow
            for _ in 0..<3 {
                let far = at((mouse.key.x - mouse.tip.x) / 1.3, (mouse.key.y - mouse.tip.y) / 1.3), start = at(far.x > 0 ? 100 : W - 100, 200)
                drag([start, at(start.x + far.x, start.y + far.y)]); tap(at(W / 2, 60)); wait(0.5)
            }
        case 67: let corner = middle("corner"); drag([corner, at(corner.x - 300, corner.y - 20)]); wait(0.7)
        case 70:
            wait(0.5); press("piece"); wait(0.5)
            let piece = middle("piece")
            drag([piece, at((l as! LongBrick).well + 6, piece.y + 14)]); wait(1.6)
        case 71:
            wait(0.5)
            XCTAssertEqual(l.filled, 59)
            drag([middle("digit0"), at(middle("digit1").x + 10, middle("digit1").y)]); wait(0.5)
            XCTAssertEqual(l.filled, 95)
            drag([middle("digit0"), at(W * 0.7, l.barY)]); wait(0.5)
        case 76: let shackle = middle("shackle"); drag([shackle, at(shackle.x, shackle.y - 80)]); wait(0.7)
        case 78: zip([0.6, 0.35, 0.95, 0.68, 1.05])
        case 81:
            func push() { drag([middle("plug"), at(W * 0.52, l.barY + 46)]); wait(0.6) }
            push(); press("plug"); push(); XCTAssertFalse(isWon); press("plug"); push()
        case 85: drag([middle("moon"), at(W / 2 + 21, l.barY + 90)], in: 0.6); wait(0.8)
        case 88:
            press("key")
            XCTAssertFalse(isWon)
            let eight = middle("eight")
            drag([at(eight.x, eight.y - 30), at(eight.x + 21, eight.y - 21), at(eight.x + 30, eight.y)])
            wait(0.5); press("key"); wait(1.5)
        case 91: let end = at(W / 2 + 210, l.barY + 150); drag([end, at(end.x + 60, end.y + 50)]); wait(1)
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
        case 97:
            let y = H - 138
            drag([at(W / 2 + 150, y), at(W / 2 + 200, y - 30), at(W / 2 + 150, y - 60), at(W / 2 + 200, y - 90), at(W / 2 + 150, y - 130),
                  at(W / 2 + 200, 80), at(W / 2 + 140, 60), at(W / 2 + 200, 80), at(W / 2 + 140, 60), at(W / 2 + 200, 80)], in: 5)
        case 98: for _ in 0..<2 { let key = middle("key"); drag([key, at(key.x, key.y - 60)]); wait(0.3); press("key"); wait(0.3) }
        case 101:
            // Into the lower outer corners, then up to the holes
            let a = at(W * 0.25, l.barY + 60)
            drag([a, at(a.x - 400, a.y + 400)])
            let ball = middle("ball0"), wide = l.barWidth / 2 - 14, high = H - 24 - l.barY - 34
            drag([ball, at(W / 2 - 14 - wide * 0.6, l.barY + 34 + high * 0.42)])
            wait(0.6)
        case 102:
            // Too far, then back, in several goes
            let p = at(W / 2, l.barY + 72)
            drag([p, at(p.x + 150, p.y)], in: 0.6)
            XCTAssertGreaterThan(l.filled, 60)
            drag([p, at(p.x + 170, p.y)], in: 0.6); wait(1)
            XCTAssertFalse(isWon)
            XCTAssertLessThan(l.filled, 85)
            drag([p, at(p.x - 75, p.y)], in: 0.6); wait(2.5)
        default: return false
        }
        return true
    }

    var draggingMistakes: [Int: () -> Void] {
        [
            39: { for _ in 0..<4 { self.pullTape(); self.wait(1) } },
            // Pulled aside, held there, and again
            53: {
                let p = self.at(self.level.W / 2, self.level.barY)
                self.wait(3); XCTAssertLessThan(self.level.filled, 2, "it is dry under there, but for a splash")
                for side in [150, -150] as [CGFloat] { self.level.down(p); self.level.move(self.at(p.x + side, p.y)); self.wait(3); self.level.up(p); self.wait(1) }
                XCTAssertLessThan(self.level.filled, 25, "a few drops")
            },
            // Running after them, from the side of the pen
            59: {
                let level = self.level as! MarbleHerding
                level.down(self.at(level.W - 100, level.door.y))
                for _ in 0..<600 { if let ball = level.strays.last { level.move(self.at(ball.x + 40, ball.y)) }; self.wait(1.0 / 60) }
            },
            65: { let key = (self.level as! MouseArrow).key; for _ in 0..<9 { self.tap(self.at(self.level.W / 2 + key.x, self.level.barY + key.y)); self.wait(0.3) } },
            67: { let corner = self.middle("corner"); for _ in 0..<5 { self.drag([corner, self.at(corner.x - 300, corner.y)], in: 2); self.wait(1) } },
            70: {
                // Lying across the column, then standing beside it
                let level = self.level as! LongBrick, side = (level.well - level.W / 2) / 2.5, piece = self.middle("piece")
                self.drag([piece, self.at(level.well, piece.y + 40)]); self.wait(1.5)
                self.press("piece"); self.wait(0.5)
                let standing = self.middle("piece")
                self.drag([standing, self.at(level.well + side, standing.y + 40)]); self.wait(1.5)
            },
            71: {
                // Too soon, then the wrong one, then there and back
                for digit in ["digit0", "digit1"] { self.drag([self.middle(digit), self.at(300, self.level.barY)]); self.wait(0.5) }
                XCTAssertEqual(self.level.filled, 59)
                for _ in 0..<2 {
                    self.press("digit0"); self.press("digit1"); self.wait(0.5)
                    XCTAssertEqual(self.level.filled, 95)
                    self.drag([self.middle("digit1"), self.at(300, self.level.barY)]); self.wait(0.5)
                    XCTAssertEqual(self.level.filled, 95)
                    self.press("digit1"); self.press("digit0"); self.wait(0.5)
                    XCTAssertEqual(self.level.filled, 59)
                }
            },
            76: {
                for turn in 0..<40 { self.press("digit\(turn % 4)"); self.wait(0.05) }
                let shackle = self.middle("shackle")
                self.drag([shackle, self.at(shackle.x, shackle.y + 50)]); self.wait(1)
                for _ in 0..<3 { self.press("shackle"); self.wait(0.2) }
            },
            78: { for _ in 0..<4 { self.zip([1.1]) } },
            // Left in the sky, on the pavement, and on the wrong side of the number; the sign pressed meanwhile
            85: {
                let level = self.level as! MissingZero, socket = level.socket, home = self.middle("moon")
                for place in [self.at(home.x + 90, home.y), self.at(socket.x, level.H - 15), self.at(socket.x - 116, socket.y)] {
                    self.drag([self.middle("moon"), place]); self.wait(0.2)
                    self.tap(self.at(socket.x - 58, socket.y)); self.wait(3)
                    XCTAssertLessThan(self.middle("moon").distance(to: home), 2, "it floats back to its place")
                    XCTAssertEqual(level.filled, 10)
                }
            },
            88: { for _ in 0..<60 { self.press("key"); self.wait(0.05) } },
            91: { for _ in 0..<6 { let p = self.at(self.level.W / 2 - 90, self.level.barY + 60); self.drag([p, self.at(p.x - 90, p.y)]) } },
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
            98: { for _ in 0..<9 { self.press("key"); self.wait(0.2) } },
            101: {
                // One ball straight into its hole: the other one is elsewhere
                let ball = self.middle("ball0"), l = self.level, wide = l.barWidth / 2 - 14, high = l.H - 24 - l.barY - 34
                self.drag([ball, self.at(l.W / 2 - 14 - wide * 0.6, l.barY + 34 + high * 0.42)])
                XCTAssertEqual(l.filled, 50)
                self.wait(2)
            },
            102: {
                // A nudge, the wrong way to its end, then right past the full bar without stopping there
                let p = self.at(self.level.W / 2, self.level.barY + 72)
                self.drag([p, self.at(p.x + 40, p.y)]); self.wait(3)
                self.drag([p, self.at(p.x - 300, p.y)]); self.wait(3)
                XCTAssertEqual(self.level.filled, 0)
                self.drag([p, self.at(p.x + 370, p.y)], in: 0.3); self.wait(3)
            }
        ]
    }

    func testAfterAnOverflowTheGlassesCanStillBeWon() {
        open(96)
        drag([middle("glass3"), middle("tank")]); wait(3)
        XCTAssertFalse(isWon)
        XCTAssertTrue(solveByDragging(96))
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

    /// The fence is moved without being seen: step by step, up to the full bar, and never past it unknowingly.
    func testTheFenceIsWonByVoiceOver() {
        open(102)
        let fence = find("fence")
        XCTAssertTrue(fence.accessibilityTraits.contains(.adjustable))
        XCTAssertEqual(fence.accessibilityValue, "16 %")
        fence.accessibilityDecrement(); wait(0.3)
        XCTAssertLessThan(level.filled, 10)
        for _ in 0..<20 where fence.accessibilityValue != "100 %" { fence.accessibilityIncrement(); wait(0.2) }
        XCTAssertEqual(fence.accessibilityValue, "100 %")
        XCTAssertFalse(isWon)
        wait(2.5)
        XCTAssertTrue(isWon)
    }
}
