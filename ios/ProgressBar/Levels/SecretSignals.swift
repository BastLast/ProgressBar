import CoreHaptics
import UIKit

/// A telegraph, whose wire is the bar: send back the short and long signals of the phone, three of them, then four, then five.
/// Only the hand can tell them apart; the button blinks along on a device that cannot vibrate, or once a clue was
/// asked for. While the phone speaks, its paper comes out blank, at an even pace: nothing of the signals may be read
/// there. It only prints what the player sends.
final class SecretSignals: Level {
    override var isStepFelt: Bool { false }

    /// Only the hand listens.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press ? 0 : 1 }

    override var fuse: Double { 75 }

    /// In the hard version, the messages are longer and the long signals shorter: less to tell them apart by.
    private static let short = 0.09, long = 0.5, longHard = 0.35, gap = 0.3, silence = 7.0
    private lazy var button = key("+", "key") {}
    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?
    /// The signals to send back, true for the long ones.
    private(set) var message: [Bool] = []
    private(set) var isListening = false
    private var answered = 0
    private var pressedAt: Double?
    private var lastMove = 0.0
    private lazy var telegraph = Telegraph(paint, W, H, barWidth, below - barY)
    private static let step = 34.0

    override func build() {
        insertSubview(telegraph.at(W / 2, barY), belowSubview: bar)
        add(button, W / 2, below)
        button.addTarget(self, action: #selector(pressed), for: .touchDown)
        button.addTarget(self, action: #selector(released), for: [.touchUpInside, .touchUpOutside])
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics { engine = try? CHHapticEngine(); engine?.playsHapticsOnly = true }
        message = newMessage()
        send()
    }

    override func closed() { super.closed(); engine?.stop() }

    /// Never all alike, so that there is something to tell apart.
    private func newMessage() -> [Bool] {
        var message = [true]
        while Set(message).count < 2 { message = (0..<(hard(3, 4) + Int(filled / SecretSignals.step))).map { _ in .random() } }
        return message
    }

    private func send() {
        forget()
        isListening = false
        answered = 0
        pressedAt = nil
        button.alpha = 0.25
        // The engine may refuse to start, whatever the device can do: the eyes then take over
        let vibrates = engine.map { (try? $0.start()) != nil } ?? false
        var at = 0.9, events: [CHHapticEvent] = []
        for long in message {
            let lasts = long ? hard(SecretSignals.long, SecretSignals.longHard) : SecretSignals.short
            events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [
                .init(parameterID: .hapticIntensity, value: 1), .init(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: at, duration: lasts))
            if !vibrates || rank > 0 {
                after(at) { [unowned self] in self.button.alpha = 1 }
                after(at + lasts) { [unowned self] in self.button.alpha = 0.25 }
            }
            at += lasts + SecretSignals.gap
        }
        if vibrates, let engine, let pattern = try? CHHapticPattern(events: events, parameters: []) {
            player = try? engine.makePlayer(with: pattern)
            try? player?.start(atTime: CHHapticTimeImmediate)
        }
        after(at) { [unowned self] in
            self.isListening = true
            self.lastMove = self.time
            self.button.alpha = 1
        }
    }

    override func tick(_ dt: Double) {
        if isListening && pressedAt == nil && time - lastMove > SecretSignals.silence { send() }
    }

    /// The birds leave once the level is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if question == nil { telegraph.live(dt, isDown: pressedAt != nil, isListening: isListening, sent: isWon ? 3 : Int(filled / SecretSignals.step)) }
    }

    override func down(_ p: CGPoint) { telegraph.fright = 1 }

    @objc private func pressed() { pressedAt = time }

    @objc private func released() {
        guard let start = pressedAt else { return }
        pressedAt = nil
        if isListening { answer(time - start > hard(0.28, 0.22)) }
    }

    private func answer(_ long: Bool) {
        lastMove = time
        guard long == message[answered] else {
            shake()
            telegraph.fright = 1
            telegraph.tear()
            fall()
            send()
            return
        }
        answered += 1
        guard answered == message.count else { return }
        filled += SecretSignals.step
        telegraph.tear()
        if !isWon {
            message = newMessage()
            send()
        }
    }

    override func woke(after nap: TimeInterval) { send() }
}
