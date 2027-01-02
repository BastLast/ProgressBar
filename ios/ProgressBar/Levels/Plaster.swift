import UIKit

/// The bar is full already, but ill in bed, with a plaster on. Pulled slowly it stretches and sticks again, and the bar
/// suffers for nothing: it has to be torn off.
///
/// HARDCORE: there are three of them, which do not come off from the same side; faster, and one that hurts is a fall.
final class Plaster: Level {
    private lazy var stage = Scenery(self)
    private lazy var ward = Ward(stage, paint, lower: bar.center.y - barY)
    private var strips: [Strip] = []
    private var trail: [(pull: CGFloat, time: Double)] = []
    private var from = CGPoint.zero
    /// How fast is fast enough, less and less after each miss.
    private lazy var needed: CGFloat = hard(900, 1100)
    private lazy var far: CGFloat = hard(130, 90)
    override var fuse: Double { 15 }
    override var overflow: CGRect { bar.frame }

    override func build() {
        let y = (H * 0.55).rounded()
        bar.sized(barWidth, 34).center.y = y
        bar.set(100, animated: false)
        addSubview(ward.front.at(W / 2, y))
        for index in 0..<(isHard ? 3 : 1) {
            let strip = isHard ? Strip(paint, half: 62, side: index == 1 ? -1 : 1) : Strip(paint, half: 220, side: 1)
            strips.append(strip)
            add(strip, W / 2 + (isHard ? CGFloat(index - 1) * 160 : 0), y)
        }
        for (index, strip) in strips.enumerated() {
            let wide: CGFloat = isHard ? 84 : 150
            strip.grip.sized(wide, 150).named(index == 0 ? "corner" : "corner\(index)")
            add(strip.grip, strip.center.x + strip.side * (strip.half - (isHard ? 12 : 25)), y)
            strip.grip.onStart = { [unowned self] in
                self.from = $0
                strip.isRefused = false
                self.trail = [(0, self.time)]
            }
            strip.grip.onMove = { [unowned self] _, finger in self.pulled(strip, to: finger) }
            strip.grip.onEnd = { [unowned self] _, _, moved in
                self.ward.fears = nil
                guard !strip.isOff else { return }
                if !moved { strip.peeled = 50 }
                if strip.pull > 30 { self.hurt() }
                strip.pull = 0
            }
        }
        lay(0)
    }

    private func pulled(_ strip: Strip, to finger: CGPoint) {
        guard !strip.isOff else { return }
        ward.fears = finger - ward.front.center
        // Upwards or downwards will do as well, but it cannot go where it is not stuck
        let along = (from.x - finger.x) * strip.side
        strip.pull = hypot(max(0, along), finger.y - from.y)
        if along < -40 && strip.pull < 40 && !strip.isRefused { strip.isRefused = true; strip.shakeSideways(6) }
        trail = trail.filter { time - $0.time < 0.12 } + [(strip.pull, time)]
        let first = trail[0], speed = (strip.pull - first.pull) / CGFloat(max(1.0 / 60, time - first.time))
        strip.peeled = max(34, min(strip.pull / 2, strip.half * 0.6))
        if strip.pull > far && speed > needed { tear(strip) }
    }

    private func tear(_ strip: Strip) {
        strip.isOff = true
        strip.pull = 0
        strip.grip.isUserInteractionEnabled = false
        ward.surprise()
        Sounds.shared.play(.peel)
        tap(.heavy)
        guard strips.allSatisfy(\.isOff) else { return }
        number.hop(16, 0.4)
        after(0.55) { [unowned self] in self.filled = 100 }
    }

    /// It sticks again, and the bar winces. Every try makes the next one easier.
    private func hurt() {
        if isHard { fall(); return }
        needed = max(350, needed * 0.8)
        ward.hurt()
        tap(.medium)
    }

    /// Anywhere else it holds: only its end shows that it can come off.
    override func down(_ p: CGPoint) {
        for strip in strips where !strip.isOff && abs(p.y - strip.center.y) < 70 && abs(p.x - strip.center.x) < strip.half { strip.peeled = max(strip.peeled, strip.half > 100 ? 60 : 40) }
    }

    override func tick(_ dt: Double) { lay(dt) }

    /// It is still glad while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { lay(dt) }
    }

    private func lay(_ dt: Double) {
        for (index, strip) in strips.enumerated() { strip.live(dt, time + Double(index)) }
        ward.live(CGFloat(dt), CGFloat(time), strain: min(1, (strips.map(\.pull).max() ?? 0) / 130), isCured: strips.allSatisfy(\.isOff))
    }
}

/// A plaster stuck on the bar: its end, on the right or on the left, is folded back over the rest of it.
private final class Strip: UIView {
    static let high: CGFloat = 45
    let half: CGFloat, side: CGFloat, grip = Grip()
    /// How much has come off, and how far the hand has pulled.
    var peeled: CGFloat = 14, pull: CGFloat = 0
    var isOff = false, isRefused = false
    private let cloth = UIView(), body = Shape(), pad = Shape(), holes = Shape(), flap = Shape()

    init(_ paint: Paint, half: CGFloat, side: CGFloat) {
        (self.half, self.side) = (half, side)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        addSubview(cloth)
        cloth.transform = .init(scaleX: side, y: 1)
        for (part, color) in [(body, paint.pale), (pad, paint.mid), (holes, paint.ground), (flap, paint.ink)] {
            part.shape.fillColor = color.cgColor
            cloth.addSubview(part)
        }
        for part in [body, flap] {
            part.shape.strokeColor = paint.ground.cgColor
            part.shape.lineWidth = 4
        }
    }

    required init?(coder: NSCoder) { nil }

    func live(_ dt: Double, _ time: Double) {
        if isOff {
            peeled = min(half * 2, peeled + CGFloat(dt) * 4200)
            if peeled >= half * 1.6 {
                center = center + CGPoint(x: CGFloat(dt) * -2600 * side, y: CGFloat(dt) * -500)
                transform = transform.rotated(by: CGFloat(dt) * 1.4 * side)
            }
        } else if !grip.isHeld {
            let rest = 16 + CGFloat(max(0, sin(time * 2.4))) * 14
            peeled = peeled > rest + 4 ? max(rest, peeled - CGFloat(dt) * 700) : rest
        } else if pull < 1 {
            peeled = 34
        }
        lay()
    }

    /// Its end stretches when the glue no longer gives way.
    private func lay() {
        let high = Strip.high, fold = half - peeled, wide = half * 0.32, first = half - (half > 100 ? 40 : 18)
        let long = max(peeled, min(pull - peeled, peeled * 1.6)), thin = high * (1 - 0.35 * (long / max(1, peeled) - 1))
        body.shape.path = UIBezierPath(roundedRect: CGRect(x: -half, y: -high, width: max(0, fold + half), height: high * 2), byRoundingCorners: [.topLeft, .bottomLeft], cornerRadii: CGSize(width: 26, height: 26)).cgPath
        pad.shape.path = fold > -wide ? CGPath(rect: CGRect(x: -wide, y: -high + 8, width: min(wide, fold) + wide, height: high * 2 - 16), transform: nil) : nil
        holes.draw { path in
            for column in 0..<5 {
                let x = first - CGFloat(column) * 30
                guard x > wide + 8 else { break }
                for spot in [-x, x] where spot < fold - 6 { for y in [-18, 18] as [CGFloat] { path.disc(spot, y, 4) } }
            }
        }
        flap.shape.path = UIBezierPath(roundedRect: CGRect(x: fold - long, y: -thin, width: long, height: thin * 2), byRoundingCorners: [.topLeft, .bottomLeft], cornerRadii: CGSize(width: min(26, long), height: 26)).cgPath
    }
}
