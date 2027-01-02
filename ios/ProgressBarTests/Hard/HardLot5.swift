import XCTest
@testable import ProgressBar

/// Lot 5 of the great redraw: 58 40 65 85 92 49 64, and 25 30 102 32 29 31. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins5 = [32: "started again, it goes by the clock of this Mac, which may be right by chance; see testTheBellIsCounted",
                                31: "nothing harder there: the menu of the phone cannot be made harder, only longer",
                                102: "the same slide, whose end is never at the same place: now and then it is where it was"]

    var hard5: [Int: () -> Void] {
        [
            // All of it backwards, and no click before the arrow is there
            65: {
                let mouse = self.level as! MouseArrow
                self.wait(1.5)
                while !self.isOver {
                    self.react()
                    for _ in 0..<6 {
                        let far = self.at((mouse.key.x - mouse.tip.x) / mouse.faster, (mouse.key.y - mouse.tip.y) / mouse.faster)
                        if hypot(far.x, far.y) < 12 { break }
                        let start = self.at(self.level.W / 2 - far.x / 2, 250 - far.y / 2)
                        self.dragHard([start, self.at(start.x + far.x, start.y + far.y)], in: 0.3)
                        self.wait(0.45)
                    }
                    self.tapHard(self.at(self.level.W / 2, 60))
                    self.wait(0.5)
                }
            },
            // The sign goes by: the moon is let go where it turns back
            85: {
                let sign = self.level as! MissingZero
                self.waitFor { sign.socket.x < self.level.W / 2 - 135 }
                self.dragHard([self.middle("moon"), sign.socket], in: 0.3)
                self.wait(0.8)
            },
            // One turn, then back as soon as the arrow says so
            25: {
                let table = self.level as! SpinPhone
                self.wait(1.5)
                self.hold.spin = -2.6
                self.waitFor(8) { table.isComingBack }
                self.hold.spin = 2.6
                self.wait(4)
            },
            // Counted from the last second that was seen
            32: {
                let tower = self.level as! MinuteStrike
                tower.now = { [unowned tower] in Date(timeIntervalSince1970: 1_800_000_003 + tower.time) }
                let late = self.trembles * 0.25
                self.waitFor(30) { tower.time > 16.95 + late }
                self.pressHard("key")
                self.wait(0.6)
            },
            29: { self.wait(2); self.level.slept(); self.level.woke(after: 10 + self.trembles * 1.8); self.wait(0.5) },
            31: { self.wait(2); _ = self.solveWithThePhone(31); self.wait(0.5) },
            // A little further each time, until it is full, then not a move
            102: {
                self.wait(1.5)
                let p = self.at(self.level.W / 2, self.level.barY + 72)
                for _ in 0..<40 where !self.isOver {
                    let missing = CGFloat(100 - self.level.filled)
                    if missing <= 1 { self.wait(1.8); continue }
                    self.dragHard([p, self.at(p.x + max(7, min(90, missing * 1.3)), p.y)], in: 0.25)
                    self.wait(0.35)
                }
            },
            // Round and round, the wrong way
            58: {
                let clock = self.level as! WrongClock
                clock.now = { Date(timeIntervalSince1970: 1_800_000_000) }
                let parts = Calendar.current.dateComponents([.hour, .minute], from: clock.now()), wanted = Double(parts.hour! % 12 * 60 + parts.minute!)
                self.wait(1.6)
                while !self.isOver {
                    self.react()
                    let away = (wanted - clock.minutes + 1080).truncatingRemainder(dividingBy: 720) - 360
                    if abs(away) < 3 { self.wait(1.2); continue }
                    let from = clock.minutes, steps = max(2, Int(abs(away) / 60 * 12))
                    self.dragHard((0...steps).map { step in
                        let angle = (from + away * Double(step) / Double(steps)) / 60 * 2 * .pi
                        return self.at(clock.middle.x + 72 * CGFloat(sin(angle)) * clock.way, clock.middle.y - 72 * CGFloat(cos(angle)))
                    }, in: 1 + abs(away) / 60)
                }
            },
            // The other till each time, once they have made up their mind
            40: {
                let shop = self.level as! OtherQueue
                self.wait(1.5)
                while !self.isOver {
                    self.waitFor { !shop.isChanging }
                    self.pressHard(shop.mine == 0 ? "bottom" : "top")
                    self.wait(0.3)
                }
            },
            // Twelve signs, each once
            49: {
                self.wait(1.6)
                let field = self.find("field") as! UITextField
                for sign in "maison-1984!b" where !self.isOver {
                    field.text! += String(sign)
                    field.sendActions(for: .editingChanged)
                    self.wait(0.25)
                }
                self.wait(0.6)
            },
            // Two touches to skip, then one each time enough has come
            64: {
                let video = self.level as! VideoBar, right = self.at(self.level.W * 0.8, self.level.below)
                while !self.isOver {
                    self.waitFor { video.loaded - video.filled >= 11 || video.loaded == 100 }
                    self.tapHard(right); self.wait(0.15); self.tapHard(right)
                    while video.loaded - video.filled >= 11 || video.loaded == 100, !self.isOver { self.wait(0.2); self.tapHard(right) }
                    self.wait(0.7)
                }
            },
            // At the pace seen before the house, whatever it is
            92: {
                let street = self.level as! BehindTheWall
                // Counted rather than seen, so nobody is late, but never quite right
                let late = self.trembles * 0.2
                while street.reached < 100 + min(0, late) * 25, !self.isOver { self.wait(1 / 60) }
                if late > 0 { self.wait(late) }
                self.pressHard("key")
                self.wait(1)
            }
        ]
    }

    /// How far a hand of flesh is from what it means to do, from -1 to 1; 0 for the sure one.
    private var trembles: Double { Double(near(.zero).x) / 6 }

    /// A whole turn is no fault: it is further than what is enough.
    func testAWholeTurnOfTheRecord() {
        openHard(25)
        let table = level as! SpinPhone
        wait(1.5)
        hold.spin = -2.6
        wait(2 * .pi / 2.6 + 0.15)
        XCTAssertTrue(table.isComingBack)
        XCTAssertEqual(falls, 0)
        wait(1.2)
        XCTAssertEqual(falls, 1, "still the same way")
    }

    /// When the minute is half over, and hardly before it strikes: too early both times.
    func testTheBellIsRungTooSoon() {
        for second in [10, 19.6] as [Double] {
            openHard(32)
            (level as! MinuteStrike).now = { Date(timeIntervalSince1970: 1_800_000_000 + second) }
            wait(1.6)
            press("key")
            XCTAssertEqual(falls, 1)
            XCTAssertFalse(isWon)
        }
    }

    /// Ten seconds in the dark, then the time to unlock the phone.
    func testTheNapAndTheUnlocking() {
        openHard(29)
        wait(2)
        level.slept()
        level.woke(after: 15)
        wait(0.5)
        XCTAssertTrue(isWon)
    }

    /// A nap too short or too long is told, then costs a fall.
    func testTheNapIsTold() {
        for nap in [4, 20] as [Double] {
            openHard(29)
            wait(2)
            level.slept()
            level.woke(after: nap)
            wait(1)
            XCTAssertEqual(falls, 0, "the time to read it")
            XCTAssertEqual(level.filled, min(nap, 9) * 10, accuracy: 0.1)
            wait(1)
            XCTAssertEqual(falls, 1)
        }
    }

    /// It is shown before it costs anything.
    func testASignThatComesTwice() {
        openHard(49)
        wait(1.6)
        let field = find("field") as! UITextField
        field.text = "abca"
        field.sendActions(for: .editingChanged)
        wait(0.7)
        XCTAssertEqual(falls, 0)
        XCTAssertNotNil(field.attributedText?.attribute(.backgroundColor, at: 3, effectiveRange: nil))
        XCTAssertNil(field.attributedText?.attribute(.backgroundColor, at: 1, effectiveRange: nil))
        wait(0.4)
        XCTAssertEqual(falls, 1)
    }

    /// As fair at any pace, and judged as the finger lands.
    func testTheDoorIsJudgedInSeconds() {
        for (early, isFair) in [(0.2, true), (0.32, false)] as [(Double, Bool)] {
            for _ in 0..<6 {
                openHard(92)
                let street = level as! BehindTheWall
                wait(1)
                let from = street.reached
                wait(1)
                let pace = street.reached - from
                while street.reached < 100 - pace * early { wait(1 / 60) }
                (find("key") as! UIControl).sendActions(for: .touchDown)
                wait(1)
                XCTAssertEqual(isWon, isFair, "\(early) s early at \(pace)")
            }
        }
    }

    /// The sky holds it, whoever changes their mind; not the street.
    func testTheMoonFallsBesideTheSign() {
        openHard(85)
        wait(1.6)
        let moon = middle("moon"), socket = (level as! MissingZero).socket
        drag([moon, at(moon.x + 60, moon.y)]); wait(0.5)
        XCTAssertEqual(falls, 0)
        drag([middle("moon"), at(socket.x + 150, socket.y)]); wait(0.1)
        XCTAssertEqual(falls, 1)
        XCTAssertFalse(isWon)
    }

    func testHardLot5() { check(hard5, old: SolveTests.oldStillWins5) }
}
