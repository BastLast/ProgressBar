import XCTest
@testable import ProgressBar

/// Places 64, 70 to 81 in the HARDCORE mode. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsLot6: [Int: String] = [:]

    func testHardLot6() { check(hardLot6, old: SolveTests.oldStillWinsLot6) }

    var hardLot6: [Int: () -> Void] {
        [
            78: {
                let zip = self.level as! ZipFastener
                var from = self.near(zip.slider)
                self.level.down(from)
                let places: [CGFloat] = zip.threads.flatMap { (thread: CGFloat) -> [CGFloat] in [thread + 0.02, thread - 0.11] } + [1.03]
                for place in places {
                    let to = self.near(self.at(self.level.barLeft + place * self.level.barWidth, from.y))
                    for step in 1...20 where !self.isOver {
                        self.level.move(self.at(from.x + (to.x - from.x) * CGFloat(step) / 20, to.y))
                        self.wait(0.02)
                    }
                    from = to
                    self.react()
                }
                if !self.isOver { self.level.up(from) }
            },
            66: {
                let die = self.level as! SixFaces
                while let asked = die.asked, !self.isOver {
                    self.react()
                    self.hold = self.held(asked.x, asked.y, asked.z)
                    self.waitFor { die.asked != asked }
                }
                self.wait(1)
            },
            61: {
                let phone = self.level as! PhoneCall
                self.wait(1)
                self.waitFor { phone.isCalling }
                self.hold = self.held(-0.9, 0.1, 0.35)
                self.waitFor { phone.isOver }
                self.hold = Motion()
                self.wait(1)
            },
            98: {
                let robot = self.level as! StuckButton
                while !self.isOver {
                    self.wait(0.3)
                    self.react()
                    let key = self.middle("key"), turn = robot.way * .pi / 180
                    self.dragHard([key, self.at(key.x + sin(turn) * 60, key.y - cos(turn) * 60)], in: 0.25)
                    guard robot.isOut else { continue }
                    self.react()
                    self.pressHard("key")
                }
            },
            72: {
                let eye = self.level as! ShutEye, thief = self.find("ball") as! Grip
                var x = self.near(thief.center).x
                thief.start(self.at(x, self.level.barY), self.clock)
                while !self.isOver {
                    self.waitFor { eye.isShut }
                    // Walking, not running; and ears open for the first stir
                    while eye.isShut, !self.isOver {
                        x = min(x + 210 / 60, self.level.W)
                        thief.move(self.at(x, self.level.barY), self.clock)
                        self.wait(1 / 60)
                    }
                }
            }
        ]
    }
}
