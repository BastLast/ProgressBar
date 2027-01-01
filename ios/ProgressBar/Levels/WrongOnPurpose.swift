import UIKit

/// For once, plus takes away: only the minus, dealt to one side or the other after each press, fills the bar.
///
/// HARDCORE: the signs are dealt again all the time, pressed or not; and a plus is a fall.
final class WrongOnPurpose: Level {
    private var keys: [Key] = []
    /// Which button is the minus, and for how many deals in a row: pressing one side only leads nowhere.
    private var minus = 1, alike = 1
    /// In the hard version: when they were dealt, and where the minus was just before; the keys rest a little after a press.
    private var dealtAt = 0.0, minusBefore = 1, restsUntil = 0.0
    private static let deals = 1.1, late = 0.25, rest = 0.35
    override var fuse: Double { 25 }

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
        if isHard && time < restsUntil { return }
        // Under the finger as it came down, the sign may have only just changed
        let isMeant = isHard && index == minusBefore && time - dealtAt < WrongOnPurpose.late
        if index == minus || isMeant {
            // The shake of a mistake, for what is none here
            bar.shakeSideways()
            tap(.medium)
            filled += 10
        } else {
            filled -= 25
            fall()
        }
        guard !isWon else { return }
        restsUntil = time + WrongOnPurpose.rest
        deal()
    }

    override func tick(_ dt: Double) {
        guard isHard else { return }
        if time - dealtAt > WrongOnPurpose.deals { deal() }
        keys.forEach { $0.alpha = time < restsUntil ? 0.35 : 1 }
    }

    private func deal() {
        dealtAt = time
        minusBefore = minus
        let next = alike == 2 ? 1 - minus : Int.random(in: 0...1)
        alike = next == minus ? alike + 1 : 1
        minus = next
        write()
    }

    private func write() { for (index, key) in keys.enumerated() { key.title = index == minus ? "−" : "+" } }
}
