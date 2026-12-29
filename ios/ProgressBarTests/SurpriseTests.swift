import XCTest
@testable import ProgressBar

final class SurpriseTests: XCTestCase {
    private var window: GameWindow!
    private var settings: Settings!

    override func setUp() {
        UserDefaults().removePersistentDomain(forName: "surprise")
        let game = Game(progress: Progress(store: UserDefaults(suiteName: "surprise")!), sensors: FakeSensors())
        window = GameWindow(frame: CGRect(x: 0, y: 0, width: 667, height: 375))
        window.rootViewController = game
        window.isHidden = false
        game.view.frame = window.bounds
        settings = Settings(game)
        game.show(settings)
    }

    func testTheWordsAreKnownHoweverTheyAreWritten() {
        XCTAssertEqual(Surprise.of(" Banane "), .bananas)
        XCTAssertEqual(Surprise.of("바나나"), .bananas)
        XCTAssertEqual(Surprise.of("DraftBot"), .crownicles)
        XCTAssertNil(Surprise.of(Progress.code))
        XCTAssertNil(Surprise.of(""))
    }

    func testBananasFallThenAreGone() {
        settings.play(.bananas)
        XCTAssertTrue(settings.subviews.contains { $0 is BananaRain })
        // The last one falls after 4.2 seconds, or later on a busy machine
        let limit = Date().addingTimeInterval(30)
        while settings.subviews.contains(where: { $0 is BananaRain }), Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.1)) }
        XCTAssertFalse(settings.subviews.contains { $0 is BananaRain })
    }

    func testCrowniclesIsPraised() {
        settings.play(.crownicles)
        XCTAssertNotNil(settings.question)
        settings.dismissQuestion()
    }
}
