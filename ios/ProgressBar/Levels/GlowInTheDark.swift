import UIKit

private extension UIColor {
    var light: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return r * 0.3 + g * 0.59 + b * 0.11
    }
}

/// The bar itself glows in the dark: it keeps the light it is given, and shows it only once the lamp is off. The lamp
/// slides along a rail and lights a fifth of the bar; its chain is pulled, or touched, to switch it. It is taken all along
/// the bar, then switched off. The glow lasts far more than a quiet stroll of the lamp: too late, the lamp comes back on and
/// lights again what has faded.
///
/// HARDCORE: its light is narrower and the glow does not last: too slow, the first end is out before the last is lit, and
/// too fast, nothing is stored.
final class GlowInTheDark: Level {
    /// The rail and the bar, from where the bar of the other levels is; then the mouth of the lamp.
    static let rail: CGFloat = -16, low: CGFloat = 132, mouth: CGFloat = 38
    private static let half: CGFloat = 27, thick: CGFloat = 10, chainAt: CGFloat = 17, chainLong: CGFloat = 26
    /// The share of the bar that is lit at once, and where the lamp first hangs, to the left.
    private static let start: CGFloat = 0.46
    private lazy var wide: CGFloat = hard(0.2, 0.13)
    private static let pieces = 96
    /// How long the light takes to be stored, and how long it is given back; under `faded`, a piece is out.
    private static let faded = 1.0
    private lazy var charging = hard(0.2, 0.3)
    private lazy var lasting = hard(13.0, 4.5)
    override var fuse: Double { 30 }
    /// What counts as the whole bar, and the seconds it is looked at.
    private static let nearly = 0.95, enjoying = 0.9, dimming = 0.4
    /// How far a finger goes before it slides or pulls, and how far the chain is pulled.
    private static let slop: CGFloat = 9, pulled: CGFloat = 26

    private let room = UIView(), beam = Shape(), shadow = UIView(), track = UIView(), plastic = Stripe()
    private let trolley = UIView(), hanging = UIView(), rod = UIView(), shade = Shape(), bulb = UIView(), chain = UIView(), cord = UIView(), bead = UIView()
    private let grip = Slider()
    private let halos: [(view: Stripe, wider: CGFloat, strength: CGFloat)] = [(38, 0.04), (30, 0.05), (23, 0.06), (16, 0.08), (10, 0.1), (5, 0.14), (0, 1)].map { (Stripe(), $0.0, $0.1) }

    private(set) var isLit = true
    /// How bright the room is, from 0 to 1. It never changes fast, however the chain is pulled: nothing flashes.
    private var light: CGFloat = 1
    /// Along the rail, from the middle of the bar: where the lamp is, and where the finger wants it.
    private(set) var lamp: CGFloat = 0
    private var goal: CGFloat = 0, speed: CGFloat = 0
    /// How far the lamp and its chain hang from upright, to the right, and how fast that changes.
    private var tilt: CGFloat = 0, tilting: CGFloat = 0, swing: CGFloat = 0, swinging: CGFloat = 0
    /// The seconds each piece of the bar still glows, from its left end; and for how long the whole of it was enjoyed.
    private var left = [Double](repeating: 0, count: pieces), enjoyed = 0.0

    private enum Hold { case none, taken, slides, pulls }
    private var hold = Hold.none, from = CGPoint.zero, grabbed: CGFloat = 0, pull: CGFloat = 0

    /// The wall is lit or dark in any look; the light and the darkness are those of the theme.
    private lazy var isInkDark = paint.ink.light < paint.ground.light
    private lazy var night = isInkDark ? paint.ink : paint.ground
    private lazy var white = isInkDark ? paint.onFill : paint.ink
    private lazy var glow = isInkDark ? paint.ground : paint.fill
    private lazy var wall = paint.ink.over(paint.ground, isInkDark ? 0.2 : 0.24)
    private lazy var ray = isInkDark ? white.over(paint.ground, 0.3) : paint.ink.over(paint.ground, 0.46)

    private var reach: CGFloat { barWidth / 2 }
    /// The farthest the lamp goes: its light then reaches a little beyond the end of the bar.
    private var farthest: CGFloat { reach * (1 - wide * 0.7) }
    /// Where the light falls on the bar, the lamp hanging as it does.
    private var spot: CGFloat { lamp + tan(tilt) * (GlowInTheDark.low - GlowInTheDark.rail) }

    override func build() {
        room.frame = bounds
        room.isUserInteractionEnabled = false
        insertSubview(room, at: 0)
        // There has to be room for the lamp between the number and the bar: what overflows starts from there too
        let y = barY + GlowInTheDark.low, thick = GlowInTheDark.thick
        bar.center.y = y
        bar.isHidden = true
        for view in [shadow, track, trolley, hanging, rod, bulb, chain, cord, bead] { view.isUserInteractionEnabled = false }
        add(beam, 0, 0)
        shadow.layer.cornerRadius = thick
        add(shadow.sized(barWidth, thick * 2), W / 2 + 5, y + 9)
        add(plastic.sized(barWidth, thick * 2), W / 2, y).inset = 0
        for halo in halos {
            add(halo.view.sized(barWidth + halo.wider * 2, (thick + halo.wider) * 2), W / 2, y).inset = halo.wider
        }
        track.layer.cornerRadius = 2.5
        // As long as the lamp goes
        add(track.sized(farthest * 2 + 65, 5), W / 2, barY + GlowInTheDark.rail)
        trolley.layer.cornerRadius = 6
        add(trolley.sized(26, 12), W / 2, barY + GlowInTheDark.rail)
        hang()
        grip.sized(148, GlowInTheDark.low - GlowInTheDark.rail + 80).named("lamp")
        grip.accessibilityLabel = text("scene94")
        // It says what the drawing shows, and more: once is enough
        subviews.first { $0.accessibilityLabel == text("scene94") && $0 !== grip }?.isAccessibilityElement = false
        grip.onStart = { [unowned self] in self.take($0) }
        grip.onMove = { [unowned self] _, finger in self.drag(finger) }
        grip.onEnd = { [unowned self] _, _, _ in self.leave() }
        grip.onSwitch = { [unowned self] in self.flip() }
        grip.onStep = { [unowned self] in self.slide(to: self.goal + $0 * self.farthest / 3) }
        add(grip, W / 2, barY + (GlowInTheDark.low + GlowInTheDark.rail) / 2)
        goal = -reach * GlowInTheDark.start
        lamp = goal
        shine(1, spot)
        lay()
    }

    /// The lamp turns around the rail, and its chain around the edge of the lamp.
    private func hang() {
        let long = GlowInTheDark.mouth - GlowInTheDark.rail, half = GlowInTheDark.half
        add(hanging, W / 2, barY + GlowInTheDark.rail)
        rod.frame = CGRect(x: -2, y: 0, width: 4, height: long - 28)
        bulb.frame = CGRect(x: -11, y: long - 11, width: 22, height: 22)
        bulb.layer.cornerRadius = 11
        shade.shape.lineWidth = 4
        shade.draw { path in
            path.move(to: CGPoint(x: -9, y: long - 32))
            for p in [CGPoint(x: 9, y: long - 32), CGPoint(x: half, y: long), CGPoint(x: -half, y: long)] { path.addLine(to: p) }
            path.close()
        }
        chain.at(GlowInTheDark.chainAt, long)
        cord.frame = CGRect(x: -1.25, y: 0, width: 2.5, height: GlowInTheDark.chainLong)
        bead.frame = CGRect(x: -6.5, y: GlowInTheDark.chainLong - 1.5, width: 13, height: 13)
        bead.layer.cornerRadius = 6.5
        [cord, bead].forEach(chain.addSubview)
        [rod, bulb, shade, chain].forEach(hanging.addSubview)
    }

    // MARK: The hand

    private func take(_ finger: CGPoint) {
        from = finger
        hold = .taken
    }

    private func drag(_ finger: CGPoint) {
        let across = finger.x - from.x, down = finger.y - from.y
        if hold == .taken && hypot(across, down) > GlowInTheDark.slop {
            hold = down > abs(across) ? .pulls : .slides
            grabbed = finger.x - lamp
        }
        if hold == .slides { slide(to: finger.x - grabbed) }
        if hold == .pulls {
            pull = min(down, GlowInTheDark.pulled)
            if down > GlowInTheDark.pulled {
                hold = .none
                flip()
            }
        }
    }

    private func leave() {
        if hold == .taken && from.y < barY + GlowInTheDark.low - 24 {
            pull = GlowInTheDark.pulled
            flip()
        }
        hold = .none
    }

    /// Touched elsewhere, the lamp shivers: that is what moves here.
    override func down(_ p: CGPoint) { swinging += 1.6 }

    private func slide(to x: CGFloat) { goal = x.clamped(-farthest, farthest) }

    private func flip() {
        guard !isWon else { return }
        isLit.toggle()
        swinging += 2
        tap()
        Sounds.shared.play(.click)
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification: .announcement, argument: state) }
    }

    // MARK: The light

    override func tick(_ dt: Double) {
        let before = lamp, lightBefore = spot
        lamp += (goal - lamp) * min(1, 20 * CGFloat(dt))
        sway(lamp - before, CGFloat(dt))
        light = (light + CGFloat((isLit ? dt : -dt) / GlowInTheDark.dimming)).clamped(0, 1)
        if hold != .pulls { pull -= pull * min(1, 12 * CGFloat(dt)) }
        for piece in left.indices { left[piece] = max(0, left[piece] - dt) }
        if isLit {
            // All the way between two frames, however fast the hand
            let lightAfter = spot, steps = max(1, Int((abs(lightAfter - lightBefore) / 6).rounded(.up)))
            for step in 1...steps { shine(dt / Double(steps), lightBefore + (lightAfter - lightBefore) * CGFloat(step) / CGFloat(steps)) }
        }
        lay()
        fill(dt)
    }

    private func shine(_ seconds: Double, _ at: CGFloat) {
        for piece in left.indices {
            let middle = reach * (2 * (CGFloat(piece) + 0.5) / CGFloat(GlowInTheDark.pieces) - 1)
            if abs(middle - at) < reach * wide { left[piece] = min(lasting, left[piece] + seconds * lasting / charging) }
        }
    }

    private func sway(_ moved: CGFloat, _ dt: CGFloat) {
        let now = moved / max(dt, 0.001), push = (now - speed).clamped(-900, 900)
        speed = now
        tilting -= push * 0.0011
        swinging -= push * 0.002
        // In small steps, for the slow frames
        for _ in 0..<4 {
            let part = dt / 4
            tilting += (-46 * tilt - 4.5 * tilting + 1.1 * CGFloat(sin(time * 1.9))) * part
            tilt = (tilt + tilting * part).clamped(-0.2, 0.2)
            swinging += (-90 * swing - 3 * swinging + 9 * CGFloat(sin(time * 2.7))) * part
            swing = (swing + swinging * part).clamped(-0.7, 0.7)
        }
    }

    /// The share of the bar that still glows.
    private var glowing: Double { Double(left.filter { $0 > GlowInTheDark.faded }.count) / Double(GlowInTheDark.pieces) }

    /// What the dark shows; the light shows an empty bar.
    private func fill(_ dt: Double) {
        let share = isLit || light > 0.5 ? 0 : glowing
        enjoyed = share >= GlowInTheDark.nearly || (enjoyed > 0 && !isLit) ? enjoyed + dt : 0
        let now = enjoyed > GlowInTheDark.enjoying ? 100 : min(99, (share * 100).rounded())
        if now != filled { filled = now }
    }

    /// From 0 to 1, how brightly a piece of the bar glows. It is seen to go out when it no longer counts.
    private func glow(of piece: Int) -> CGFloat {
        let seconds = left[piece], faded = GlowInTheDark.faded
        let own = ((seconds - faded / 2) / faded).clamped(0, 1) * (0.45 + 0.55 * seconds / lasting)
        return CGFloat(max(own, min(1, enjoyed / GlowInTheDark.enjoying * 1.6)))
    }

    private func mix(_ from: UIColor, _ to: UIColor, _ share: CGFloat) -> UIColor { to.over(from, share) }
    /// A colour of the dark room, and what it is in the lit one.
    private func lit(_ dark: UIColor, _ bright: UIColor) -> UIColor { mix(dark, bright, light) }

    private func lay() {
        let middle = W / 2, y = barY + GlowInTheDark.low, light = self.light
        room.backgroundColor = lit(night, wall)
        number.textColor = lit(mix(night, white, 0.13), paint.ink)
        // It stops at the bar, which takes it all
        let mouth = middle + lamp + sin(tilt) * (GlowInTheDark.mouth - GlowInTheDark.rail), wide = reach * self.wide, spot = self.spot
        beam.draw { path in
            path.move(to: CGPoint(x: mouth - GlowInTheDark.half, y: self.barY + GlowInTheDark.mouth))
            for p in [CGPoint(x: mouth + GlowInTheDark.half, y: self.barY + GlowInTheDark.mouth), CGPoint(x: middle + spot + wide, y: y - GlowInTheDark.thick), CGPoint(x: middle + spot - wide, y: y - GlowInTheDark.thick)] { path.addLine(to: p) }
            path.close()
        }
        beam.shape.fillColor = ray.withAlphaComponent(light).cgColor
        shadow.backgroundColor = mix(wall, night, 0.35).withAlphaComponent(light)
        // Pale and empty, whatever light it holds
        let off = lit(mix(night, white, 0.13), mix(wall, white, 0.16)), on = lit(off, mix(ray, white, 0.5))
        let start = ((spot - wide + reach) / barWidth).clamped(0, 1), end = ((spot + wide + reach) / barWidth).clamped(0, 1)
        plastic.show([off, off, on, on, off, off], [0, start, start, end, end, 1])
        let shown = (1 - light) * (1 - light), glows = left.indices.map { glow(of: $0) * shown }
        for halo in halos {
            halo.view.isHidden = shown == 0
            guard shown > 0 else { continue }
            // As far beyond what glows as above it
            let far = Int((halo.wider / barWidth * CGFloat(glows.count)).rounded())
            halo.view.show(glows.indices.map { piece in
                let around = glows[max(0, piece - far)...min(glows.count - 1, piece + far)]
                return glow.withAlphaComponent(around.reduce(0, +) / CGFloat(around.count) * halo.strength)
            })
        }
        let metal = lit(mix(night, white, 0.24), night)
        track.backgroundColor = lit(mix(night, white, 0.14), mix(wall, night, 0.55))
        for view in [trolley, rod, cord, bead] { view.backgroundColor = metal }
        shade.shape.fillColor = metal.cgColor
        shade.shape.strokeColor = metal.cgColor
        bulb.backgroundColor = lit(mix(night, white, 0.3), white)
        trolley.center.x = middle + lamp
        hanging.center.x = middle + lamp
        hanging.transform = CGAffineTransform(rotationAngle: -tilt)
        chain.transform = CGAffineTransform(rotationAngle: -swing)
        cord.frame.size.height = GlowInTheDark.chainLong + pull * 0.7
        bead.frame.origin.y = GlowInTheDark.chainLong + pull * 0.7 - 1.5
        grip.center.x = middle + lamp
        grip.accessibilityValue = state
        recolour()
    }

    /// What is written on the wall has to be read in the dark too, where the ink may be as dark as the room.
    private func recolour() {
        guard isInkDark else { return }
        let ink = lit(paint.ground, paint.ink), ground = lit(paint.ink, paint.ground)
        func wear(_ view: UIView) {
            if let words = view as? Text {
                words.textColor = words.superview?.backgroundColor == nil ? ink : ground
            } else if let sign = view as? UIImageView {
                if sign.image?.renderingMode != .alwaysTemplate { sign.image = sign.image?.withRenderingMode(.alwaysTemplate) }
                sign.tintColor = ink
            } else if view.backgroundColor != nil {
                view.backgroundColor = ink
            }
            view.subviews.forEach(wear)
        }
        for view in subviews where view === helpSign || view === clues || view is BackSign { wear(view) }
    }

    /// For who hears the screen.
    private var state: String {
        isLit ? String(format: text("scene94_on"), Int(((goal / farthest + 1) * 50).rounded())) : String(format: text("scene94_off"), Int(glowing * 100))
    }

    /// As long as the bar, in colours that follow one another.
    private final class Stripe: UIView {
        override class var layerClass: AnyClass { CAGradientLayer.self }
        /// How much it goes beyond each end of the bar.
        var inset: CGFloat = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) { nil }

        func show(_ colours: [UIColor], _ places: [CGFloat]? = nil) {
            guard let layer = layer as? CAGradientLayer, bounds.width > 0 else { return }
            layer.cornerRadius = bounds.height / 2
            layer.startPoint = CGPoint(x: inset / bounds.width, y: 0.5)
            layer.endPoint = CGPoint(x: 1 - inset / bounds.width, y: 0.5)
            layer.colors = colours.map(\.cgColor)
            layer.locations = places?.map { NSNumber(value: Double($0)) }
        }
    }

    /// The lamp under the finger, or a slider that can be switched for who does not see it.
    private final class Slider: Grip {
        var onStep: ((CGFloat) -> Void)?, onSwitch: (() -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isAccessibilityElement = true
            accessibilityTraits = .adjustable
        }

        required init?(coder: NSCoder) { nil }

        override func accessibilityIncrement() { onStep?(1) }
        override func accessibilityDecrement() { onStep?(-1) }
        override func accessibilityActivate() -> Bool { onSwitch?(); return true }
    }
}
