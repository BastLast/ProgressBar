import CoreHaptics
import UIKit

/// Send back the short and long signals of the phone: three of them, then four, then five. Only the hand can
/// tell them apart; the button blinks along on a device that cannot vibrate, or once a clue was asked for.
final class SecretSignals: Level {
    /// Only the hand listens.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press ? 0 : 1 }

    private static let short = 0.09, long = 0.5, gap = 0.3, silence = 7.0
    private lazy var button = key("+", "key") {}
    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?
    /// The signals to send back, true for the long ones.
    private(set) var message: [Bool] = []
    private(set) var isListening = false
    private var answered = 0
    private var pressedAt: Double?
    private var lastMove = 0.0

    /// Asking for it makes the button blink, so it is about the blinking: unexplained, that looks like a fault.
    override func hint(_ rank: Int) -> String { "hint_35_seen" }

    override func build() {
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
        while Set(message).count < 2 { message = (0..<3 + Int(filled) / 34).map { _ in .random() } }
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
            let lasts = long ? SecretSignals.long : SecretSignals.short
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

    @objc private func pressed() { pressedAt = time }

    @objc private func released() {
        guard let start = pressedAt else { return }
        pressedAt = nil
        if isListening { answer(time - start > 0.28) }
    }

    private func answer(_ long: Bool) {
        lastMove = time
        guard long == message[answered] else { shake(); send(); return }
        answered += 1
        guard answered == message.count else { return }
        filled += 34
        if !isWon {
            message = newMessage()
            send()
        }
    }

    override func woke(after nap: TimeInterval) { send() }
}
