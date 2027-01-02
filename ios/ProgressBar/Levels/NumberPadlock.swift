import UIKit

/// A padlock whose code has been on the screen all along: the number of the level, written as in every other one.
/// Only who has tried many codes sees it nod; and a parrot says it all along.
///
/// In the hard version the number changes, and the code with it. It trembles before it does.
final class NumberPadlock: Level {
    private lazy var chest = ParrotChest(self, behind: true)
    private var digits: [Key] = []
    private var values = [0, 0]
    private var changed = 0.0, isWaiting = false
    /// How many times the player stopped on a wrong code.
    private var misses = 0
    /// What the number says, which opens it, and seconds before it changes, in the hard version.
    private(set) lazy var code = String(place)
    private static let changes = 7.0
    private var changing = changes
    override var fuse: Double { 30 }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + chest.bar
        chest.step(0)
        digits = values.indices.map { index in
            let digit = Key("0", paint, size: 42).named("digit\(index)")
            digit.sized(74, 76)
            digit.backgroundColor = paint.ground
            digit.label.textColor = paint.ink
            digit.layer.borderColor = paint.ink.cgColor
            digit.layer.borderWidth = 3
            digit.layer.cornerRadius = 16
            digit.onPress = { [unowned self, unowned digit] in
                self.values[index] = (self.values[index] + 1) % 10
                digit.title = String(self.values[index])
                self.roll(digit.label)
                self.changed = self.time
                self.isWaiting = true
            }
            return add(digit, W / 2 + (CGFloat(index) - 0.5) * 84, barY + chest.wheels)
        }
        if isHard { change() }
    }

    /// The new digit settles from below.
    private func roll(_ label: Text) {
        let roll = CABasicAnimation(keyPath: "transform.translation.y")
        roll.fromValue = 14
        roll.duration = 0.12
        label.layer.add(roll, forKey: "roll")
    }

    /// Never further than a few presses from what is dialled, and never there already.
    private func change() {
        changing = NumberPadlock.changes
        // Never that of the game itself, which would be won without looking
        repeat {
            let first = Int.random(in: 2...5), turns = [first, .random(in: 5...8) - first + 1].shuffled()
            code = zip(values, turns).map { String(($0 + $1) % 10) }.joined()
        } while code == String(place)
        number.set(code)
        number.fit()
        changed = time
        chest.speak()
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { chest.full = CGFloat(filled) / 100; chest.step(dt) } }

    override func tick(_ dt: Double) {
        if isHard && !chest.isOpen {
            changing -= dt
            chest.alarm = CGFloat((1 - changing).clamped(0, 1))
            number.transform = changing < 1 ? .init(translationX: .random(in: -3.5...3.5), y: 0) : .identity
            if changing < 0 { change() }
        }
        chest.step(dt)
        guard isWaiting else { return }
        let isRight = values.map(String.init).joined() == code
        if isRight && time - changed > 0.2 {
            chest.isOpen = true
            filled = 100
        }
        if !isRight && time - changed > 1.5 {
            isWaiting = false
            // The shackle holds
            chest.resist()
            shake()
            misses += 1
            // Downwards: a nod
            if misses % 6 == 0 { number.hop(-7, 0.5) }
        }
    }
}
