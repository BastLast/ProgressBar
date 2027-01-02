import UIKit

/// Set the three dials of the kettle: the closer they are to the right ones, the hotter it gets, which the bar tells, being
/// its thermometer. At the right ones it boils.
///
/// HARDCORE: four dials, and each touch lets out a cloud of steam: the bar only tells once it has cleared.
final class Padlock: Level {
    private static let dials: CGFloat = 134
    /// Seconds without a press before the steam has cleared, in the HARDCORE mode, and how long it whistles.
    private static let clears: CGFloat = 0.8, whistles: CGFloat = 0.9
    override var fuse: Double { 90 }

    private lazy var digits = [Int](repeating: 0, count: hard(3, 4))
    /// Never a digit already in place, so that each of them has to be found.
    private lazy var code = digits.map { _ in Int.random(in: 2...8) }
    private var keys: [Key] = [], kettle: Picture!, glass: Picture!, mist: Picture?
    /// What is left of the jump of each dial, how hot the kettle looks, and for how long it has been boiling.
    private var jumps = [CGFloat](repeating: 0, count: 4), hot: CGFloat = 0, boiling: CGFloat = 0, isBoiling = false
    private var waits: CGFloat = 0, age: CGFloat = 0
    private var reach: CGFloat { barWidth / 2 }
    private var spot: CGFloat { -reach + hard(128, 92) }

    override func build() {
        let reach = reach, left = dial(0) - 66
        glass = Picture(self, CGRect(x: -reach - 32, y: -26, width: barWidth + 48, height: 60), behind: true) { [unowned self] in Crayon(on: $0, time: self.age).thermometer(reach, self.hot) }
        kettle = Picture(self, CGRect(x: -W / 2, y: -40, width: W, height: 232), behind: true) { [unowned self] in
            let crayon = Crayon(on: $0, time: self.age), boil = min(1, self.boiling * 5)
            crayon.stand(self.spot, left, reach + 4, self.hot)
            crayon.steam(self.spot, self.hot, boil)
            crayon.kettle(self.spot, self.hot, boil)
        }
        for index in digits.indices {
            let digit = Key("0", paint, size: 28).named("digit\(index)")
            digit.onPress = { [unowned self, unowned digit] in
                guard !self.isBoiling else { return }
                self.digits[index] = (self.digits[index] + 1) % 10
                digit.title = String(self.digits[index])
                self.jumps[index] = 1
                if self.isHard { self.waits = Padlock.clears } else { self.compare() }
            }
            keys.append(digit)
            add(digit, W / 2 + dial(index), barY + Padlock.dials)
        }
        // Over the thermometer, until it clears
        if isHard { mist = Picture(self, CGRect(x: -reach - 30, y: -50, width: barWidth + 60, height: 90)) { [unowned self] in Crayon(on: $0, time: self.age).mist(reach, self.waits / Padlock.clears) } }
        mist?.isHidden = true
        live(0)
        compare()
    }

    private func dial(_ index: Int) -> CGFloat { reach - 62 - CGFloat(digits.count - 1 - index) * 111 }

    /// On a dial 9 is next to 0, so no digit is ever further than half a turn away.
    private func compare() {
        let away = zip(digits, code).reduce(0) { $0 + min(abs($1.0 - $1.1), 10 - abs($1.0 - $1.1)) }
        isBoiling = away == 0
        // The last hundredth is for it to whistle
        filled = Double(min(99, 100 - away * 100 / (digits.count * 5)))
        if isBoiling { tap(.medium); Sounds.shared.play(.whistle) }
    }

    override func tick(_ dt: Double) {
        if waits > 0 {
            waits -= CGFloat(dt)
            if waits <= 0 { compare() }
            mist?.isHidden = waits <= 0
            mist?.redraw()
        }
        if isBoiling {
            boiling += CGFloat(dt)
            if boiling > Padlock.whistles { filled = 100 }
        }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        hot = hot.towards(CGFloat(filled) / 100, 7, dt)
        for (index, key) in keys.enumerated() {
            jumps[index] = max(0, jumps[index] - dt * 8)
            key.center = CGPoint(x: W / 2 + dial(index), y: barY + Padlock.dials - jumps[index] * 9)
        }
        glass.redraw()
        kettle.redraw()
    }
}
