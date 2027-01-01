import XCTest
@testable import ProgressBar

/// Lot 7 of the great redraw: 88 83 67 89 47 77, and 48 84 94 82 71. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins7: [Int: String] = [83: "the same press on the icon, where there are now three buttons: which one is right is asked below"]

    var hard7: [Int: () -> Void] {
        [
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
                    self.dragHard([self.at(eight.x, eight.y - 30), self.at(eight.x + 21, eight.y - 21), self.at(eight.x + 30, eight.y)])
                    self.react()
                    self.pressHard("key")
                    self.wait(1.3)
                }
            }
        ]
    }

    func testHardLot7() { check(hard7, old: SolveTests.oldStillWins7) }

    /// The phone held as a steering wheel, turned clockwise by so much.
    func steered(_ degrees: Double) -> Motion { let turn = degrees * .pi / 180; return held(-sin(turn) * 0.9, cos(turn) * 0.9, 0.43) }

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

    /// Left alone, it is up again, and what it slept stays.
    func testTheEightSleepsBadly() {
        openHard(88)
        wait(0.6)
        let eight = middle("eight")
        func lay() { drag([at(eight.x, eight.y - 30), at(eight.x + 21, eight.y - 21), at(eight.x + 30, eight.y)]) }
        lay()
        wait(1.6)
        for _ in 0..<5 { press("key"); wait(0.1) }
        XCTAssertEqual(level.filled, 0, "a few sheep are worth nothing")
        lay()
        press("key")
        wait(1.5)
        XCTAssertEqual(level.filled, 100 / 3, accuracy: 0.1)
        XCTAssertEqual(falls, 0)
    }
}
