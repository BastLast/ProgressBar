import UIKit

/// The bar is the rope of a circus, and it is a rubber band: pull it far, and let go. Not far enough, it fills a little
/// and empties at once. The acrobat who stands on it goes wherever it sends him.
///
/// HARDCORE: a trapeze swings over him, and he is to be let go at the right moment to catch it, three times. See Trapezes.
final class RubberBand: Level {
    private let back = Shape(), front = Shape()
    private lazy var circus = Circus(self)
    private(set) lazy var trapezes = Trapezes(self, at: perch - W / 2)
    private var pull: CGFloat = 0, speed: CGFloat = 0, x: CGFloat = 0, held: CGPoint?
    private var isShot = false, since = 2.5
    /// How high the acrobat is over the band, and how fast he goes up; not while he is on it.
    private var above: CGFloat = 0, rise: CGFloat?, isHigh = false
    private var flown = 0.0
    /// How far it has to be pulled.
    private static let far: CGFloat = 115
    private static let gravity: CGFloat = 900
    /// Where he stands, away from the number.
    private var perch: CGFloat { W / 2 - 175 }
    override var fuse: Double { 30 }

    override func build() {
        bar.isHidden = true
        x = perch
        circus.raise()
        for (part, color) in [(back, paint.track), (front, paint.fill)] {
            part.shape.fillColor = nil
            part.shape.strokeColor = color.cgColor
            part.shape.lineWidth = 16
            insertSubview(part, belowSubview: circus.poles)
        }
        if isHard { trapezes.hang() }
        addSubview(circus.acrobat)
        lay(0)
    }

    override func down(_ p: CGPoint) {
        guard !isShot, rise == nil else { return }
        if abs(p.y - barY) < 56 { held = p; move(p) } else { speed += p.y > barY ? 200 : -200; circus.fright = 1 }
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        pull = (p.y - held.y).clamped(-140, 170)
        // Right under the trapeze, in the hard version: only the moment counts
        x = isHard ? perch : p.x.clamped(barLeft + 90, barLeft + barWidth - 90)
        speed = 0
    }

    override func up(_ p: CGPoint) {
        guard held != nil else { return }
        held = nil
        since = 0
        let share = min(1, abs(pull) / RubberBand.far)
        guard share > 0.15 else { return }
        flown = 0
        Sounds.shared.play(.drop, degree: 3)
        // Not pulled enough, he only hops
        isHigh = share >= 1
        let height = isHard ? share * share * Trapezes.jump : share * 75
        rise = isHigh && !isHard ? 620 : (2 * RubberBand.gravity * height).squareRoot()
        speed = -pull * 30
        tap(share >= 1 ? .heavy : .light)
        if isHard { return }
        filled = 0
        if share >= 1 { isShot = true } else { filled = Double(share) * 70 }
    }

    /// Until he is out of sight.
    override func advance(_ dt: Double) {
        if isWon && flown < 0.75 && !isHard { fly(dt); lay(dt); return }
        super.advance(dt)
    }

    override func tick(_ dt: Double) {
        since += dt
        if held == nil {
            for _ in 0..<4 {
                let step = CGFloat(dt / 4)
                speed += -pull * 1400 * step - speed * (isShot ? 13 : 5) * step
                pull += speed * step
            }
            // Plucked, as a string: it is not as stiff as it looks
            if since > 3 { since = 0; if abs(pull) < 1 { speed = 300 } }
            if rise == nil { x += (perch - x) * CGFloat(min(1, 3 * dt)) }
            if isShot {
                let new = filled + dt * 240
                if new >= 100 { pull = 0 }
                filled = new
            } else if filled > 0 && !isHard {
                filled -= dt * 45
            }
        }
        if isHard { trapezes.step(dt) }
        fly(dt)
        if !isFallen { lay(dt) }
    }

    private func fly(_ dt: Double) {
        flown += dt
        guard let before = rise else { return }
        // He lets himself down once the trapeze has taken him along
        if isHard && trapezes.holds { if !trapezes.isSwinging { land() }; return }
        above += before * CGFloat(dt)
        let after = before - (isShot ? 0 : RubberBand.gravity * CGFloat(dt))
        rise = after
        if isHard && isHigh && before >= 0 && after < 0 {
            guard trapezes.isCaught() else { fall(); return }
            tap(.medium)
            Sounds.shared.play(.click)
            filled = Double(trapezes.caught) * 100 / Double(Trapezes.count)
        }
        if above <= 0 { speed += 260; land() }
    }

    private func land() {
        above = 0
        rise = nil
        if isHard { trapezes.goOn() }
    }

    private func lay(_ dt: Double) {
        let path = UIBezierPath(), left = barLeft + 8, right = barLeft + barWidth - 8, y = barY + pull, half = barY + pull / 2
        path.move(to: CGPoint(x: left, y: barY))
        path.bend((x + left) / 2, half, x - (x - left) * 0.3, y, x, y)
        path.bend(x + (right - x) * 0.3, y, (x + right) / 2, half, right, barY)
        for shape in [back, front] { shape.shape.path = path.cgPath; shape.shape.lineWidth = 16 * (1 - 0.35 * min(1, abs(pull) / RubberBand.far)) }
        front.shape.strokeEnd = CGFloat(filled / 100)
        front.isHidden = filled <= 0
        let isHeld = isHard && trapezes.holds
        let feet = isHeld ? trapezes.feet : CGPoint(x: x - W / 2, y: pull - above - 7)
        if isHard { trapezes.show() }
        circus.show(dt, feet, isHeld ? .hang : rise != nil ? .fly : .balance, squeezed: held == nil ? 0 : min(1, abs(pull) / RubberBand.far),
                    turn: isHeld ? trapezes.lean : isShot ? CGFloat(flown) * 540 : 0, isCheering: isShot || isWon)
    }
}
