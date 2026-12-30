import CoreHaptics
import UIKit

/// Repeat what the squares play: three of them, then four, then five. A mistake only costs the current one.
final class Melody: Level {
    /// The squares are the notes here.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .press ? 0 : 1 }
    override func step(_ degree: Int, _ share: Float) {}

    private var squares: [Key] = []
    private(set) var melody: [Int] = []
    private(set) var isListening = false
    private var played = 0

    override func build() {
        squares = (0..<4).map { index in key("", "square\(index)") { [unowned self] in self.press(index) }.sized(72, 72) }
        for (index, square) in squares.enumerated() { square.accessibilityLabel = String(index + 1) }
        row(squares, gap: 28, y: below)
        play()
    }

    private func play() {
        forget()
        isListening = false
        played = 0
        melody = (0..<3 + Int(filled) / 34).map { _ in Int.random(in: 0..<4) }
        squares.forEach { $0.alpha = 0.3 }
        for (position, square) in melody.enumerated() { after(0.9 + Double(position) * 0.6) { [unowned self] in self.flash(square) } }
        after(0.9 + Double(melody.count) * 0.6) { [unowned self] in self.isListening = true }
    }

    private func flash(_ square: Int) {
        squares[square].alpha = 1
        Sounds.shared.play(.step, degree: square * 2)
        after(0.35) { [unowned self] in self.squares[square].alpha = 0.3 }
    }

    private func press(_ square: Int) {
        guard isListening, played < melody.count else { return }
        guard square == melody[played] else { shake(squares[square]); play(); return }
        flash(square)
        played += 1
        if played == melody.count {
            filled += 34
            if !isWon { play() }
        }
    }

    override func woke(after nap: TimeInterval) { play() }
}
