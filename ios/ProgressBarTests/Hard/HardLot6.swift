import XCTest
@testable import ProgressBar

/// Places 64, 70 to 81 in the HARDCORE mode. See HardHarness, and Hard0 for examples.
extension SolveTests {
    /// The way of the game still wins these, and why.
    static let oldStillWinsLot6: [Int: String] = [
        35: "one signal more and shorter ones, which are for the hand to tell apart: a robot is told what they are",
        75: "a robot is told which bar is short; the eye has to look for it again",
        60: "a good throw stays one: the basket only has to be followed, and a miss costs"
    ]

    func testHardLot6() { check(hardLot6, old: SolveTests.oldStillWinsLot6) }

    var hardLot6: [Int: () -> Void] {
        [
            101: {
                let rink = self.level as! MirrorBalls, high = rink.room.height, half = MirrorBalls.block + MirrorBalls.radius, block = rink.blockAt!
                // So far from the mirror, and so far down, as any hand would: both follow
                func slide(_ x: CGFloat, _ y: CGFloat) {
                    guard !self.isOver else { return }
                    let from = self.near(self.at(self.level.W * 0.25, self.level.barY + 120))
                    self.react()
                    self.drag([from, self.at(from.x - x, from.y + y)], in: 0.3 + Double(max(abs(x), abs(y))) / 700)
                }
                self.wait(0.4)
                for _ in 0..<4 where !self.isOver {
                    // Both in the corner by the mirror
                    slide(0, -400); slide(-400, 0)
                    let apart = CGPoint(x: rink.hole(0).x - rink.hole(1).x, y: rink.hole(1).y - rink.hole(0).y)
                    // Over the block, then down: the left one is held back
                    slide(block.x - rink.balls[0].at.x, 0)
                    slide(0, block.y - half - rink.balls[0].at.y + apart.y)
                    slide(0, -3)
                    // Round it, beside it, then towards the mirror: held back again
                    slide(block.x + half + 12 - rink.balls[0].at.x, 0)
                    slide(0, min(block.y, high) - rink.balls[0].at.y)
                    slide(-(rink.balls[0].at.x - block.x - half) - (apart.x - (rink.balls[0].at.x - rink.balls[1].at.x)), 0)
                    for _ in 0..<5 where !self.isOver { slide(rink.hole(0).x - rink.balls[0].at.x, rink.hole(0).y - rink.balls[0].at.y) }
                }
            },
            80: {
                // A finger that follows what it sees, a little late
                let work = self.level as! FloatingPieces, middle = self.near(self.at(self.level.W / 2, self.level.below))
                var finger = middle
                self.wait(0.5)
                self.react()
                self.level.down(middle)
                while !self.isOver {
                    let way = work.left * FloatingPieces.reach * 0.25
                    finger = self.at(finger.x - CGFloat(way.x), finger.y - CGFloat(way.y))
                    self.level.move(finger)
                    self.wait(0.05)
                }
            },
            35: {
                let telegraph = self.level as! SecretSignals, key = self.find("key") as! Key
                while !self.isOver {
                    self.waitFor { telegraph.isListening }
                    for long in telegraph.message where !self.isOver {
                        key.sendActions(for: .touchDown)
                        self.wait(long ? 0.38 : 0.1)
                        key.sendActions(for: .touchUpInside)
                        self.wait(0.15)
                    }
                }
            },
            75: {
                self.wait(2.8)
                while !self.isOver { let short = self.middle("stuck"); self.react(); self.tapHard(short); self.wait(0.6) }
            },
            55: {
                self.wait(1.5)
                while !self.isOver {
                    let middle = self.at(self.level.W / 2, self.level.H / 2)
                    self.react()
                    self.tapHard(middle)
                    self.wait(0.12)
                    self.tapHard(middle)
                    self.wait(0.4)
                }
            },
            97: {
                // Away from the bar, and never still
                let far = self.at(self.level.W * 0.78, 90)
                self.wait(1)
                self.level.down(self.near(far))
                var way: CGFloat = 1
                while !self.isOver {
                    way = -way
                    for step in 0..<8 where !self.isOver {
                        self.level.move(self.near(self.at(far.x + way * (CGFloat(step) * 14 - 50), far.y + way * 12)))
                        self.wait(0.02)
                    }
                }
            },
            73: {
                while !self.isOver {
                    self.waitFor { self.find("left").alpha == 1 }
                    let minus = (self.find("left") as! Key).title == "+" ? "right" : "left"
                    self.react()
                    self.pressHard(minus)
                    self.wait(0.1)
                }
            },
            60: {
                while !self.isOver {
                    let ball = self.near(self.middle("ball")), number = self.level.number.frame
                    let hoop = self.near(self.at(number.maxX - 34, number.midY))
                    self.drag([ball, self.at(ball.x + (hoop.x - ball.x) * 0.3, ball.y + (hoop.y - ball.y) * 0.3)], in: 0.09)
                    self.wait(2.6)
                }
            },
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
                self.wait(3)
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

    /// Between two calls there is nobody; and a sensor that blinks loses neither the call nor what was heard.
    func testThePhoneIsAnsweredWhileItRings() {
        for isCalled in [true, false] {
            openHard(61)
            let phone = level as! PhoneCall
            waitFor { phone.isCalling }
            if !isCalled { waitFor { !phone.isCalling }; wait(1) }
            hold = held(-0.9, 0.1, 0.35)
            for _ in 0..<8 where !isOver { sensors.near = true; wait(0.35); sensors.near = false; wait(0.05) }
            XCTAssertEqual(isWon, isCalled)
            XCTAssertEqual(falls, isCalled ? 0 : 1)
            hold = Motion()
        }
    }

    /// The face asked is read on the screen, flat or upright: neither is ever a wrong one.
    func testTheFacesThatLetTheOthersBeRead() {
        openHard(66)
        let die = level as! SixFaces
        let faces = [[0, 0, 1], [0, 1, 0], [1, 0, 0]] as [SIMD3<Double>]
        func show(_ face: SIMD3<Double>, _ seconds: Double) { hold = held(face.x, face.y, face.z); wait(seconds) }
        for face in faces.prefix(2) + faces.prefix(2) { show(face, 3) }
        XCTAssertEqual(falls, 0)
        show(die.asked == faces[2] ? -faces[2] : faces[2], 2)
        XCTAssertEqual(falls, 1, "on its side, which nobody asked for")
        hold = Motion()
    }

    /// The bar says that it goes, and a finger already on its way is not to blame; any later, it is.
    func testTheShortBarGoes() {
        for (late, cost) in [(0.2, 0), (0.5, 1)] as [(Double, Int)] {
            openHard(75)
            wait(2.8)
            let bar = find("stuck"), place = middle("stuck")
            waitFor { bar.transform != .identity }
            XCTAssertTrue(find("stuck") === bar, "it trembles before it goes")
            waitFor { self.find("stuck") !== bar }
            wait(late)
            tap(place)
            wait(0.1)
            // The new one may be just beside
            if level.isWon || middle("stuck").distance(to: place) < 70 { continue }
            XCTAssertEqual(falls, cost, "\(late) s late")
        }
    }

    /// The bite is felt well before pulling harder is a fall.
    func testTheZipIsForced() {
        for (further, cost) in [(0.1, 0), (0.14, 1)] as [(CGFloat, Int)] {
            openHard(78)
            wait(1.6)
            let zip = level as! ZipFastener, from = zip.slider
            drag([from, at(level.barLeft + (zip.threads[0] + further) * level.barWidth, from.y)], in: 0.5, up: false)
            XCTAssertTrue(zip.isStuck)
            XCTAssertEqual(falls, cost)
        }
    }
}
