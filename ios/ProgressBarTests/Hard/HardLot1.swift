import XCTest
@testable import ProgressBar

/// The beginning of the game: 1 2 3 4 5 6 7 9 10 11 16 17, by their places. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins1 = [19: "that way is to press the number, wherever it is: what is harder is to tell it from the others",
                                9: "that way is told where the button is: what is harder is to follow one that does not wait"]

    /// Whether the hand that plays is that of a machine.
    private var isSteadyHand: Bool { near(.zero) == .zero && near(.zero) == .zero }

    var hard1: [Int: () -> Void] {
        [
            // Only on a plus
            1: {
                let button = self.level as! OneButton
                self.wait(1.5)
                while !self.isOver { self.waitFor { button.isPlus }; self.pressHard("key"); self.wait(0.1) }
            },
            2: {
                self.wait(0.5)
                var turn = 0
                while !self.isOver { self.pressHard(turn % 2 == 0 ? "left" : "right"); turn += 1; self.wait(0.17) }
            },
            19: {
                self.wait(1.5)
                while !self.isOver { self.wait(0.3); self.react(); self.pressHard("number") }
            },
            // Towards the skittle
            4: {
                let lane = self.level as! RollingBall
                self.wait(1.5)
                while !self.isOver { self.waitFor { lane.isReady }; if !self.isOver { self.swipe(-200 * lane.side) }; self.wait(0.1) }
            },
            // The place where the note is right, as it goes
            8: {
                let horn = self.level as! SliderStop, thumb = self.middle("thumb"), grip = self.find("thumb") as! Grip
                self.wait(1.6)
                self.level.touched(thumb)
                grip.start(thumb, 0)
                var seen = horn.peak, frame = 0
                while !self.isOver && frame < 1_200 {
                    // A hand corrects itself four times a second
                    if self.isSteadyHand || frame % 15 == 0 { seen = horn.peak }
                    grip.move(self.at(thumb.x + SliderStop.travel * CGFloat(seen), thumb.y), Double(frame) / 60)
                    self.wait(1 / 60)
                    frame += 1
                }
            },
            // Followed from ledge to ledge
            9: {
                self.wait(1.5)
                while !self.isOver { self.wait(0.22); self.react(); self.pressHard("key") }
            },
            // Held, and followed on the ice
            12: {
                let button = self.level as! HoldButton, start = self.middle("key")
                self.wait(1.5)
                self.level.touched(start)
                self.level.down(start)
                var frame = 0
                while !self.isOver && frame < 1_200 {
                    if self.isSteadyHand || frame % 15 == 0 { self.level.move(self.near(self.at(start.x + button.x, start.y))) }
                    self.wait(1 / 60)
                    frame += 1
                }
            },
            // A digit at a time: both ways from where it is, as long as it gets warmer
            13: {
                self.wait(1.5)
                for index in 0..<4 {
                    var best = (self.level.filled, 0), turn = 0
                    while turn < 9 && !self.isOver {
                        self.pressHard("digit\(index)")
                        turn += 1
                        self.wait(0.85)
                        self.react()
                        if self.level.filled > best.0 { best = (self.level.filled, turn) } else if turn > best.1 + 1 && best.1 > 0 { break }
                    }
                    for _ in 0..<(best.1 - turn + 10) % 10 where !self.isOver { self.pressHard("digit\(index)"); self.wait(0.12) }
                    self.wait(0.85)
                }
            },
            // One end, then the other
            91: {
                self.wait(1.5)
                for side in [1, -1] as [CGFloat] {
                    let end = self.at(self.level.W / 2 + side * 205, self.level.barY + 152)
                    self.react()
                    self.dragHard([end, self.at(end.x + side * 80, end.y + 30)])
                    self.wait(0.5)
                }
                self.wait(0.6)
            },
            // Night, until the owl is out, then day
            6: {
                let style = self.window.traitCollection.userInterfaceStyle
                self.wait(1.5)
                self.window.overrideUserInterfaceStyle = style == .dark ? .light : .dark
                self.window.layoutIfNeeded()
                self.wait(1.5)
                self.window.overrideUserInterfaceStyle = style
                self.window.layoutIfNeeded()
                self.wait(1)
            },
            // As it gets there, which is seen coming
            10: {
                let table = self.level as! PingPong
                self.wait(1.5)
                self.swipe(200)
                var turn = -1
                while !self.isOver {
                    self.waitFor { table.way < 0.6 && table.way > 0.5 }
                    self.wait(max(0, 0.32 - (self.isSteadyHand ? 0 : 0.25)))
                    if !self.isOver { self.swipe(CGFloat(turn) * 200) }
                    turn = -turn
                }
            }
        ]
    }

    func testHardLot1() { check(hard1, old: SolveTests.oldStillWins1) }

    /// A minus, another number, the other way: each is a fall, and only one.
    func testTheBeginningHasItsFalls() {
        openHard(1)
        wait(1.6)
        press("key")
        press("key")
        XCTAssertEqual(falls, 0, "the finger was already on its way")
        wait(0.3)
        press("key")
        XCTAssertEqual(falls, 1, "a minus")
        openHard(4)
        wait(1.6)
        swipe(200 * (level as! RollingBall).side)
        XCTAssertEqual(falls, 1, "the wrong way")
        openHard(10)
        wait(1.6)
        swipe(200)
        wait(2)
        XCTAssertEqual(falls, 1, "missed")
        for pull in [[1, 1], [0]] as [[CGFloat]] {
            openHard(91)
            wait(1.6)
            for side in pull {
                let from = side == 0 ? at(level.W / 2 - 90, level.barY + 60) : at(level.W / 2 + 205, level.barY + 152)
                drag([from, at(from.x + (side == 0 ? -90 : 80), from.y)])
                wait(0.4)
            }
            XCTAssertEqual(falls, 1, "the same end again, or a loop")
        }
    }
}
