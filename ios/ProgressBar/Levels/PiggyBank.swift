import simd
import UIKit

/// What fills the bar is in a piggy bank: turn it upside down, then tap it, for the coins to fall out. Or break it, as
/// most would rather do: each blow of the finger cracks it a little more, until it bursts. But then its coins lie on the
/// floor, where no finger takes them: they are still to be poured, upside down. And it takes so many blows that turning
/// it over at once is always faster.
///
/// HARDCORE: there is a trouser button among the coins, which must not get into the bar. Once the pig is broken, it can
/// be thrown out of the screen, by either side. See PiggyBankHard.
final class PiggyBank: Level {
    override var isStepFelt: Bool { false }

    /// Its origin is between the feet of the pig, whose slot is 134 above.
    private let holder = UIView(), stuck = UIView(), stuckButton = UIView(), eye = Shape(), shut = Shape()
    private var size: CGFloat = 1
    /// The coins on their way to the bar, from 0 to 1.
    private var coins: [(view: UIView, way: Double)] = []
    /// Which of the things inside is the trouser button, if there is one: never the first to come.
    private lazy var odd: Int? = hard(nil, .random(in: 1...4))
    private lazy var inside = hard(5, 6) // once for all, hard-check: 5
    override var fuse: Double { 40 }
    private let crack = Shape()
    private var blows = 0, struck = -1.0
    /// The pieces of the pig once it has burst, each with its speed and its spin.
    private var shards: [(view: Shape, speed: CGPoint, spin: CGFloat)] = []
    private var burst: Double?
    /// The coins it leaves on the floor, and how fast each goes.
    private(set) var loose: [(coin: Grip, speed: CGPoint)] = []
    /// Where the pig stood: any lower, a finger taking a coin would be at the edge of the system.
    private var floor: CGFloat { base - PiggyBank.coin * size }
    /// That many blows, no closer than that: longer than it takes to tap all the coins out.
    private static let enough = 20, apart = 0.1
    private static let cracks: [(CGPoint, CGPoint)] = [(-8, -128, -18, -108), (-18, -108, -4, -92), (-4, -92, -20, -72), (-18, -108, -40, -98), (-4, -92, 18, -84), (-20, -72, -6, -48), (-20, -72, -48, -66)]
        .map { (CGPoint(x: $0.0, y: $0.1), CGPoint(x: $0.2, y: $0.3)) }
    /// How long it has been upside down, and since it no longer is: a tap may blur that for an instant.
    private var over = 0.0, lost = 0.0
    private var taps = 0, landed = 0, last = -1.0
    /// How far the next coin sticks out of the slot, and how much the pig was just shaken.
    private var out: CGFloat = 0.35, jolt = 0.0
    private static let slot: CGFloat = 134, coin: CGFloat = 17
    private var base: CGFloat { min(H - 22, barY + 28 + 172 * size) }
    override var usesMotion: Bool { true }

    override func build() {
        size = min(210, H - 60 - barY) / 160
        holder.isUserInteractionEnabled = false
        add(holder, W / 2, base)
        holder.addSubview(coin(stuck))
        holder.addSubview(trouserButton(stuckButton, size, paint))
        for x in [-46, 24] as [CGFloat] { holder.piece(size, fill: paint.fill) { $0.append(UIBezierPath(roundedRect: CGRect(x: x, y: -40, width: 24, height: 40), cornerRadius: 8)) } }
        holder.piece(size, stroke: paint.fill, width: 6) { path in
            path.move(to: CGPoint(x: -74, y: -84))
            path.addCurve(to: CGPoint(x: -86, y: -106), controlPoint1: CGPoint(x: -92, y: -84), controlPoint2: CGPoint(x: -98, y: -104))
            path.addCurve(to: CGPoint(x: -98, y: -92), controlPoint1: CGPoint(x: -76, y: -107), controlPoint2: CGPoint(x: -78, y: -92))
        }
        holder.piece(size, fill: paint.fill) { $0.append(UIBezierPath(ovalIn: CGRect(x: -80, y: -134, width: 154, height: 114))) }
        func ear(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: 26, y: -116))
            path.addQuadCurve(to: CGPoint(x: 62, y: -142), controlPoint: CGPoint(x: 38, y: -146))
            path.addQuadCurve(to: CGPoint(x: 54, y: -100), controlPoint: CGPoint(x: 66, y: -120))
            path.close()
        }
        func snout(_ path: UIBezierPath) { path.append(UIBezierPath(roundedRect: CGRect(x: 62, y: -94, width: 30, height: 38), cornerRadius: 12)) }
        for part in [ear, snout] {
            holder.piece(size, stroke: paint.ground, width: 9, part)
            holder.piece(size, fill: paint.fill, stroke: paint.fill, width: 2, part)
        }
        for y in [-82, -68] as [CGFloat] { holder.piece(size, fill: paint.ground) { $0.append(UIBezierPath(ovalIn: CGRect(x: 76.5, y: y - 3.5, width: 7, height: 7))) } }
        // Its eye shuts when it is shaken
        eye.shape.fillColor = paint.ground.cgColor
        eye.draw { [size] in $0.append(UIBezierPath(ovalIn: CGRect(x: 38.5 * size, y: -97.5 * size, width: 11 * size, height: 11 * size))) }
        shut.shape.strokeColor = paint.ground.cgColor
        shut.shape.lineWidth = 4 * size
        shut.draw { [size] in $0.move(to: CGPoint(x: 38 * size, y: -92 * size)); $0.addLine(to: CGPoint(x: 50 * size, y: -92 * size)) }
        holder.addSubview(eye)
        holder.addSubview(shut)
        crack.shape.strokeColor = paint.ground.cgColor
        crack.shape.lineWidth = 4 * size
        holder.addSubview(crack)
        // The slot, on its back
        holder.piece(size, stroke: paint.ground, width: 6) { $0.move(to: CGPoint(x: -20, y: -128)); $0.addLine(to: CGPoint(x: 20, y: -128)) }
        lay()
    }

    @discardableResult
    private func coin(_ view: UIView) -> UIView {
        let far = PiggyBank.coin
        view.isUserInteractionEnabled = false
        view.piece(size, fill: paint.ground) { $0.append(UIBezierPath(ovalIn: CGRect(x: -far, y: -far, width: far * 2, height: far * 2))) }
        view.piece(size, fill: paint.ink) { $0.append(UIBezierPath(ovalIn: CGRect(x: 3 - far, y: 3 - far, width: far * 2 - 6, height: far * 2 - 6))) }
        view.piece(size, stroke: paint.ground, width: 2.5) { $0.append(UIBezierPath(ovalIn: CGRect(x: 7 - far, y: 7 - far, width: far * 2 - 14, height: far * 2 - 14))) }
        return view
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        if motion.held.y < -0.42 {
            over += dt
            lost = 0
        } else {
            lost += dt
            if lost > 0.35 { over = 0 }
        }
        // The buzz that answers a tap would be felt as another one
        if time - last > 0.35 && length(motion.force - motion.up) > 0.2 { knock(); if over == 0 { toss() } }
    }

    /// On the glass or on the back, a tap is a tap.
    override func touched(_ p: CGPoint) {
        knock()
        if over == 0, hard(taps == 0, true), burst == nil, p.distance(to: CGPoint(x: W / 2, y: base - 78 * size)) < 95 * size { hit() }
    }

    private func hit() {
        guard time - struck > PiggyBank.apart else { return }
        struck = time
        blows += 1
        tap(.light)
        crack.draw { [size, blows] path in
            for (from, to) in PiggyBank.cracks.prefix((blows * PiggyBank.cracks.count + PiggyBank.enough - 1) / PiggyBank.enough) {
                path.move(to: CGPoint(x: from.x * size, y: from.y * size))
                path.addLine(to: CGPoint(x: to.x * size, y: to.y * size))
            }
        }
        guard blows >= PiggyBank.enough else { return }
        tap(.heavy)
        burst = 0
        // What came out before stays out
        let left = (taps..<inside).filter { $0 != odd } + (taps..<inside).filter { $0 == odd }
        taps = inside
        holder.isHidden = true
        for index in 0..<13 {
            let angle = CGFloat.pi * (1.1 + 0.8 * CGFloat(index) / 12) + .random(in: -0.15...0.15), speed = CGFloat.random(in: 170...360) * size, far = CGFloat.random(in: 14...34) * size
            let piece = Shape(fill: paint.fill)
            piece.draw {
                $0.move(to: CGPoint(x: -far, y: -far * 0.4))
                $0.addLine(to: CGPoint(x: far * 0.3, y: -far))
                $0.addLine(to: CGPoint(x: far, y: far * (index % 2 == 0 ? 0.2 : 0.7)))
                $0.addLine(to: CGPoint(x: -far * 0.3, y: far * 0.8))
                $0.close()
            }
            add(piece, W / 2, base - 78 * size)
            shards.append((piece, CGPoint(x: cos(angle) * speed * 1.5, y: sin(angle) * speed), .random(in: -8...8)))
        }
        for index in left {
            let isButton = index == odd
            let loose = Grip().sized(76, 76).named(isButton ? PiggyBank.button : "coin\(index)"), side = CGFloat(index) - CGFloat(inside - 1) / 2
            loose.addSubview((isButton ? trouserButton(UIView(), size, paint) : coin(UIView())).at(38, 38))
            // Only what does not belong there can be taken away
            loose.isUserInteractionEnabled = isButton
            loose.isAccessibilityElement = true
            loose.accessibilityLabel = isButton ? "🔘" : "🪙"
            add(loose, W / 2 + side * 22 * size, base - 70 * size)
            loose.onEnd = { [unowned self] _, speed, moved in
                self.letGo(loose, moved)
                self.throwOut(loose, speed)
            }
            self.loose.append((loose, CGPoint(x: side * 105, y: -230 - .random(in: 0...90))))
        }
    }

    /// The button goes on the way it was thrown, or falls over the side it was brought to.
    private func throwOut(_ button: Grip, _ speed: CGPoint) {
        guard let index = loose.firstIndex(where: { $0.coin === button }) else { return }
        let x = button.center.x, isOver = x < barLeft || x > barLeft + barWidth
        if isOver || abs(speed.x) > 250 { loose[index].speed = CGPoint(x: isOver ? (x < W / 2 ? -420 : 420) : speed.x.clamped(-1_200, 1_200), y: speed.y.clamped(-500, 0)) }
    }

    /// Only touched, it jumps.
    private func letGo(_ coin: Grip, _ moved: Bool) {
        guard let index = loose.firstIndex(where: { $0.coin === coin }) else { return }
        loose[index].speed = CGPoint(x: 0, y: moved ? 0 : -190)
    }

    /// Shaken, they jump, and fall back.
    private func toss() {
        for index in loose.indices where loose[index].coin.center.y > floor - 4 { loose[index].speed.y = -.random(in: 140...230) }
    }

    /// Down is where the ground is: on the floor, or on the bar once the phone is upside down.
    private func roll(_ dt: Double) {
        let isPouring = over > 0.5, pull: CGFloat = isPouring ? -1100 : 1100, step = CGFloat(dt), near = PiggyBank.coin * size + 8
        for index in loose.indices {
            let coin = loose[index].coin
            guard !coin.isHeld else { continue }
            loose[index].speed.y += pull * step
            let x = coin.center.x + loose[index].speed.x * step
            coin.center.x = coin.accessibilityIdentifier == PiggyBank.button ? x : x.clamped(barLeft + 20, barLeft + barWidth - 20)
            coin.center.y += loose[index].speed.y * step
            if coin.center.y > floor {
                coin.center.y = floor
                let isLoud = loose[index].speed.y > 120
                if isLoud { Sounds.shared.play(.knock, share: 0.3) }
                loose[index].speed = CGPoint(x: loose[index].speed.x * (abs(loose[index].speed.x) > 300 ? 0.9 : 0.6), y: isLoud ? -loose[index].speed.y * 0.35 : 0)
            }
            coin.subviews[0].transform = .init(rotationAngle: coin.center.x / 20)
        }
        // Out of the screen for good
        for (coin, _) in loose where coin.accessibilityIdentifier == PiggyBank.button && !(whole.minX - 30...whole.maxX + 30).contains(coin.center.x) {
            loose.removeAll { $0.coin === coin }
            coin.removeFromSuperview()
            Sounds.shared.play(.drop)
        }
        // Poured, one that reaches the bar is in it; so is the button carried there
        for (coin, _) in loose.sorted(by: { a, _ in a.coin.accessibilityIdentifier == PiggyBank.button }) where coin.center.y < barY + near && (coin.isHeld || isPouring) && abs(coin.center.x - W / 2) < barWidth / 2 + 20 {
            loose.removeAll { $0.coin === coin }
            coin.removeFromSuperview()
            land(isButton: coin.accessibilityIdentifier == PiggyBank.button)
        }
    }

    private func land(isButton: Bool) {
        if isButton { fall(); return }
        tap(.medium)
        landed += 1
        count()
    }

    /// The last coin does not save who tips the button along: it is on its way too.
    private func count() {
        let isButtonComing = over > 0.5 && loose.contains { $0.coin.accessibilityIdentifier == PiggyBank.button }
        if landed < 5 || !isButtonComing { filled = Double(landed) * 20 }
    }

    private func fly(_ dt: Double) {
        guard let since = burst else { return }
        burst = since + dt
        let t = CGFloat(since + dt)
        for (view, speed, spin) in shards {
            view.center = CGPoint(x: W / 2 + speed.x * t, y: base - 78 * size + speed.y * t + 500 * size * t * t)
            view.transform = .init(rotationAngle: spin * t)
        }
    }

    private func knock() {
        guard time - last > 0.2, taps < inside else { return }
        last = time
        jolt = 1
        // The right way up, the coins only jump and fall back
        guard over > 0.5 else { return }
        taps += 1
        out = 0
        tap(.medium)
        let view = taps - 1 == odd ? trouserButton(UIView(), size, paint) : coin(UIView())
        if taps - 1 == odd { view.accessibilityIdentifier = PiggyBank.button }
        insertSubview(view.at(W / 2, base - (PiggyBank.slot + PiggyBank.coin) * size), belowSubview: holder)
        coins.append((view, 0))
    }

    override func tick(_ dt: Double) {
        out += ((over > 0.5 ? 1 : 0.35) - out) * CGFloat(min(1, dt * 5))
        jolt = max(0, jolt - dt * 2.5)
        fly(dt)
        roll(dt)
        // The phone turned back in time, the button fell again
        if isHard && landed == 5 { count() }
        // From the slot to the bar, faster and faster, spinning
        let from = base - (PiggyBank.slot + PiggyBank.coin) * size
        for index in coins.indices {
            coins[index].way += dt / 0.45
            let way = CGFloat(max(0, coins[index].way))
            coins[index].view.center.y = from + (barY - from) * way * way
            coins[index].view.transform = .init(scaleX: max(0.15, abs(cos(way * 9))), y: 1)
        }
        for one in coins where one.way >= 1 {
            one.view.removeFromSuperview()
            if one.view.accessibilityIdentifier == PiggyBank.button { fall() } else { landed += 1; filled = Double(landed) * 20 }
        }
        coins.removeAll { $0.way >= 1 }
        lay()
    }

    private func lay() {
        let sway = over > 0 ? 0 : sin(time * 1.8) * 0.03
        holder.transform = CGAffineTransform(translationX: 0, y: over > 0 ? 0 : -CGFloat(sin(jolt * .pi)) * 10).rotated(by: CGFloat(sway + sin(jolt * 6 * .pi) * jolt * 0.09))
        stuck.isHidden = taps == inside || taps == odd
        stuckButton.isHidden = taps != odd
        stuck.center = CGPoint(x: 0, y: (6 - PiggyBank.slot - out * 15) * size)
        stuckButton.center = stuck.center
        eye.isHidden = jolt > 0.3
        shut.isHidden = !eye.isHidden
    }
}
