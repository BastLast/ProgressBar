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

    /// As in their files: the two purrs are neither turned into another format, nor cut.
    func testWhatLoopsIsKeptWhole() throws {
        for (noise, frames) in [(.purr, 124_662), (.purrActive, 183_293)] as [(Sounds.Noise, AVAudioFrameCount)] {
            let buffer = try XCTUnwrap(Sounds.shared.read(noise.rawValue))
            XCTAssertEqual(buffer.frameLength, frames)
            XCTAssertEqual(buffer.format.sampleRate, 22_050)
        }
    }

    /// Left without news, as by a level that is frozen, what goes round does not go on for ever.
    func testALoopEndsByItself() {
        Sounds.shared.loop(.purr, share: 0.5)
        XCTAssertNotNil(Sounds.shared.looping[.purr])
        // Later on a busy machine
        let limit = Date().addingTimeInterval(20)
        while !Sounds.shared.looping.isEmpty, Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        XCTAssertTrue(Sounds.shared.looping.isEmpty)
    }

    /// The real thing, on the real speaker: it starts, mixes with the music of others, and can be hushed.
    func testItReallyPlays() throws {
        // A machine without a speaker, as those of GitHub, may say that what was stopped still runs
        let other = AVAudioEngine()
        _ = other.mainMixerNode
        try? other.start()
        let isStarted = other.isRunning
        other.stop()
        guard isStarted, !other.isRunning else { throw XCTSkip("no real speaker here: started \(isStarted), still running \(other.isRunning)") }
        Sounds.shared.play(.win)
        Sounds.shared.loop(.purr, share: 1)
        XCTAssertNotNil(Sounds.shared.looping[.purr])
        XCTAssertTrue(Sounds.shared.isRunning)
        XCTAssertEqual(AVAudioSession.sharedInstance().category, .playback, "heard with the silent switch on")
        XCTAssertTrue(AVAudioSession.sharedInstance().categoryOptions.contains(.mixWithOthers))
        var heard: [String] = []
        Sounds.shared.onPlay = { heard.append($0) }
        defer { Sounds.shared.onPlay = nil }
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        let limit = Date().addingTimeInterval(10)
        while Sounds.shared.isRunning, Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        XCTAssertFalse(Sounds.shared.isRunning, "played since: \(heard.prefix(5)), \(AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portType.rawValue))")
        XCTAssertTrue(Sounds.shared.looping.isEmpty)
        Sounds.shared.play(.fail)
        XCTAssertTrue(Sounds.shared.isRunning)
    }
}

final class AxesTests: XCTestCase {
    /// Whichever way the screen is turned, up is up: gravity pulls towards its bottom edge.
    func testGravityFollowsTheScreen() {
        // As the phone feels it, held upright in front of oneself in each of the four ways
        let pulls: [(UIInterfaceOrientation, SIMD3<Double>)] = [
            (.portrait, [0, -1, 0]), (.portraitUpsideDown, [0, 1, 0]), (.landscapeRight, [-1, 0, 0]), (.landscapeLeft, [1, 0, 0])
        ]
        for (orientation, pull) in pulls {
            XCTAssertEqual(-Sensors.turned(pull.x, pull.y, pull.z, orientation), [0, 1, 0], "\(orientation.rawValue)")
        }
    }
}
