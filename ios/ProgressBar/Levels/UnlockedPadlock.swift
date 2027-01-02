import CoreText
import UIKit

/// The third padlock with a code has none, on a gate that stands alone in a meadow: it was never locked, and its shackle comes when pulled. It looks closed,
/// but each digit turned makes the shackle jump, as only a loose one would.
///
/// HARDCORE: it locks itself again and again. It is only to be pulled while its shackle is up: pulled while it is locked, it
/// is a fall.
final class UnlockedPadlock: Level {
    /// From the middle of the shackle to each of its legs.
    private static let leg: CGFloat = 58
    private lazy var gate = Gate(Scenery(self), paint, barAt: bar.center.y - barY, isFenced: isHard)
    private let shackle = Shape(), halo = Shape(), grip = Grip(), lock = UIView()
    private var values = [0, 0, 0, 0]
    /// How far the finger holds the shackle up, from 0 to 1, and where it took it.
    private var pulled: CGFloat = 0, from: CGFloat = 0
    /// How high the shackle is, and how fast it goes up: let go, it falls.
    private var lift: CGFloat = 0, speed: CGFloat = 0
    private var turns = 0, hasRefused = false, open: CGFloat = 0, isOpen = false
    /// The first jump, then the limit of the next ones, a point higher each time.
    private static let lowest: CGFloat = 7, highest: CGFloat = 14, gravity: CGFloat = 460
    /// How high the shackle is once out.
    private static let out: CGFloat = 26

    override var fuse: Double { 40 }
    /// Whether it is unlocked for now, and for how many seconds more it stays as it is.
    private(set) var isLoose = false
    /// Whether it was loose since the hand took it.
    private var holds = false
    private var stays = 1.6
    private static let loose = 0.75, locked = 0.9...1.8

    override func build() {
        // Higher than usual, for a padlock this large
        bar.center.y = (H * 0.26).rounded()
        number.font = Fonts.heavy(64)
        number.fit().at(W / 2, bar.center.y / 2 + 4)
        gate.live(0, open: 0)
        let leg = UnlockedPadlock.leg, middle = bar.center.y + 186 + (H - 400) * 0.35, top = middle - 49
        shackle.shape.fillColor = nil
        shackle.shape.strokeColor = paint.ink.cgColor
        shackle.shape.lineWidth = 20
        shackle.shape.lineCap = .butt
        // It turns around its left leg. The right one barely goes into the body: daylight shows under it at each jump
        shackle.draw { path in
            path.move(to: CGPoint(x: 0, y: 49))
            path.addLine(to: CGPoint(x: 0, y: -39))
            path.addArc(withCenter: CGPoint(x: leg, y: -39), radius: leg, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addLine(to: CGPoint(x: leg * 2, y: 6))
        }
        // Cut out from the gate
        halo.shape.fillColor = nil
        halo.shape.strokeColor = paint.ground.cgColor
        halo.shape.lineWidth = 30
        halo.shape.lineCap = .butt
        halo.shape.path = shackle.shape.path
        add(halo, W / 2 - leg, top)
        add(shackle, W / 2 - leg, top)
        let edge = UIView().sized(340, 108)
        edge.backgroundColor = paint.ground
        edge.layer.cornerRadius = 30
        edge.isUserInteractionEnabled = false
        add(edge, W / 2, middle)
        add(lock.sized(330, 98), W / 2, middle)
        lock.backgroundColor = paint.fill
        lock.layer.cornerRadius = 26
        for index in values.indices {
            let digit = wheel().named("digit\(index)"), before = Text("0", Fonts.heavy(40), paint.ink).fit()
            // The digit that leaves while the next one rolls in
            before.alpha = 0
            digit.addSubview(before)
            before.at(31, 34)
            digit.onPress = { [unowned self, unowned digit] in
                before.set(digit.title)
                before.fit()
                self.values[index] = (self.values[index] + 1) % 10
                digit.title = String(self.values[index])
                self.roll(digit.label, from: 64, to: 0)
                self.roll(before, from: 0, to: -64)
                if !self.isHard { self.jump(UnlockedPadlock.lowest + CGFloat(self.turns)) }
                self.turns += 1
                if !self.hasRefused && self.values.suffix(2).map(String.init).joined() == String(self.place) { self.refuse() }
            }
            lock.addSubview(digit)
            digit.at(165 + (CGFloat(index) - 1.5) * 76, 49)
        }
        grip.sized(216, 128).named("shackle")
        add(grip, W / 2, top - 64)
        grip.onStart = { [unowned self] in self.from = $0.y; if !self.isHard { self.jump(UnlockedPadlock.lowest) } }
        grip.onMove = { [unowned self] _, finger in self.pull(self.from - finger.y) }
        grip.onEnd = { [unowned self] _, _, _ in self.pulled = 0; self.holds = false }
    }

    /// The number of the level opened the padlock before: not this one, it says so, once.
    private func refuse() {
        hasRefused = true
        number.shakeSideways(18)
        if !isHard { jump(UnlockedPadlock.highest) }
    }

    private func wheel() -> Key {
        let digit = Key("0", paint, size: 40)
        digit.sized(62, 68)
        digit.backgroundColor = paint.ground
        digit.label.textColor = paint.ink
        digit.layer.borderColor = paint.ink.cgColor
        digit.layer.borderWidth = 3
        digit.layer.cornerRadius = 15
        digit.clipsToBounds = true
        return digit
    }

    private func roll(_ label: Text, from: CGFloat, to: CGFloat) {
        let roll = CABasicAnimation(keyPath: "transform.translation.y"), show = CABasicAnimation(keyPath: "opacity"), both = CAAnimationGroup()
        roll.fromValue = from
        roll.toValue = to
        show.fromValue = 1
        show.toValue = 1
        both.animations = [roll, show]
        both.duration = 0.14
        label.layer.add(both, forKey: "roll")
    }

    /// Just fast enough to reach this height, even when it is still in the air.
    private func jump(_ height: CGFloat) {
        speed = sqrt(2 * UnlockedPadlock.gravity * max(0, min(height, UnlockedPadlock.highest) - lift))
    }

    private func pull(_ by: CGFloat) {
        guard !isOpen else { return }
        pulled = (by / 56).clamped(0, 1)
        // Taken in time, it is held: the hand may end its move
        holds = holds || isLoose
        if isHard && !holds { resist(); return }
        guard pulled == 1 else { return }
        release()
    }

    private func release() {
        lift = UnlockedPadlock.out
        isOpen = true
        grip.isUserInteractionEnabled = false
        Sounds.shared.play(.click)
        tap(.heavy)
        lock.hop(8, 0.35)
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    /// It does not give, then it is too late.
    private func resist() {
        guard pulled > 0.35 else { return }
        pulled = 0
        Sounds.shared.play(.knock)
        shackle.shakeSideways(6)
        fall()
    }

    private func turnTheKey(_ dt: Double) {
        stays -= dt
        if stays < 0 {
            isLoose.toggle()
            stays = isLoose ? UnlockedPadlock.loose : .random(in: UnlockedPadlock.locked)
            Sounds.shared.play(isLoose ? .click : .knock, share: isLoose ? 1 : 0.5)
            tap(isLoose ? .light : .medium)
        }
        // Loose, it rattles: daylight shows under it
        lift = lift.towards(isLoose ? 11 + 3 * abs(CGFloat(sin(time * 16))) + pulled * 12 : 0, isLoose ? 18 : 40, dt)
    }

    override func tick(_ dt: Double) {
        if isOpen {
            open = min(1, open + CGFloat(dt) / 0.45)
        } else if isHard {
            turnTheKey(dt)
        } else {
            speed -= UnlockedPadlock.gravity * CGFloat(dt)
            lift += speed * CGFloat(dt)
            let rest = pulled * UnlockedPadlock.out
            if lift <= rest {
                if lift < 0 && speed < -30 { Sounds.shared.play(.knock, share: 0.4) }
                lift = rest
                speed = 0
            }
        }
        // It leans as it goes up, then swings open
        shackle.transform = CGAffineTransform(translationX: 0, y: -lift).rotated(by: -lift * 0.0052 - open * 0.66)
        halo.transform = shackle.transform
        gate.live(CGFloat(time), open: open)
    }
}
