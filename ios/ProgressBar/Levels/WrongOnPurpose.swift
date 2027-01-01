import UIKit

/// For once, plus takes away: only the minus, dealt to one side or the other after each press, fills the bar.
final class WrongOnPurpose: Level {
    private var keys: [Key] = []
    /// Which button is the minus, and for how many deals in a row: pressing one side only leads nowhere.
    private var minus = 1, alike = 1

    override func build() {
        filled = 50
        for (index, x) in [barLeft + 52, barLeft + barWidth - 52].enumerated() {
            let key = Key("", paint).named(["left", "right"][index])
            key.onPress = { [unowned self] in self.press(index) }
            keys.append(key)
            add(key, x, below)
        }
        write()
    }

    private func press(_ index: Int) {
        if index == minus {
            // The shake of a mistake, for what is none here
            bar.shakeSideways()
            tap(.medium)
            filled += 10
        } else {
            filled -= 25
        }
        guard !isWon else { return }
        let next = alike == 2 ? 1 - minus : Int.random(in: 0...1)
        alike = next == minus ? alike + 1 : 1
        minus = next
        write()
    }

    private func write() { for (index, key) in keys.enumerated() { key.title = index == minus ? "−" : "+" } }
}
