import UIKit

/// A sign at night, whose tube is the bar: it shines as much as it says, 10 %. Its last tube is missing, and nothing lies
/// on the pavement; but there is a full moon, as round as a zero, which can be taken down.
///
/// HARDCORE: the sign goes to and fro on its tube. The moon let go beside the socket is a fall.
final class MissingZero: Level {
    /// Where the 1, the 0, what is missing and the % are, from the middle of the board.
    private static let one: CGFloat = -95, zero: CGFloat = -37, gap: CGFloat = 21, percent: CGFloat = 92, row: CGFloat = 90, wide: CGFloat = 296
    private let moon = Grip()
    private var picture: Picture!, disc: Picture!
    /// The middle of the board, and since when the moon is in it.
    private var middle: CGFloat = 0, all: CGFloat = 0, age: CGFloat = 0, moth = CGPoint(x: -60, y: 50)
    /// What is left of the wobble of the moon, of a spark and of the trouble a finger makes; when the next spark comes, and where.
    private var wobble: CGFloat = 0, spark: CGFloat = 0, trouble: CGFloat = 0, nextSpark: CGFloat = 1.2, isSparkLow = true
    override var fuse: Double { 30 }
    /// Where the missing tube goes.
    var socket: CGPoint { CGPoint(x: W / 2 + middle + MissingZero.gap, y: barY + MissingZero.row) }
    /// Between the way back and the number.
    private var home: CGPoint { CGPoint(x: W / 2 - barWidth * 0.26, y: barY - 96) }

    override func build() {
        let edge = W / 2 + 4, low = H - barY
        _ = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { [unowned self] in Crayon(on: $0, time: 0).nightStreet(edge, self.barWidth / 2, low) }
        picture = Picture(self, CGRect(x: -W / 2, y: -18, width: W, height: 170), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        disc = Picture(self, CGRect(x: -56, y: -56, width: 112, height: 112)) { [unowned self] in
            Crayon(on: $0, time: self.age).moon(14 * self.wobble * sin(self.wobble * 16), min(1, self.all * 4))
        }
        moon.sized(92, 92).named("moon")
        moon.isAccessibilityElement = true
        moon.accessibilityLabel = "🌕"
        add(moon, home.x, home.y)
        moon.onStart = { [unowned self] _ in if self.all == 0 { self.wobble = 1 } }
        moon.onMove = { [unowned self] centre, _ in if self.all == 0 { self.moon.center = centre } }
        moon.onEnd = { [unowned self] centre, _, _ in self.drop(centre) }
        filled = 10
        live(0)
    }

    private func drop(_ centre: CGPoint) {
        guard all == 0 else { return }
        let near: CGFloat = hard(50, 38)
        if abs(centre.x - socket.x) < near, abs(centre.y - socket.y) < near {
            all = 0.01
            wobble = 0
            tap(.medium)
            Sounds.shared.play(.click)
        } else if centre.y > barY {
            // Only the sky holds it
            fall()
        }
    }

    /// The sign does not like to be touched.
    override func down(_ p: CGPoint) {
        guard all == 0, abs(p.x - W / 2 - middle) < MissingZero.wide / 2, abs(p.y - barY - MissingZero.row) < 50 else { return }
        trouble = 1
        crackle()
    }

    private func crackle() {
        spark = 1
        isSparkLow.toggle()
        Sounds.shared.play(.spark)
    }

    /// All of it lights up first, when it is a hundred.
    override func tick(_ dt: Double) {
        live(CGFloat(dt))
        if all > 0.45 { filled = 100 }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        // It starts on the right, and takes its time
        middle = isHard ? 170 * cos(age * 2 * .pi / 7.5) : 0
        wobble = max(0, wobble - dt * 1.3)
        spark = max(0, spark - dt * 2.4)
        trouble = max(0, trouble - dt * 1.8)
        if all > 0 {
            all += dt
            moon.center = CGPoint(x: moon.center.x.towards(socket.x, 20, dt), y: moon.center.y.towards(socket.y, 20, dt))
        } else {
            if !moon.isHeld { moon.center = CGPoint(x: moon.center.x.towards(home.x, 3, dt), y: moon.center.y.towards(home.y, 3, dt)) }
            if age >= nextSpark {
                nextSpark = age + 3.2
                crackle()
            }
        }
        // From one light to the other
        let light = middle + (all > 0 ? MissingZero.gap : MissingZero.zero)
        moth.x = moth.x.towards(light + 54 * sin(age * 1.9) + 9 * sin(age * 7), 3, dt)
        moth.y = moth.y.towards(MissingZero.row - 62 + 16 * sin(age * 3.8), 3, dt)
        disc.center = moon.center
        disc.redraw()
        picture.redraw()
    }

    private func paint(_ crayon: Crayon) {
        let row = MissingZero.row, gap = middle + MissingZero.gap, lit = crayon.flickering(1 - 0.5 * trouble), whole = crayon.flickering(min(1, all * 3))
        crayon.signBoard(barWidth / 2, middle, MissingZero.wide, max(0.1, whole), isHard)
        crayon.neon("1", middle + MissingZero.one, row, lit, paint.ink)
        crayon.neon("0", middle + MissingZero.zero, row, lit, paint.ink)
        crayon.neon("%", middle + MissingZero.percent, row, max(0.55 * lit, whole), paint.ink)
        crayon.emptySocket(gap, row)
        if spark > 0 { crayon.spark(gap, row + (isSparkLow ? 27 : -27), spark) }
        crayon.moth(moth.x, moth.y, 24 * sin(age * 1.9 + 1.2))
    }
}
