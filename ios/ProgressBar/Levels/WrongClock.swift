import UIKit

/// The cuckoo clock of the game is wrong: set it to the time it is. Its cuckoo comes out now and then to see, shakes its
/// head at any other time, and sings at the right one.
///
/// HARDCORE: the clock is seen in a mirror, its hands go the other way round, and no plate tells the time they show.
final class WrongClock: Level {
    private enum Hand { case hours, minutes }
    private static let radius: CGFloat = 88
    /// Read here so that a test may choose the time.
    var now: () -> Date = Date.init
    private(set) var minutes = 0.0
    private var right = 0.0
    private var held: Hand?, last = 0.0
    private(set) var middle = CGPoint.zero
    private var reading: Text!
    private var bird: Picture!, hands: Picture!, swing: Picture!
    private var age: CGFloat = 0
    /// The cuckoo: how far out of its door, how much it still says no, and when it comes to see.
    private var out: CGFloat = 0, no: CGFloat = 0, nextLook = 2.5
    /// Which way the hands go round for the finger.
    var way: CGFloat { hard(1, -1) }
    override var fuse: Double { 50 }

    /// Minutes since noon or midnight.
    private var wanted: Double {
        let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: now())
        return Double(parts.hour! % 12 * 60 + parts.minute!) + Double(parts.second!) / 60
    }

    private var off: Double {
        let away = abs(minutes - wanted)
        return min(away, 720 - away)
    }

    override func build() {
        let radius = WrongClock.radius, low = H - 24 - barY
        bar.center.y = H - 24
        number.font = Fonts.heavy(76)
        number.fit().at(cornerLeft + number.bounds.width / 2, 58)
        // Leaves the clues their corner
        let x = min(0, barWidth / 2 - 262 - radius), y: CGFloat = 8
        middle = CGPoint(x: W / 2 + x, y: barY + y)
        minutes = (wanted + .random(in: 185...535)).truncatingRemainder(dividingBy: 720)
        swing = Picture(self, CGRect(x: x - 90, y: y + radius, width: 180, height: low - y - radius)) { [unowned self] in Crayon(on: $0, time: self.age).pendulum(x, y + radius + 16, low - 42) }
        let hasPlate = !isHard
        _ = Picture(self, CGRect(x: x - 134, y: y - radius - 90, width: 268, height: radius * 2 + 130)) { Crayon(on: $0, time: 0).chalet(x, y, radius, hasPlate) }
        bird = Picture(self, CGRect(x: x - 120, y: y - radius - 82, width: 240, height: 90)) { [unowned self] in self.cuckoo(Crayon(on: $0, time: self.age), x, y - radius - 8) }
        hands = Picture(self, CGRect(x: x - radius - 4, y: y - radius - 4, width: radius * 2 + 8, height: radius * 2 + 8)) { [unowned self] in self.dial(Crayon(on: $0, time: self.age), x, y) }
        reading = Text("00:00", .monospacedDigitSystemFont(ofSize: 18, weight: .bold), paint.ink).fit()
        reading.sized(80, 22)
        reading.named("reading")
        reading.isHidden = isHard
        add(reading, middle.x, middle.y + radius + 19)
        tick(0)
    }

    private func angle(_ p: CGPoint) -> Double { atan2(Double((p.x - middle.x) * way), Double(middle.y - p.y)) }

    override func down(_ p: CGPoint) {
        let away = p.distance(to: middle), radius = WrongClock.radius
        guard away < radius * 1.35 else {
            // Poked in its door, it comes to see who it is
            if abs(p.x - middle.x) < 34 && p.y < middle.y { nextLook = 0 }
            return
        }
        last = angle(p)
        func gap(_ turn: Double) -> Double { let d = last - turn; return abs(atan2(sin(d), cos(d))) }
        let isHours = away < radius * 0.62 && gap(minutes / 720 * 2 * .pi) < gap(minutes / 60 * 2 * .pi)
        held = isHours ? .hours : .minutes
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        let now = angle(p), turned = atan2(sin(now - last), cos(now - last))
        last = now
        minutes = (minutes + turned / (2 * .pi) * (held == .hours ? 720 : 60) + 720).truncatingRemainder(dividingBy: 720)
    }

    override func up(_ p: CGPoint) {
        if held != nil && off > 4 {
            no = 1
            tap()
            Sounds.shared.play(.click)
        }
        held = nil
    }

    override func tick(_ dt: Double) {
        reading.set(String(format: "%d:%02d", minutes < 60 ? 12 : Int(minutes) / 60, Int(minutes) % 60))
        if off <= 4 && right == 0 { Sounds.shared.play(.cuckoo) }
        right = off <= 4 ? right + dt : 0
        filled = right * 100
        live(dt)
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        age += CGFloat(dt)
        no = max(0, no - CGFloat(dt) / 1.1)
        nextLook -= dt
        if nextLook < -1.3 { nextLook = .random(in: 3...6) }
        out = out.towards(right > 0 ? 1 : no > 0.1 ? 0.9 : nextLook < 0 ? 0.72 : 0, right > 0 ? 7 : 11, CGFloat(dt))
        swing.redraw()
        bird.redraw()
        hands.redraw()
    }

    private func cuckoo(_ crayon: Crayon, _ x: CGFloat, _ y: CGFloat) {
        let song = CGFloat(min(1, right * 3))
        crayon.cuckoo(x, y, out, song > 0 ? 0 : sin(age * 2.6) * way, no, song)
        if song > 0 { crayon.cuckooSong(x, y - 22, song) }
    }

    private func dial(_ crayon: Crayon, _ x: CGFloat, _ y: CGFloat) {
        let radius = WrongClock.radius
        crayon.cuckooDial(x, y, radius, isHard)
        crayon.carvedHand(x, y, CGFloat(minutes) / 2 * way, radius * 0.55, 8, paint.ink)
        crayon.carvedHand(x, y, CGFloat(minutes) * 6 * way, radius * 0.84, 5, paint.fill)
        crayon.at(x, y, turn: CGFloat(Calendar.current.component(.second, from: now())) * 6 * way) { crayon.line(0, 14, 0, -radius + 8, crayon.shade(0.6), 2) }
        crayon.disc(x, y, 6, paint.ink)
        crayon.disc(x, y, 2.5, paint.ground)
    }
}
