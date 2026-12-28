import AVFoundation
import XCTest
@testable import ProgressBar

final class SoundTests: XCTestCase {
    func testOnUntilTurnedOff() {
        UserDefaults().removePersistentDomain(forName: "sounds")
        let store = UserDefaults(suiteName: "sounds")!
        XCTAssertTrue(Sounds(store: store).isOn)
        Sounds(store: store).isOn = false
        let sounds = Sounds(store: store)
        XCTAssertFalse(sounds.isOn)
        var isHeard = false
        sounds.onPlay = { _ in isHeard = true }
        sounds.play(.win)
        XCTAssertFalse(isHeard)
    }

    func testTheStepClimbsWithTheBar() {
        let notes = stride(from: 0.0, through: 100, by: 10).map(Sounds.degree)
        XCTAssertEqual(notes, notes.sorted())
        XCTAssertEqual(notes.first, 0)
        XCTAssertEqual(notes.last, 6)
        XCTAssertEqual(Sounds.rate(0), 1)
        XCTAssertLessThan(Sounds.rate(6), 2)
    }

    func testEveryNoiseCanBeRead() {
        for file in Sounds.Name.allCases.map(\.rawValue) + Sounds.Noise.allCases.map(\.rawValue) {
            XCTAssertNotNil(Sounds.shared.load(file), file)
        }
    }

    /// The real thing, on the real speaker: it starts, mixes with the music of others, and can be hushed.
    func testItReallyPlays() {
        Sounds.shared.play(.win)
        Sounds.shared.play(.purr)
        XCTAssertTrue(Sounds.shared.isRunning)
        XCTAssertEqual(AVAudioSession.sharedInstance().category, .ambient)
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        XCTAssertFalse(Sounds.shared.isRunning)
        Sounds.shared.play(.fail)
        XCTAssertTrue(Sounds.shared.isRunning)
    }
}
