import XCTest
@testable import ProgressBar

/// The beginning of the game: 1 2 3 4 5 6 7 9 10 11 16 17, by their places. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWins1 = [19: "that way is to press the number, wherever it is: what is harder is to tell it from the others"]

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
    }
}
