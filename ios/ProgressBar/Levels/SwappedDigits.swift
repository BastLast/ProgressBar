import UIKit

/// The two digits of the number have swapped places, and the bar is as full as the number says. Put them back: what
/// is still missing is the last digit, to be dropped into the bar. Only the place 95 lacks its own units to reach 100.
///
/// They are two bathers on a diving board, and the bar is the water of the pool under them.
///
/// HARDCORE: the pool rolls to and fro, and the digit has to fall right into what is still empty, where a rubber ring is.
/// Anywhere else on it is a fall.
final class SwappedDigits: Level {
    private final class Digit {
        let value: Int, grip = Grip()
        var picture: Picture!
        /// Whether it was touched, waiting for the other one.
        var isPicked = false
        init(_ value: Int) { self.value = value }
    }
    /// As they are written, from left to right.
    private var digits: [Digit] = []
    private var picked: Digit?, isDrunk = false
    override var fuse: Double { 30 }
    /// In the HARDCORE mode: how far the bar sways, and how far from the middle of the hole is still in it.
    private static let sway: CGFloat = 44, near: CGFloat = 20
    /// How long a dive takes, then how long it splashes before the pool is full.
    private static let dive = 0.3, splashes = 0.12
    /// Where the rubber duck is, from the middle of the pool to its end.
    private static let duck: CGFloat = 0.6
    private var pool: Picture!, surface: Picture!
    /// How full it is seen to be, since when the digit dives, and from where.
    private var full: CGFloat = 0, age: CGFloat = 0, diving: CGFloat = -1, divesFrom = CGPoint.zero
    /// Who swims where, from 0 to 1, how much of each is out of the water, and how long ago one was teased.
    private lazy var places: [CGFloat] = isHard ? (0..<17).map { 0.04 + CGFloat($0) * 0.0553 } : [0.07, 0.25, 0.34, 0.68, 0.9]
    private lazy var seen = [CGFloat](repeating: 0, count: places.count)
    private var teased = 0, teasedFor: CGFloat = 9
    private var y: CGFloat { barY / 2 + 2 }
    private var written: Int { digits[0].value * 10 + digits[1].value }

    private func home(_ index: Int) -> CGPoint { CGPoint(x: W / 2 + (index == 0 ? -33 : 33), y: y) }

    override func build() {
        number.isHidden = true
        let reach = barWidth / 2, edge = W / 2 + 4, low = H - barY, board = y - barY + 49
        _ = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { Crayon(on: $0, time: 0).poolside(edge, low, board) }
        pool = Picture(self, CGRect(x: -W / 2, y: -124, width: W, height: 276), behind: true) { [unowned self] in self.paint(Crayon(on: $0, time: self.age), reach) }
        surface = Picture(self, CGRect(x: -W / 2, y: -140, width: W, height: 220)) { [unowned self] in self.paintSurface(Crayon(on: $0, time: self.age)) }
        for (index, value) in [place % 10, place / 10].enumerated() {
            let digit = Digit(value), grip = digit.grip.sized(66, 116).named("digit\(index)"), cap = index == 0 ? paint.fill : paint.mid
            grip.isAccessibilityElement = true
            grip.accessibilityLabel = String(value)
            digits.append(digit)
            digit.picture = Picture(self, CGRect(x: -60, y: -76, width: 120, height: 152)) { [unowned self, unowned digit] in
                let look: CGFloat = self.digits[0] === digit ? 1 : -1, held: CGFloat = grip.isHeld || self.diving >= 0 && look < 0 ? 1 : 0
                Crayon(on: $0, time: self.age).bather(String(value), look, held, held, digit.isPicked ? self.paint.mid : self.paint.ink, cap)
            }
            digit.picture.center = home(index)
            add(grip, home(index).x, y)
            grip.onStart = { [unowned self, unowned digit] _ in
                self.bringSubviewToFront(digit.picture)
                self.bringSubviewToFront(grip)
            }
            grip.onEnd = { [unowned self] centre, _, moved in self.release(self.digits.firstIndex { $0.grip === grip }!, centre, moved) }
        }
        filled = Double(written)
        full = CGFloat(filled) / 100
        seen = places.map { $0 < full - 0.03 ? 1 : 0 }
    }

    private func release(_ index: Int, _ centre: CGPoint, _ moved: Bool) {
        guard !isDrunk, !isWon else { return }
        let digit = digits[index], other = home(1 - index).x
        if moved {
            if isInBar(centre) {
                if written + digit.value == 100 && (!isHard || abs(centre.x - hole()) < SwappedDigits.near) { drink(digit); return }
                if isHard { fall(); return }
                shake()
                pool.shakeSideways()
            } else if abs(centre.x - other) < abs(centre.x - home(index).x) {
                swap()
                return
            }
            settle()
        } else if let picked, picked !== digit {
            swap()
        } else {
            // Touching one then the other swaps them too
            picked = digit
            digit.picture.hop(12, 0.3)
            digit.isPicked = true
            after(1.6) { [unowned self] in
                digit.isPicked = false
                if self.picked === digit { self.picked = nil }
            }
        }
    }

    /// Once the digit touches the bar, or a little under it.
    private func isInBar(_ centre: CGPoint) -> Bool {
        centre.y + 36 > barY - 10 && centre.y < barY + 56 && abs(centre.x - bar.center.x) < barWidth / 2 + 28
    }

    private func swayed(in seconds: Double) -> CGFloat { SwappedDigits.sway * CGFloat(sin((time + seconds) * 1.7)) }
    /// The middle of the last twentieth of the bar, now or in so many seconds.
    func hole(in seconds: Double = 0) -> CGFloat { W / 2 + barWidth * 0.475 + swayed(in: seconds) }

    /// Each digit where it is written; its picture follows.
    private func settle() { for (index, digit) in digits.enumerated() where !digit.grip.isHeld { digit.grip.center = home(index) } }

    private func swap() {
        tap()
        picked = nil
        digits.reverse()
        settle()
        filled = Double(written)
    }

    /// Who is teased goes under for a while.
    override func down(_ p: CGPoint) {
        let x = (p.x - bar.frame.minX) / barWidth
        guard abs(p.y - barY - 20) < 60, let near = places.indices.min(by: { abs(places[$0] - x) < abs(places[$1] - x) }), abs(places[near] - x) < 0.05, seen[near] > 0.5 else { return }
        teased = near
        teasedFor = 0
        Sounds.shared.play(.drop, degree: near % 4)
    }

    override func tick(_ dt: Double) {
        if isHard && !isDrunk { bar.center.x = W / 2 + swayed(in: 0) }
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        teasedFor += dt
        full = full.towards(CGFloat(filled) / 100, 11, dt)
        for index in places.indices {
            let isUnder = places[index] > full - 0.03 || index == teased && teasedFor < 0.9
            seen[index] = seen[index].towards(isUnder ? 0 : 1, 9, dt)
        }
        if diving >= 0 { diving += dt }
        for (index, digit) in digits.enumerated() {
            if isDrunk && index == 1 { dive(digit.picture) } else {
                let at = digit.grip.center, now = digit.picture.center, speed: CGFloat = digit.grip.isHeld ? 60 : 14
                digit.picture.center = CGPoint(x: now.x.towards(at.x, speed, dt), y: now.y.towards(at.y, speed, dt))
            }
            digit.picture.redraw()
        }
        pool.redraw()
        surface.redraw()
    }

    private func paint(_ crayon: Crayon, _ reach: CGFloat) {
        let roll = bar.center.x - W / 2
        crayon.lifeguard(-reach * 0.62)
        crayon.at(roll, 0) {
            crayon.pool(reach, roll, isHard)
            if isHard { crayon.rubberRing(reach * 0.95, afloat, true) } else { crayon.duck(reach * SwappedDigits.duck, afloat, surge(at: (1 + SwappedDigits.duck) / 2)) }
            for (index, place) in places.enumerated() where seen[index] > 0.02 {
                crayon.swimmer(-reach + 2 * reach * place, CGFloat(index), seen[index], surge(at: place))
            }
            crayon.water(reach, full, foam)
        }
    }

    /// The water comes near enough for the ring or the duck to float.
    private var afloat: CGFloat { ((full - 0.8) * 8).clamped(0, 1) }

    /// Light in any look.
    private var foam: UIColor { pool.isInkDark ? paint.onFill : paint.ink }

    /// How high the wave of the dive lifts who is there.
    private func surge(at place: CGFloat) -> CGFloat {
        let since = diving - CGFloat(SwappedDigits.dive) - (1 - place) * 0.3
        return diving < 0 || since < 0 || since > 0.45 ? 0 : 30 * sin(since / 0.45 * .pi)
    }

    private func paintSurface(_ crayon: Crayon) {
        let hole = bar.center.x - W / 2 + barWidth * 0.475
        if isHard { crayon.rubberRing(hole, afloat, false) }
        let since = diving - CGFloat(SwappedDigits.dive)
        if since > 0 { crayon.splash(hole, since, foam) }
    }

    /// Head first, into what is still empty.
    private func drink(_ digit: Digit) {
        isDrunk = true
        digits.forEach { $0.grip.isUserInteractionEnabled = false }
        divesFrom = digit.picture.center
        diving = 0
        after(SwappedDigits.dive) { Sounds.shared.play(.drop) }
        after(SwappedDigits.dive + SwappedDigits.splashes) { [unowned self] in self.filled = 100 }
    }

    private func dive(_ picture: Picture) {
        let way = min(1, diving / CGFloat(SwappedDigits.dive)), to = CGPoint(x: bar.frame.minX + barWidth * CGFloat(100 + written) / 200, y: barY)
        picture.center = CGPoint(x: divesFrom.x + (to.x - divesFrom.x) * way, y: divesFrom.y + (to.y - divesFrom.y) * way * way - 46 * sin(way * .pi))
        picture.transform = CGAffineTransform(rotationAngle: way * .pi).scaledBy(x: 1 - 0.6 * way, y: 1 - 0.6 * way)
        picture.isHidden = way == 1
    }
}
