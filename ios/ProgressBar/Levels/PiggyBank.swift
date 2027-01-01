import simd
import UIKit

/// What fills the bar is in a piggy bank: turn it upside down, then tap it, for the coins to fall out.
final class PiggyBank: Level {
    override var isStepFelt: Bool { false }

    /// Its origin is between the feet of the pig, whose slot is 134 above.
    private let holder = UIView(), stuck = UIView(), eye = Shape(), shut = Shape()
    private var size: CGFloat = 1
    /// The coins on their way to the bar, from 0 to 1.
    private var coins: [(view: UIView, way: Double)] = []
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
        if time - last > 0.35 && length(motion.force - motion.up) > 0.2 { knock() }
    }

    /// On the glass or on the back, a tap is a tap.
    override func touched(_ p: CGPoint) { knock() }

    private func knock() {
        guard time - last > 0.2, taps < 5 else { return }
        last = time
        jolt = 1
        // The right way up, the coins only jump and fall back
        guard over > 0.5 else { return }
        taps += 1
        out = 0
        tap(.medium)
        let view = coin(UIView())
        insertSubview(view.at(W / 2, base - (PiggyBank.slot + PiggyBank.coin) * size), belowSubview: holder)
        coins.append((view, 0))
    }

    override func tick(_ dt: Double) {
        out += ((over > 0.5 ? 1 : 0.35) - out) * CGFloat(min(1, dt * 5))
        jolt = max(0, jolt - dt * 2.5)
        // From the slot to the bar, faster and faster, spinning
        let from = base - (PiggyBank.slot + PiggyBank.coin) * size
        for index in coins.indices {
            coins[index].way += dt / 0.45
            let way = CGFloat(coins[index].way)
            coins[index].view.center.y = from + (barY - from) * way * way
            coins[index].view.transform = .init(scaleX: max(0.15, abs(cos(way * 9))), y: 1)
        }
        for one in coins where one.way >= 1 {
            one.view.removeFromSuperview()
            landed += 1
            filled = Double(landed) * 20
        }
        coins.removeAll { $0.way >= 1 }
        lay()
    }

    private func lay() {
        let sway = over > 0 ? 0 : sin(time * 1.8) * 0.03
        holder.transform = CGAffineTransform(translationX: 0, y: over > 0 ? 0 : -CGFloat(sin(jolt * .pi)) * 10).rotated(by: CGFloat(sway + sin(jolt * 6 * .pi) * jolt * 0.09))
        stuck.isHidden = taps == 5
        stuck.center = CGPoint(x: 0, y: (6 - PiggyBank.slot - out * 15) * size)
        eye.isHidden = jolt > 0.3
        shut.isHidden = !eye.isHidden
    }
}
