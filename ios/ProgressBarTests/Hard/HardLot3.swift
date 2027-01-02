import XCTest
@testable import ProgressBar

/// The third lot of the great redraw: 79 62 63 44 81 50 59, and 23 34 28 22 14. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins3 = [
        14: "nothing harder there: a charger is told late, and is no toy",
        22: "two fingers, which only the interface tests have: here the bar is filled by hand"
    ]

    var hard3: [Int: () -> Void] {
        [
            79: {
                let trapezes = (self.level as! RubberBand).trapezes, y = self.level.barY
                self.wait(1)
                while !self.isOver {
                    let from = self.near(self.at(self.level.W / 2 - 175, y))
                    self.react()
                    self.level.down(from)
                    for step in 1...12 where !self.isOver {
                        self.level.move(self.at(from.x, from.y + 140 * CGFloat(step) / 12))
                        self.wait(0.02)
                    }
                    // Let go before it is there, and not quite when it should be
                    self.waitForTrapeze { abs(trapezes.beside(in: Trapezes.flight + 0.02)) < 12 }
                    self.wait(0.01 + Double(abs(self.near(.zero).x)) / 400)
                    self.level.up(from)
                    self.wait(1.8)
                }
            },
            62: {
                let pond = self.level as! PondReflection
                self.wait(0.6)
                while !self.isOver {
                    // Where it was when the hand made up its mind
                    let to = pond.ghost
                    self.react()
                    self.tapHard(self.at(self.level.W / 2 + to.x, self.level.barY + to.y))
                    self.wait(1.1)
                }
            },
            63: {
                self.wait(0.5)
                while !self.isOver {
                    self.react()
                    self.dragHard([self.middle("corner"), self.at(self.level.W / 2, self.level.H / 2)], in: 0.5)
                    self.wait(0.8)
                }
            },
            44: {
                let seesaw = self.level as! Seesaw
                self.wait(0.6)
                while !self.isOver {
                    self.react()
                    let from = self.middle("weight")
                    if abs(from.x - seesaw.even) > 8 { self.dragHard([from, self.at(seesaw.even, from.y)], in: 0.5) }
                    self.wait(1.6)
                }
            },
            81: {
                self.wait(0.6)
                for _ in 0..<5 where !self.isOver {
                    self.react()
                    self.dragHard([self.middle("plug"), self.at(self.level.W * 0.52, self.level.barY + 46)])
                    self.wait(0.7)
                    self.pressHard("plug")
                    self.wait(0.4)
                }
            },
            50: {
                let glass = self.level as! Hourglass
                self.wait(0.6)
                while !self.isOver {
                    self.hold = self.held(0, -0.9, 0.3)
                    self.waitFor(10) { glass.plug.isStuck }
                    self.hold = Motion()
                    self.waitFor(3) { !glass.plug.isStuck }
                }
            },
            59: {
                let room = self.level as! MarbleHerding, door = room.door
                var isDown = false
                self.wait(0.5)
                while !self.isOver {
                    let dyed = room.dyed!, isInTheWay = dyed.x > door.x - 190 && abs(dyed.y - door.y) < 110
                    guard let white = room.whites.max(by: { $0.x < $1.x }) else { self.wait(0.5); continue }
                    // The one that is not white is sent away first
                    let ball = isInTheWay ? dyed : white
                    let isBeside = ball.x > door.x - 110 && abs(ball.y - door.y) > 40
                    let goal = isInTheWay ? self.at(0, door.y) : isBeside ? self.at(door.x - 160, door.y) : self.at(door.x + 40, door.y)
                    let way = self.at(goal.x - ball.x, goal.y - ball.y), far = max(1, hypot(way.x, way.y))
                    let finger = self.near(self.at(ball.x - way.x / far * 90, ball.y - way.y / far * 90))
                    if isDown { room.move(finger) } else { room.down(finger); isDown = true }
                    self.wait(1.0 / 30)
                }
            },
            14: { self.wait(1); self.sensors.plugged = true; self.wait(0.5); self.sensors.plugged = false; self.wait(0.5) },
            22: {
                let accordion = self.level as! StretchBar
                self.wait(0.6)
                var far = 0.0
                while !self.isOver {
                    self.react()
                    let goal = accordion.played % 2 == 0 ? 100.0 : 20
                    while abs(far - goal) > 1, !self.isOver { far += (goal > far ? 1 : -1) * min(6, abs(goal - far)); accordion.stretched(far); self.wait(1.0 / 60) }
                }
            },
            23: {
                let compass = self.level as! Compass
                var heading = 20.0
                self.hold = Motion(heading: heading)
                self.wait(0.8)
                while !self.isOver {
                    self.react()
                    // Turns the shorter way round, as far as it takes
                    for _ in 0..<400 where !self.isOver {
                        let away = ((compass.target ?? heading) - heading + 540).truncatingRemainder(dividingBy: 360) - 180
                        guard abs(away) > 4 else { break }
                        heading = (heading + (away > 0 ? 2 : -2) + 360).truncatingRemainder(dividingBy: 360)
                        self.hold = Motion(heading: heading)
                        self.wait(1.0 / 60)
                    }
                    self.wait(0.9)
                }
            },
            28: {
                let bubble = self.level as! SpiritLevel
                self.wait(0.4)
                while !self.isOver {
                    // Follows the ring, late, and not quite in the middle
                    let to = bubble.aim, hand = self.near(.zero)
                    self.react()
                    for _ in 0..<12 where !self.isOver { self.hold = self.held(to.x + hand.x * 0.001, to.y + hand.y * 0.001, 1); self.wait(1.0 / 60) }
                }
            },
            34: {
                let level = self.level as! LyingBar
                var x = level.barLeft + level.barWidth - 4
                // Goes on for a while once he opens his mouth, then holds still as well as it can
                func push(for seconds: Double = .infinity, while isSo: () -> Bool = { true }) {
                    var time = 0.0
                    while !self.isOver, !level.isHonest, time < seconds, isSo() { x -= 5; level.move(self.near(self.at(x, level.barY))); self.wait(1 / 60); time += 1 / 60 }
                }
                self.wait(0.6)
                self.react()
                level.down(self.near(self.at(x, level.barY)))
                while !self.isOver, !level.isHonest {
                    push { !level.isBreathing }
                    push(for: self.late())
                    while !self.isOver, level.isBreathing || level.isSpeaking { level.move(self.near(self.at(x, level.barY))); self.wait(1 / 60) }
                    self.react()
                }
                self.wait(0.7)
            }
        ]
    }

    func testHardLot3() { check(hard3, old: SolveTests.oldStillWins3) }

    func testTheTrapeze() {
        openHard(79)
        let trapezes = (level as! RubberBand).trapezes, from = at(level.W / 2 - 175, level.barY)
        wait(2)
        for (pull, falling) in [(60, 0), (140, 1)] as [(CGFloat, Int)] {
            level.down(from)
            level.move(at(from.x, from.y + pull))
            waitForTrapeze { abs(trapezes.beside(in: Trapezes.flight)) > 90 }
            level.up(from)
            wait(0.8)
            XCTAssertEqual(falls, falling, falling == 0 ? "a hop is nothing" : "nothing to catch")
            XCTAssertEqual(trapezes.caught, 0)
        }
    }

    /// As it comes, without the delay of who would only follow it.
    private func waitForTrapeze(_ isThere: () -> Bool) {
        for _ in 0..<600 where !isOver && !isThere() { wait(1 / 60) }
    }

    func testAGhostIsNotToBeMissed() {
        openHard(62)
        wait(2)
        let to = (level as! PondReflection).ghost
        tap(at(level.W / 2 + to.x, level.barY - to.y))
        XCTAssertEqual(falls, 0, "the water only ripples")
        tap(at(level.W / 2 + to.x + 90, level.barY + to.y))
        XCTAssertEqual(falls, 1)
    }

    func testAPinnedCornerIsTorn() {
        openHard(63)
        wait(2)
        let corner = middle("corner"), W = level.W, H = level.H
        // Across from the loose one, a pin holds
        drag([at(W - corner.x, H - corner.y), at(W - corner.x, H - corner.y + 8)])
        XCTAssertEqual(falls, 0)
        drag([at(W - corner.x, H - corner.y), at(W / 2, H / 2)])
        XCTAssertEqual(falls, 1)
    }

    func testTheRobotIsNotPushedTwice() {
        openHard(81)
        wait(2)
        for push in 0...1 {
            drag([middle("plug"), at(level.W * 0.52, level.barY + 46)])
            wait(0.4)
            XCTAssertEqual(falls, push)
            wait(0.2)
        }
    }

    func testTheGlassBreaks() {
        openHard(50)
        wait(1)
        let glass = level as! Hourglass
        hold = held(0, -0.9, 0.3)
        waitFor(4) { glass.plug.isStuck }
        let filled = level.filled
        wait(2)
        XCTAssertEqual(level.filled, filled, "no sand goes by")
        XCTAssertEqual(falls, 0)
        wait(0.6)
        XCTAssertEqual(falls, 1)
    }

    func testTheWashIsDyed() {
        openHard(59)
        let room = level as! MarbleHerding, door = room.door
        wait(2)
        room.down(at(0, 0))
        for _ in 0..<1200 where falls == 0 {
            let ball = room.dyed!, isBeside = ball.x > door.x - 110 && abs(ball.y - door.y) > 40
            let goal = isBeside ? at(door.x - 160, door.y) : at(door.x + 40, door.y), way = at(goal.x - ball.x, goal.y - ball.y), far = max(1, hypot(way.x, way.y))
            room.move(at(ball.x - way.x / far * 90, ball.y - way.y / far * 90))
            wait(1.0 / 60)
        }
        XCTAssertEqual(falls, 1)
    }

    func testThePuppetTellsAnotherLie() {
        /// Pushed until he speaks, a little further than the nose goes.
        func speak() -> LyingBar {
            openHard(34)
            wait(2)
            let level = level as! LyingBar
            var x = level.barLeft + level.barWidth - 4
            level.down(at(x, level.barY))
            while !level.isBreathing { x -= 5; level.move(at(x, level.barY)); wait(1 / 60) }
            waitFor { level.isSpeaking }
            wait(0.15)
            return level
        }
        var liar = speak()
        let stuck = liar.bar.value, x = liar.barLeft + liar.barWidth * 0.5
        XCTAssertTrue((70...84).contains(stuck), "\(stuck)")
        waitFor { !liar.isSpeaking }
        XCTAssertEqual(liar.bar.value, stuck, "it does not grow back")
        XCTAssertEqual(falls, 0, "held still")
        liar.move(at(x, liar.barY))
        XCTAssertLessThan(liar.bar.value, stuck, "then it goes on")
        liar = speak()
        liar.move(at(x, liar.barY))
        XCTAssertEqual(falls, 1, "pushed while he speaks")
        liar = speak()
        liar.up(at(x, liar.barY))
        XCTAssertEqual(falls, 1, "let go")
        // However fast, he has his say
        openHard(34)
        wait(2)
        drag([at(level.barLeft + level.barWidth, level.barY), at(0, level.barY)], in: 0.1, up: false)
        XCTAssertGreaterThan(level.bar.value, 69)
    }

    func testTheTuneIsPlayedInOneGo() {
        openHard(22)
        wait(2)
        let accordion = level as! StretchBar
        accordion.released()
        XCTAssertEqual(falls, 0)
        for far in [100.0, 20, 100] { accordion.stretched(far) }
        XCTAssertEqual(level.filled, 60)
        accordion.released()
        XCTAssertEqual(falls, 1)
    }
}
