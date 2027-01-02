import XCTest

/// Real fingers on the real game. The points are those of its canvas, as the levels are drawn on it.
class Player: XCTestCase {
    let app = XCUIApplication()
    var zoom: CGFloat = 1, corner = CGPoint.zero
    var W: CGFloat = 0, H: CGFloat = 0
    var barY: CGFloat { (H * 0.428).rounded() }
    var below: CGFloat { barY + (H - barY) / 2 }
    var barLeft: CGFloat { W * 0.07 }
    var barWidth: CGFloat { W * 0.86 }

    override func setUp() { continueAfterFailure = false }

    func launch(_ arguments: String...) {
        app.launchArguments = ["-clean", "YES", "-AppleLanguages", "(en)"] + arguments
        start()
    }

    private func start() {
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        let size = app.windows.firstMatch.frame.size
        zoom = min(size.width / 760, size.height / 400)
        W = min(920, size.width / zoom)
        H = min(570, size.height / zoom)
        corner = CGPoint(x: (size.width - W * zoom) / 2, y: (size.height - H * zoom) / 2)
    }

    func open(_ id: Int, _ arguments: String...) { open(id, arguments) }

    func open(_ id: Int, _ arguments: [String]) {
        app.launchArguments = ["-clean", "YES", "-AppleLanguages", "(en)", "-id", String(id)] + arguments
        start()
        XCTAssertTrue(app.otherElements["bar"].waitForExistence(timeout: 20) || number.exists || app.otherElements["weight"].exists)
    }

    var number: XCUIElement { app.staticTexts["number"] }

    /// Nothing else is won: the first level comes next, or the second one after it.
    /// It takes a few seconds, or a good minute on the machines of GitHub.
    func assertWon(_ id: Int) {
        let next = NSPredicate(format: "label == %@", id == 1 ? "2" : "1")
        let won = expectation(for: next, evaluatedWith: number)
        XCTAssertEqual(XCTWaiter.wait(for: [won], timeout: 90), .completed, "\(id) is not won")
    }

    /// Presses the Home button until the game has left the screen: the simulator may miss the first press.
    func leave() {
        for _ in 0..<6 {
            XCUIDevice.shared.press(.home)
            let gone = expectation(for: NSPredicate { app, _ in (app as? XCUIApplication)?.state != .runningForeground }, evaluatedWith: app)
            if XCTWaiter.wait(for: [gone], timeout: 5) == .completed { return }
        }
        XCTFail("the game does not leave the screen")
    }

    /// Something drawn where it pleases, taken by its middle and moved by so much.
    func pull(_ element: XCUIElement, _ x: CGFloat, _ y: CGFloat) {
        let from = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.3, thenDragTo: from.withOffset(CGVector(dx: x * zoom, dy: y * zoom)))
    }

    func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: corner.x + x * zoom, dy: corner.y + y * zoom))
    }

    func drag(_ x: CGFloat, _ y: CGFloat, _ toX: CGFloat, _ toY: CGFloat, hold: Double = 0) {
        at(x, y).press(forDuration: 0.05, thenDragTo: at(toX, toY), withVelocity: .default, thenHoldForDuration: hold)
    }
}

final class FirstTouchTests: Player {
    func testOneButton() { open(1); for _ in 0..<5 { app.buttons["key"].tap() }; assertWon(1) }
    func testTwoButtons() { open(2); for turn in 0..<8 { app.buttons[turn % 2 == 0 ? "left" : "right"].tap() }; assertWon(2) }
    func testRollingBall() { open(4); for _ in 0..<5 { drag(W * 0.3, H * 0.8, W * 0.6, H * 0.8) }; assertWon(4) }
    func testSliderStop() { open(8); pull(app.otherElements["thumb"], 220 * 0.62, 0); assertWon(8) }
    /// The system gives its keyboard back to a field on the way in, even one that has just left the screen.
    func testTheKeyboardGoesWithItsLevel() {
        for mode in [["-hard", "YES"], []] {
            for pause in [0, 0.5] {
                app.terminate()
                open(49, mode)
                let keyboard = app.keyboards.firstMatch
                XCTAssertTrue(keyboard.waitForExistence(timeout: 5), "the field asks for it")
                let back = at(28, 32)
                leave()
                app.activate()
                Thread.sleep(forTimeInterval: pause)
                // Lost if the window is still turning
                for _ in 0..<3 where !app.buttons["play"].exists { back.tap(); _ = app.buttons["play"].waitForExistence(timeout: 2) }
                XCTAssertTrue(app.buttons["play"].exists, "the level is left")
                sleep(2)
                XCTAssertFalse(app.keyboards.firstMatch.exists, "\(mode) after \(pause): nothing to type in here")
            }
        }
    }

    func testHoldButton() { open(12); app.buttons["key"].press(forDuration: 15); assertWon(12) }
    func testNumberButton() { open(19); for _ in 0..<5 { at(W / 2, barY / 2).tap() }; assertWon(19) }
    func testWavingHand() { open(21); for window in 0..<5 { sleep(2); at(W / 2 + barWidth * (CGFloat(window) - 2.5) / 6, barY + 53).press(forDuration: 1.2) }; assertWon(21) }
    func testStretchBar() { open(22); app.windows.firstMatch.pinch(withScale: 4, velocity: 3); assertWon(22) }
    func testGoBack() { open(33); for _ in 0..<3 { drag(4, H / 2, W * 0.4, H / 2) }; assertWon(33) }
    func testLyingBar() { open(34); drag(barLeft + barWidth - 2, barY, barLeft - 10, barY, hold: 0.2); assertWon(34) }
    func testHiddenBar() {
        open(42)
        drag(W / 2, 4, W / 2, H * 0.7)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        assertWon(42)
    }
}

final class ObjectTests: Player {
    func testMissingPiece() { open(37); drag(W / 2, below, W / 2 + 10, barY); assertWon(37) }
    func testSliceBar() { open(43); drag(barLeft + barWidth * 0.63, barY - 60, barLeft + barWidth * 0.63, barY + 70); assertWon(43) }
    /// Nearer to the middle, where its weight is that of the child: the game forgives some 20 points on each side.
    func testSeesaw() { open(44); pull(app.otherElements["weight"], (barWidth / 2 - 102) * 0.64, 0); assertWon(44) }
    func testNumberPadlock() {
        open(52)
        app.buttons["digit0"].tap()
        sleep(2)
        XCTAssertNotEqual(number.label, "1")
        for _ in 0..<4 { app.buttons["digit0"].tap() }
        for _ in 0..<4 { app.buttons["digit1"].tap() }
        assertWon(52)
    }
    func testUmbrella() { open(53); drag(W / 2, H * 0.55, W / 2, H * 0.55 - 170, hold: 0.5); assertWon(53) }
    func testLeakyBar() { open(41); for hole in [0.35, 0.62, 0.86] as [CGFloat] { at(barLeft + barWidth * hole, barY).press(forDuration: 4) }; assertWon(41) }
    func testPondReflection() {
        open(62)
        for (x, y) in [(0.24, 54), (0.14, 100), (0.33, 76)] as [(CGFloat, CGFloat)] { at(W * x, barY - y).tap(); usleep(500_000) }
        assertWon(62)
    }
    func testSticker() { open(63); drag(W - 45, H - 35, W * 0.25, H * 0.25); assertWon(63) }
    func testSwappedDigits() { open(71); sleep(2); drag(W / 2 - 33, barY / 2, W / 2 + 45, barY / 2); sleep(1); drag(W / 2 + 33, barY / 2, W / 2 + 120, barY); assertWon(71) }
    func testWrongOnPurpose() { open(73); for _ in 0..<5 { app.buttons[app.buttons["left"].label == "−" ? "left" : "right"].tap() }; assertWon(73) }
    func testUnlockedPadlock() {
        open(76)
        let here = number.label
        for turn in 0..<8 { app.buttons["digit\(turn % 4)"].tap() }
        XCTAssertNotEqual(number.label, "1")
        // A pull too short to be felt is made again
        // The lock is lower on a taller screen
        let top = H * 0.26 + 30 + (H - 400) * 0.35
        for _ in 0..<2 where number.label == here { drag(W / 2, top, W / 2, top - 100, hold: 0.3); sleep(1) }
        assertWon(76)
    }
    func testUsbKey() {
        open(81)
        let y = barY + 46, x = barLeft + 113
        func push() { drag(x, y, W * 0.52, y); sleep(1) }
        push(); at(x, y).tap(); usleep(400_000); push(); at(x, y).tap(); usleep(400_000); push()
        assertWon(81)
    }
    func testMissingZero() { open(85); pull(app.otherElements["moon"], barWidth * 0.26 + 21, 96 + 90); assertWon(85) }
    func testAroundTheScreen() { open(90); drag(W * 0.3, H * 0.25, W * 0.7, H * 0.25); sleep(6); for side in [-0.2, 0.2, -0.2, 0.2] as [CGFloat] { drag(W * (0.5 - side), H * 0.25, W * (0.5 + side), H * 0.25); sleep(3) }; assertWon(90) }
    func testShoeLace() { open(91); drag(W / 2 + 210, barY + 150, W / 2 + 290, H - 20); assertWon(91) }
    /// One too many first, then all by the bar: dragged, then touched.
    func testPouringGlasses() {
        open(96)
        let tank = app.otherElements["tank"], big = app.otherElements["glass5"], small = app.otherElements["glass3"]
        func holds(_ element: XCUIElement, _ value: String) {
            let told = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
            XCTAssertEqual(XCTWaiter.wait(for: [told], timeout: 30), .completed, "\(element.value ?? "nothing") instead of \(value)")
        }
        drag(W / 2 + 262, barY + 150, W / 2, barY)
        sleep(4)
        holds(tank, "3/5")
        holds(small, "3/3")
        drag(W / 2, barY, W / 2 - 262, barY + 120)
        holds(tank, "0/5")
        small.tap()
        big.tap()
        holds(big, "5/5")
        drag(W / 2 - 262, barY + 120, W / 2, barY)
        assertWon(96)
    }
}

/// The phone held as the debug source of motion says.
final class PhoneTests: Player {
    private func play(_ id: Int, _ gesture: String) { open(id, "-gesture", gesture); assertWon(id) }

    func testStandUp() { play(11, "stand") }
    func testShakePhone() { play(18, "shake") }
    func testCompass() { play(23, "north") }
    func testSpinPhone() { play(25, "spin") }
    func testCardGame() { play(27, "face") }
    func testSpiritLevel() { play(28, "flat") }
    func testWeightless() { play(36, "drop") }
    func testKnockKnock() { play(38, "knock") }
    func testLullaby() { play(46, "rock") }
    func testHourglass() { play(50, "upside") }
    func testCameraHole() { play(54, "steer") }
    func testPhoneCall() { play(61, "ear") }
}

/// Left in the middle of a level, in every way there is, then found again on its side.
final class ReturnTests: Player {
    override func setUpWithError() throws { try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad) }

    private let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    private func assertOnItsSide(_ way: String) {
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30), way)
        sleep(2)
        let picture = XCUIScreen.main.screenshot(), screen = picture.image.size
        let kept = XCTAttachment(screenshot: picture)
        kept.name = way
        kept.lifetime = .keepAlways
        add(kept)
        XCTAssertGreaterThan(screen.width, screen.height, way)
    }

    func testFromAnotherApp() {
        open(14)
        let other = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        other.launch()
        XCTAssertTrue(other.wait(for: .runningForeground, timeout: 30))
        sleep(1)
        app.activate()
        assertOnItsSide("another app")
    }

    func testFromTheHomeScreen() {
        open(14)
        leave()
        sleep(2)
        app.activate()
        assertOnItsSide("home screen")
    }

    /// The game is only covered, and never goes to the background.
    func testFromTheControlCentre() {
        open(14)
        let edge = system.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.01))
        edge.press(forDuration: 0.05, thenDragTo: system.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7)))
        sleep(2)
        system.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.95)).tap()
        sleep(1)
        app.activate()
        assertOnItsSide("control centre")
    }

    func testFromTheAppSwitcher() {
        open(14)
        let low = system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.995))
        for _ in 0..<2 { low.press(forDuration: 0.1, thenDragTo: system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 1) }
        sleep(1)
        system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        app.activate()
        assertOnItsSide("app switcher")
    }

    /// Asleep in the hand of the player: the screen of a locked iPhone stands upright.
    func testFromTheLockScreen() {
        open(14)
        let press = NSSelectorFromString("pressLockButton")
        XCUIDevice.shared.perform(press)
        sleep(3)
        XCUIDevice.shared.press(.home)
        sleep(1)
        system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)).press(forDuration: 0.05, thenDragTo: system.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        sleep(2)
        app.activate()
        assertOnItsSide("lock screen")
    }

    /// Whichever level follows, once back.
    func testTheNextLevelToo() {
        open(1)
        leave()
        sleep(1)
        app.activate()
        sleep(2)
        for _ in 0..<5 { app.buttons["key"].tap() }
        assertOnItsSide("next level")
    }
}

/// An iPad held upright, whose system no longer keeps the game on its side.
final class UprightTests: Player {
    override func setUpWithError() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() { XCUIDevice.shared.orientation = .landscapeLeft }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testMissingPiece() { open(37); snap("37"); drag(W / 2, below, W / 2 + 10, barY); assertWon(37) }
    func testGoBack() { open(33); snap("33"); for _ in 0..<3 { drag(4, H / 2, W * 0.4, H / 2) }; assertWon(33) }
    func testAroundTheScreen() { open(90); snap("90"); for side in [-0.2, 0.2, -0.2, 0.2] as [CGFloat] { drag(W * (0.5 - side), H * 0.25, W * (0.5 + side), H * 0.25); sleep(3) }; assertWon(90) }

    /// From the edge of the screen itself, well above the level.
    func testHiddenBar() {
        open(42)
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.004)).press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
        assertWon(42)
    }

    func testTheMenu() { launch(); XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 30)); sleep(1); snap("menu") }
}

final class SystemTests: Player {
    func testGameAsleep() {
        open(29)
        sleep(1)
        leave()
        sleep(7)
        app.activate()
        assertWon(29)
    }

    func testCopyPaste() {
        open(31)
        let piece = app.textViews["piece"], frame = app.textFields["frame"]
        piece.doubleTap()
        let copy = app.menuItems["Copy"]
        XCTAssertTrue(copy.waitForExistence(timeout: 30))
        copy.tap()
        frame.tap()
        for _ in 0..<2 where number.label != "1" {
            let paste = app.menuItems["Paste"]
            if !paste.waitForExistence(timeout: 1) { frame.tap() }
            if !paste.waitForExistence(timeout: 2) { frame.press(forDuration: 1.2) }
            XCTAssertTrue(paste.waitForExistence(timeout: 30))
            paste.tap()
        }
        assertWon(31)
    }

    func testFromTheMenuToTheSecondLevelAndBack() {
        launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 30))
        app.buttons["play"].tap()
        for _ in 0..<5 { app.buttons["key"].tap() }
        assertWon(1)
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 30))
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["levels"].waitForExistence(timeout: 30))
        app.buttons["levels"].tap()
        XCTAssertTrue(app.buttons["level2"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["level2"].isEnabled)
        XCTAssertFalse(app.buttons["level3"].isEnabled)
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 30))
    }

    func testTheSecretCodeAndTheLooks() {
        launch()
        app.buttons["settings"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["tokens"].label.hasPrefix("Tokens: 1."))
        XCTAssertFalse(app.buttons["code"].exists, "only one place for codes")
        app.buttons["back"].tap()
        app.buttons["workshop"].tap()
        app.buttons["code"].tap()
        let field = app.textFields["field"]
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        field.typeText("FZBYE ifea\n")
        app.buttons["ok"].tap()
        app.buttons["back"].tap()
        app.buttons["settings"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["tokens"].label.hasPrefix("Tokens: 2."))
        app.buttons["look_full"].tap()
        XCTAssertTrue(app.buttons["look_full"].isSelected)
    }

    /// Without an account, the simulator never connects: the game says so, or Apple offers to sign in.
    func testGameCenterIsOfferedInTheMenu() {
        launch()
        let cup = app.buttons["cup"]
        XCTAssertTrue(cup.waitForExistence(timeout: 30))
        XCTAssertTrue(cup.label.contains("0/29"))
        cup.tap()
        // Never silence: either the sign-in of Apple, which is another process, or the words of the game
        let words = app.staticTexts["Game Center did not connect"]
        let isAnswered = words.waitForExistence(timeout: 12)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(isAnswered || !cup.isHittable)
    }

    func testPassingOverALevel() {
        open(1, "-clues", "1")
        app.buttons["skip"].tap()
        app.buttons["leave"].tap()
        assertWon(1)
    }
}

/// The last forty: the gestures a simulated hand cannot vouch for.
final class LaterTests: Player {
    /// At one go: the first key goes out if the last one takes too long to come.
    func testPianoKeys() {
        open(45)
        sleep(1)
        at(W * 0.2, below).press(forDuration: 0.05, thenDragTo: at(W * 0.8, below), withVelocity: .fast, thenHoldForDuration: 0)
        assertWon(45)
    }

    func testZipFastener() {
        open(78)
        let y = barY + 42, thread = [barLeft + barWidth * 0.47, barLeft + barWidth * 0.8]
        drag(barLeft + barWidth * 0.03, y, thread[0] + 20, y)
        drag(thread[0], y, thread[0] - 90, y)
        drag(thread[0] - 90, y, thread[1] + 20, y)
        drag(thread[1], y, thread[1] - 90, y)
        drag(thread[1] - 90, y, barLeft + barWidth, y)
        assertWon(78)
    }
    func testStepBack() { open(55); sleep(3); for _ in 0..<3 where number.label == "72" { app.windows.firstMatch.pinch(withScale: 0.1, velocity: -3) }; assertWon(55) }
    func testVideoBar() { open(64); for _ in 0..<12 { at(W * 0.8, below).doubleTap() }; assertWon(64) }
    func testRubberBand() { open(79); sleep(1); drag(W / 2, barY, W / 2 + 20, barY + 150, hold: 0.2); assertWon(79) }
    func testAskForHelp() {
        open(84)
        // The castaway, the palm tree and the sea answer with a joke
        for (x, y) in [(W * 0.93 - 84, barY + 20), (W * 0.93 - 18, barY - 30), (W / 2, below)] as [(CGFloat, CGFloat)] { at(x, y).tap(); usleep(900_000) }
        for _ in 0..<5 { app.buttons["help"].firstMatch.tap(); usleep(500_000) }
        assertWon(84)
    }
    func testOverflowingBar() { open(87); sleep(1); drag(W / 2, barY, W / 2, H - 20); assertWon(87) }
    func testMirrorBalls() {
        open(101)
        let top = barY + 34, wide = barWidth / 2 - 14, high = H - 24 - top
        drag(W * 0.3, top + 20, 20, H - 10)
        drag(20, H - 10, 20, H - 10)
        // The corner is where the wall stops the ball
        at(W / 2 - 14 - wide + 20, H - 44).press(forDuration: 0.05, thenDragTo: at(W / 2 - 14 - wide * 0.6, top + high * 0.42), withVelocity: .slow, thenHoldForDuration: 0.3)
        assertWon(101)
    }
    func testPicketFence() {
        open(102)
        let from = W / 2 - 120
        // The wrong way, then too far, then back to the full bar
        at(from, barY + 72).press(forDuration: 0.05, thenDragTo: at(from - 40, barY + 72), withVelocity: .slow, thenHoldForDuration: 0.3)
        at(from, barY + 72).press(forDuration: 0.05, thenDragTo: at(from + 340, barY + 72), withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertNotEqual(number.label, "1")
        at(from + 240, barY + 72).press(forDuration: 0.05, thenDragTo: at(from + 180, barY + 72), withVelocity: .slow, thenHoldForDuration: 1)
        assertWon(102)
    }

    func testNinetyNine() {
        open(99)
        // Its last percent has to be gone before one goes after it
        let gone = expectation(for: NSPredicate(format: "label == '99 %'"), evaluatedWith: app.staticTexts["reading"])
        wait(for: [gone], timeout: 60)
        sleep(6)
        XCTAssertEqual(number.label, "99")
        app.buttons["back"].tap()
        // Nothing being won here, the list is still shut: to play is to play the first level
        app.buttons["play"].tap()
        let lost = app.buttons["lost"]
        XCTAssertTrue(lost.waitForExistence(timeout: 20))
        lost.tap()
        let back = expectation(for: NSPredicate(format: "label == '99'"), evaluatedWith: number)
        wait(for: [back], timeout: 30)
        assertWon(99)
    }

    private func pressTheIcon() {
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard"), icons = home.icons.matching(identifier: "ProgressBar")
        if app.state == .runningForeground { leave() }
        // The library of the phone has it too, out of sight; and it is on this page or on the next
        var found: XCUIElement?
        for look in 1...12 where found == nil {
            sleep(1)
            found = icons.allElementsBoundByIndex.first(where: \.isHittable)
            if found == nil, look % 2 == 0 { look % 4 == 2 ? home.swipeLeft() : home.swipeRight() }
        }
        guard let icon = found else { return XCTFail("no icon") }
        icon.press(forDuration: 1.3)
        let button = home.buttons["100 %"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        button.tap()
        // The menu of a busy home screen may miss it, and stay open
        if app.state != .runningForeground && button.exists { button.tap() }
    }

    /// The numbers cover nearly all of the list: it has to follow a finger that lands on one, fast or slow.
    func testTheListOfLevelsFollowsTheFinger() {
        launch("-unlocked", "YES", "-screen", "levels")
        let last = app.buttons["level100"], first = app.buttons["level5"]
        XCTAssertTrue(app.buttons["level50"].waitForExistence(timeout: 30))
        func drag(_ from: String, _ far: CGFloat, holding: TimeInterval) {
            let start = app.buttons[from].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: holding, thenDragTo: start.withOffset(CGVector(dx: 0, dy: far)))
        }
        let before = app.buttons["level45"].frame.midY
        drag("level45", -120, holding: 0.05)
        XCTAssertLessThan(app.buttons["level45"].frame.midY, before - 60)
        let then = app.buttons["level55"].frame.midY
        drag("level55", 100, holding: 0.4)
        XCTAssertGreaterThan(app.buttons["level55"].frame.midY, then + 50)
        XCTAssertTrue(first.exists && last.exists, "no level was opened on the way")
    }

    func testAppShortcut() {
        open(83)
        pressTheIcon()
        assertWon(83)
    }

    /// The phone may have closed the game meanwhile.
    func testAppShortcutFromAClosedGame() {
        open(83)
        app.terminate()
        pressTheIcon()
        assertWon(83)
    }
}
