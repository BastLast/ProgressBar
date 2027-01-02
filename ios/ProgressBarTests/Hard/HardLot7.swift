import XCTest
@testable import ProgressBar

/// Lot 7 of the great redraw: 88 83 67 89 47 77, and 48 84 94 82 71. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins7: [Int: String] = [83: "the same press on the icon, where there are now three buttons: which one is right is asked below"]

    var hard7: [Int: () -> Void] {
        [
            // Above the bar, row after row, round the stones
            48: {
                let level = self.level as! ScratchCoat
                self.wait(0.6)
                self.react()
                for y in stride(from: level.barY - 34, to: 24, by: -19) where !self.isOver {
                    let left = level.barLeft + 14, right = level.barLeft + level.barWidth - 14
                    var from = left
                    // A hand that trembles keeps away
                    for stone in level.stones.sorted(by: { $0.x < $1.x }) where abs(stone.y - y) < 36 {
                        let away = sqrt(38 * 38 - (stone.y - y) * (stone.y - y))
                        if stone.x - away > from + 8 { self.dragHard([self.at(from, y), self.at(stone.x - away, y)], in: 0.4) }
                        from = stone.x + away
                    }
                    self.dragHard([self.at(from, y), self.at(right, y)], in: 0.7)
                }
                self.wait(1)
            },
            // As it reads 95, and not before
            71: {
                let level = self.level as! SwappedDigits
                self.wait(1)
                self.dragHard([self.middle("digit0"), self.middle("digit1")], in: 0.3)
                self.wait(0.4)
                self.react()
                self.drag([self.middle("digit0"), self.near(self.at(level.hole(in: 0.6), level.barY))], in: 0.6)
                self.wait(0.5)
            },
            // A steady stroll, then off at once
            94: {
                let level = self.level as! GlowInTheDark
                self.wait(0.5)
                while !self.isOver {
                    if !level.isLit { self.pressHard("lamp"); self.wait(0.5) }
                    let lamp = self.middle("lamp"), end = level.barLeft + level.barWidth
                    self.dragHard([lamp, self.at(level.barLeft - 10, lamp.y)], in: 0.6)
                    self.wait(0.35)
                    self.dragHard([self.middle("lamp"), self.at(end + 10, lamp.y)], in: 2.6)
                    self.wait(0.15)
                    self.pressHard("lamp")
                    self.wait(1.6)
                }
            },
            // Once the ship looks this way
            84: {
                let level = self.level as! AskForHelp
                self.wait(1.6)
                for _ in 0..<5 {
                    self.waitFor { !level.isLooking }
                    self.waitFor { level.isLooking }
                    self.pressHard("help")
                }
                self.wait(3)
            },
            // No further as long as a hedgehog is there
            82: {
                let level = self.level as! FarAwayBar, x = level.W * 0.7
                self.wait(0.5)
                while !self.isOver {
                    if level.hedgehog!.isThere { self.waitFor(6) { !level.hedgehog!.isThere } }
                    self.dragHard([self.at(x, level.H * 0.5), self.at(x, level.H - 34)], in: 0.3)
                    self.wait(0.08)
                }
            },
            // One touch at a time, each where it has to be
            47: {
                let bed = self.level as! LinkedPieces
                self.wait(1)
                while !self.isOver, let next = bed.wanted {
                    self.react()
                    self.pressHard("piece\(next)")
                    self.wait(0.3)
                }
            },
            // Three times, each from its own side
            67: {
                self.wait(0.6)
                for index in 0..<3 {
                    self.react()
                    let corner = self.middle(index == 0 ? "corner" : "corner\(index)")
                    self.dragHard([corner, self.at(corner.x + (index == 1 ? 280 : -280), corner.y - 15)], in: 0.15)
                    self.wait(0.2)
                }
            },
            // Towards where it beats faster, then along with the mole
            77: {
                let level = self.level as! BlindSearch
                var hand = self.at(level.W / 2, level.H - 80)
                self.wait(0.5)
                level.down(hand)
                while !self.isOver {
                    // No faster than a hand that hesitates
                    let way = self.near(level.spot), far = hand.distance(to: way), step = min(far, 260 / 60)
                    if far > 1 { hand = self.at(hand.x + (way.x - hand.x) / far * step, hand.y + (way.y - hand.y) / far * step) }
                    level.move(hand)
                    self.wait(1.0 / 60)
                }
            },
            // Slowly, and without a move as long as the watchman is near
            89: { self.crackWatched() },
            // The one that makes a hundred
            83: {
                let level = self.level as! AppShortcut
                self.wait(1)
                self.react()
                self.game.pressedOnIcon(level.sums.map { $0 * $1 }.first { $0 == 100 }!)
                self.wait(1)
            },
            // Laid down three times, and pressed before it is up again
            88: {
                self.wait(0.6)
                while !self.isOver {
                    self.react()
                    let eight = self.middle("eight")
                    self.dragHard([self.at(eight.x, eight.y - 30), self.at(eight.x + 21, eight.y - 21), self.at(eight.x + 30, eight.y)], up: false)
                    self.react()
                    // The other hand
                    self.press("key")
                    self.wait(1.3)
                }
            }
        ]
    }

    func testHardLot7() { check(hard7, old: SolveTests.oldStillWins7) }

    /// The phone held as a steering wheel, turned clockwise by so much.
    func steered(_ degrees: Double) -> Motion { let turn = degrees * .pi / 180; return held(-sin(turn) * 0.9, cos(turn) * 0.9, 0.43) }

    func testTheStones() {
        openHard(48)
        wait(1.6)
        let level = self.level as! ScratchCoat, stone = level.stones[0]
        drag([at(stone.x - 80, stone.y), at(stone.x + 80, stone.y)])
        XCTAssertEqual(falls, 1)
        // Beside one, the finger hides it but is not on it
        openHard(48)
        wait(1.6)
        let other = (self.level as! ScratchCoat).stones[0]
        drag([at(other.x - 80, other.y + 20), at(other.x + 80, other.y + 20)])
        XCTAssertEqual(falls, 0)
    }

    func testTheFlareNobodySees() {
        openHard(84)
        let level = self.level as! AskForHelp
        wait(1.6)
        while !level.isLooking { wait(0.05) }
        while level.isLooking { wait(0.05) }
        wait(0.1)
        press("help")
        XCTAssertEqual(falls, 0, "fired as the lamp went out")
        wait(0.3)
        press("help")
        XCTAssertEqual(falls, 1)
    }

    /// Whoever stops in time is no danger, even if the road still rolls a little.
    func testTheHedgehog() {
        openHard(82)
        let level = self.level as! FarAwayBar, x = level.W * 0.7
        func pull() { drag([at(x, level.H * 0.5), at(x, level.H - 34)], in: 0.3) }
        wait(1.3)
        while !level.hedgehog!.isThere { pull(); wait(0.1) }
        while level.hedgehog!.isThere { wait(0.1) }
        XCTAssertEqual(falls, 0)
        while !level.hedgehog!.isOnTheRoad { wait(0.1) }
        pull(); pull()
        XCTAssertEqual(falls, 1)
    }

    /// In order, but beside the hole.
    func testTheDigitMissesTheHole() {
        openHard(71)
        wait(1.6)
        let level = self.level as! SwappedDigits
        drag([middle("digit0"), middle("digit1")], in: 0.3)
        wait(0.4)
        XCTAssertEqual(level.filled, 95)
        drag([middle("digit0"), at(level.hole(in: 0.3) - 40, level.barY)], in: 0.3)
        XCTAssertEqual(falls, 1, "on what is full already")
    }

    /// Where it is not, nothing but rubbish is dug up.
    func testTheWrongPlaceInTheSand() {
        open(77)
        let level = self.level as! BlindSearch, away = at(level.spot.x > level.W / 2 ? 90 : level.W - 90, level.barY + 90)
        level.down(away)
        wait(3)
        XCTAssertEqual(level.filled, 0)
        level.move(level.spot)
        wait(1.5)
        XCTAssertEqual(level.filled, 50)
    }

    /// Six drops, and no more: one touch and the same again are forgiven, a third one is not.
    func testTheDropsOfWater() {
        for _ in 0..<20 {
            openHard(47)
            let bed = level as! LinkedPieces
            XCTAssertEqual(bed.on.count, 7)
            wait(1.6)
            press("piece3"); wait(0.1); press("piece3")
            for _ in 0..<4 { wait(0.1); if let next = bed.wanted { press("piece\(next)") } }
            wait(1)
            XCTAssertTrue(isWon && falls == 0)
        }
        openHard(47)
        wait(1.6)
        for _ in 0..<6 { press("piece0"); wait(0.1) }
        wait(1)
        XCTAssertEqual(falls, 1)
    }

    /// As in the game, but the hand stops as soon as it has seen the light under the door.
    private func crackWatched() {
        let level = self.level as! SafeCracking, watchman = level.watchman!
        var x = 0.0, way = 1.0, pace = 16.0, time = 0.0, stopped = 0.0, bolts = 0, seen = 0.0
        while !isOver {
            time += 1.0 / 60
            seen = watchman.isComing ? seen + 1.0 / 60 : 0
            if time > 1 && seen < 0.4 {
                if level.lock.drawn > bolts { bolts = level.lock.drawn; pace = 16; way = -way }
                if level.lock.isOn { stopped = 0.35 }
                else if stopped > 0 {
                    stopped -= 1.0 / 60
                    if stopped <= 0 { way = -way; pace = max(4, pace * 0.6) }
                } else {
                    x += way * pace / 60
                    if x * way > 24 { way = -way }
                }
            }
            let hand = x + sin(time * 38) * 0.4 + sin(time * 4) * 0.6
            wait(1.0 / 60) { _ in self.steered(hand) }
        }
    }

    func testTheWatchman() {
        openHard(89)
        let watchman = (level as! SafeCracking).watchman!
        hold = steered(0)
        while !watchman.isLooking { wait(0.1) }
        while watchman.isLooking { wait(0.1) }
        XCTAssertEqual(falls, 0, "a phone held still is not seen")
        while !watchman.isLooking { wait(0.1) }
        wait(1) { t in self.steered(t * 20) }
        XCTAssertEqual(falls, 1)
    }

    /// From the wrong side it holds, slowly it is a fall.
    func testTheThreePlasters() {
        openHard(67)
        wait(1.6)
        let corner = middle("corner1")
        drag([corner, at(corner.x - 280, corner.y)], in: 0.15)
        wait(0.5)
        XCTAssertEqual(falls, 0)
        drag([corner, at(corner.x + 170, corner.y)], in: 1.5)
        XCTAssertEqual(falls, 1)
    }

    /// As many sums as buttons, one right, and the two others are falls.
    func testTheSumsOnTheIcon() {
        for index in 0..<3 {
            openHard(83)
            let level = self.level as! AppShortcut, worth = level.sums.map { $0 * $1 }.sorted()
            XCTAssertEqual(worth[1], 100)
            XCTAssertEqual(UIApplication.shared.shortcutItems?.compactMap { AppShortcut.worth($0.type) }.sorted(), worth)
            wait(0.2)
            game.pressedOnIcon(worth[index])
            wait(3)
            XCTAssertEqual(isWon, index == 1)
            XCTAssertEqual(falls, index == 1 ? 0 : 1)
        }
        XCTAssertNil(AppShortcut.worth("something.else"))
    }

    /// As soon as it is let go, it is up again.
    func testTheEightSpringsBack() {
        openHard(88)
        wait(0.6)
        let eight = middle("eight")
        drag([at(eight.x, eight.y - 30), at(eight.x + 21, eight.y - 21), at(eight.x + 30, eight.y)])
        wait(0.4)
        for _ in 0..<5 { press("key"); wait(0.1) }
        XCTAssertLessThan(level.filled, 1, "eight by eight")
        XCTAssertEqual(falls, 0)
    }
}
