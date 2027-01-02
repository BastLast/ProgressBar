import CoreHaptics
import UIKit

/// Repeat what the squares play: three of them, then four, then five. A mistake only costs the current one. They are four
/// singers: see `FourVoices`.
///
/// In the hard version they sing five notes, then six, then seven, and faster, and forgive nothing.
final class Melody: Level {
    /// The squares are the notes here.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press ? 0 : 1 }
    override func step(_ degree: Int, _ share: Float) {}

    private var squares: [Key] = []
    private(set) var melody: [Int] = []
    private(set) var isListening = false
    private var played = 0
    private lazy var choir = FourVoices(self, behind: true)
    override var fuse: Double { 60 }
    private var noteLasts: Double { hard(0.6, 0.43) }

    override func build() {
        choir.stage = H - barY - 34
        squares = (0..<4).map { index in
            // Each square is a whole singer, who shows what it was showing
            let high = choir.height(index) + 16, square = key("", "square\(index)") { [unowned self] in self.press(index) }.sized(choir.apart, high)
            square.backgroundColor = .clear
            square.accessibilityLabel = String(index + 1)
            return add(square, W / 2 + choir.place(index), barY + choir.stage - high / 2)
        }
        choir.step(0)
        play()
    }

    private func play() {
        forget()
        isListening = false
        played = 0
        melody = (0..<hard(3, 5) + Int(filled) / 34).map { _ in Int.random(in: 0..<4) }
        for (position, square) in melody.enumerated() { after(0.9 + Double(position) * noteLasts) { [unowned self] in self.flash(square) } }
        after(0.9 + Double(melody.count) * noteLasts) { [unowned self] in self.isListening = true }
    }

    private func flash(_ square: Int) {
        choir.sing(square)
        Sounds.shared.play(.step, degree: square * 2)
    }

    private func press(_ square: Int) {
        guard isListening, played < melody.count else { return }
        guard square == melody[played] else {
            choir.suffer()
            if isHard { fail() } else { shake(squares[square]); play() }
            return
        }
        flash(square)
        played += 1
        if played == melody.count {
            filled += 34
            if !isWon { play() }
        }
    }

    override func tick(_ dt: Double) { live(dt) }
    override func advance(_ dt: Double) { super.advance(dt); if isEnded { live(dt) } }

    private func live(_ dt: Double) {
        choir.isListening = isListening
        choir.isDone = isWon
        choir.step(dt)
    }

    override func woke(after nap: TimeInterval) { play() }
}
