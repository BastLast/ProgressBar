import CoreText
import UIKit

/// The bar everybody knows, that judges what is typed. Nothing here may lead to a real password: the text is seen,
/// the phone is told neither to fill it in nor to correct it, and it is forgotten with the level.
final class Level49: Level, UITextFieldDelegate {
    private let field = UITextField(), lock = UIView(), shackle = Shape(), box = UIView()
    private var isStrong = false
    private static let wide: CGFloat = 340

    override func build() {
        // A keyboard covers all but the top of an iPhone
        bar.center.y = 146
        number.font = Fonts.heavy(56)
        number.fit().at(W / 2, 34)
        box.sized(Level49.wide + 56, 52)
        add(box, W / 2, 96)
        lock.isUserInteractionEnabled = false
        box.addSubview(lock)
        lock.sized(40, 52).at(20, 26)
        shackle.shape.fillColor = nil
        shackle.shape.strokeColor = paint.ink.cgColor
        shackle.shape.lineWidth = 6
        shackle.draw { path in
            path.move(to: CGPoint(x: 0, y: 8))
            path.addLine(to: CGPoint(x: 0, y: -4))
            path.addArc(withCenter: CGPoint(x: 11, y: -4), radius: 11, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addLine(to: CGPoint(x: 22, y: 8))
        }
        lock.addSubview(shackle)
        shackle.at(9, 18)
        let body = Shape(fill: paint.ink), hole = Shape(stroke: paint.ground, width: 5)
        body.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: 0, y: 20, width: 40, height: 30), cornerRadius: 7)) }
        hole.draw { path in
            path.move(to: CGPoint(x: 20, y: 32))
            path.addLine(to: CGPoint(x: 20, y: 38))
        }
        lock.addSubview(body)
        lock.addSubview(hole)
        dress()
        box.addSubview(field)
        field.sized(Level49.wide, 52).at(56 + Level49.wide / 2, 26)
        after(0.35) { [unowned self] in self.field.becomeFirstResponder() }
    }

    private func dress() {
        field.layer.borderColor = paint.ink.cgColor
        field.layer.borderWidth = 2
        field.layer.cornerRadius = 14
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 10))
        field.leftViewMode = .always
        field.font = Fonts.heavy(24)
        field.textColor = paint.ink
        field.tintColor = paint.fill
        // Anything will do: this is not asking for a secret
        field.attributedPlaceholder = NSAttributedString(string: "abc", attributes: [.foregroundColor: paint.line])
        field.textContentType = UITextContentType(rawValue: "")
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.spellCheckingType = .no
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.smartInsertDeleteType = .no
        if #available(iOS 17, *) { field.inlinePredictionType = .no }
        field.inputAssistantItem.leadingBarButtonGroups = []
        field.inputAssistantItem.trailingBarButtonGroups = []
        field.accessibilityLabel = text("frame")
        field.named("field")
        field.delegate = self
        field.addTarget(self, action: #selector(changed), for: .editingChanged)
    }

    /// Length only counts up to three times what differs: a long sentence is strong, the same key again is not.
    private func strength(_ typed: String) -> Double {
        let different = Set(typed).count
        let kinds = Set(typed.map { $0.isLetter ? 0 : $0.isNumber ? 1 : $0.isPunctuation || $0.isSymbol || $0.isWhitespace ? 2 : 3 }).count
        return Double(different * 3 + min(typed.count, different * 3) * 2 + kinds * 15)
    }

    @objc private func changed() {
        guard !isStrong else { return }
        let typed = field.text ?? "", new = strength(typed)
        if new < 100 {
            if typed.count > 5 && new < 60 && new < filled + 3 { shake(lock) }
            filled = new
            return
        }
        isStrong = true
        bar.set(100)
        endEditing(true)
        tap(.medium)
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0) {
            self.shackle.transform = CGAffineTransform(translationX: 0, y: -6).rotated(by: -0.5)
        }
        lock.hop(8)
        after(0.4) { [unowned self] in self.filled = 100 }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool { if !isStrong { shake(lock) }; return false }

    override func down(_ p: CGPoint) { if !isStrong { field.becomeFirstResponder() } }

    /// The clue takes the right of the screen: what is typed stays beside it.
    override func help() {
        super.help()
        let right = barLeft + barWidth - 232 - 14
        UIView.animate(withDuration: 0.25) { self.box.center.x = min(self.W / 2, right - self.box.bounds.width / 2) }
    }

    override func ask(_ words: String, field: UITextField? = nil, atTop: Bool = false, _ keys: [Key]) {
        endEditing(true)
        super.ask(words, field: field, atTop: atTop, keys)
    }

    override func closed() {
        field.text = nil
        super.closed()
    }
}

/// The level is there, full, but the nose is on it.
final class Level55: Level {
    private let world = UIView()
    private var zoomed: CGFloat = 1, goal: CGFloat = 1, from: CGFloat = 1
    private var isPinching = false, lastTap = -1.0
    private var start: CGPoint?, slide = CGPoint.zero
    private static let fall = (from: 0.9, to: 1.4)

    /// So close that only the feet of the digits and the edge of the bar are seen.
    private var near: CGFloat { H / (barY / 2 - 24) }
    private var hasFallen: Bool { time >= Level55.fall.to }

    override func build() {
        world.frame = bounds
        world.isUserInteractionEnabled = false
        addSubview(world)
        world.addSubview(number)
        world.addSubview(bar)
        bar.set(100, animated: false)
        // Drawn finely enough to be looked at from there
        number.contentScaleFactor *= 3
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinched)))
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
        switch pinch.state {
        case .began where hasFallen && question == nil:
            isPinching = true
            start = nil
            from = zoomed
        case .changed:
            guard isPinching, question == nil else { return }
            // A hand cannot close to a seventh of its opening
            goal = (from * pow(pinch.scale, 1.4)).clamped(1, near * 1.7)
            zoomed = goal
        default:
            guard isPinching else { return }
            isPinching = false
            if goal > near * 1.1 { shake(world) }
        }
    }

    override func down(_ p: CGPoint) {
        guard hasFallen else { return }
        start = p
        if time - lastTap < 0.35 {
            lastTap = -1
            goal = max(1, goal * 0.5)
            tap(.medium)
        } else {
            lastTap = time
            zoomed *= 1.05
        }
    }

    override func move(_ p: CGPoint) {
        guard let start, !isPinching else { return }
        slide = CGPoint(x: (p.x - start.x).clamped(-160, 160) * 0.5, y: (p.y - start.y).clamped(-160, 160) * 0.5)
    }

    override func up(_ p: CGPoint) { start = nil }

    override func tick(_ dt: Double) {
        if !hasFallen {
            let share = CGFloat(((time - Level55.fall.from) / (Level55.fall.to - Level55.fall.from)).clamped(0, 1))
            goal = 1 + (near - 1) * share * share
            zoomed = goal
        } else if !isPinching {
            if goal > near { goal = near }
            if goal < 1.35 { goal = 1 }
            zoomed += (goal - zoomed) * CGFloat(min(1, dt * 11))
            if zoomed < 1.02 { zoomed = 1 }
        }
        if start == nil { let left = CGFloat(max(0, 1 - dt * 10)); slide = CGPoint(x: slide.x * left, y: slide.y * left) }
        // It breathes backwards, as someone who would like to step away
        let breath = hasFallen ? 1 - 0.05 * min(1, (zoomed - 1) / 4) * CGFloat(max(0, sin((time - Level55.fall.to) * 2))) : 1
        look(zoomed * breath)
        if hasFallen && zoomed <= 1 { look(1); filled = 100 }
    }

    /// Enlarged around a point chosen so that the top of what is seen is just above the feet of the digits.
    private func look(_ scale: CGFloat) {
        let y = (barY / 2 + 26) * near / (near - 1) - H / 2, away = scale > 1 ? slide : .zero
        world.transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: away.x, ty: (1 - scale) * y + away.y)
    }
}

final class Level56: Level {
    private struct Corn { let view: UIView, front: Shape; var x: CGFloat, y: CGFloat, across: CGFloat, speed: CGFloat; let rest: CGFloat }
    private static let grains = 26
    private var corns: [Corn] = [], seeds: [Shape] = []
    private let flames = Shape(), heap = UIView()
    private var isHeld = false, isBurnt = false, isServed = false
    private var heat = 0.0, pause = 0.0, quiet = 0.0
    /// Nothing is left to burst.
    var isQuiet: Bool { corns.count >= Level56.grains }
    private var top: CGFloat { below + 4 }

    override func build() {
        let x = W / 2, pan = Shape(fill: paint.track, stroke: paint.mid, width: 5), handle = Shape(stroke: paint.mid, width: 13)
        handle.draw { path in
            path.move(to: CGPoint(x: x + 122, y: self.top + 14))
            path.addLine(to: CGPoint(x: x + 262, y: self.top + 6))
        }
        pan.draw { path in
            path.move(to: CGPoint(x: x - 124, y: self.top))
            path.addLine(to: CGPoint(x: x + 124, y: self.top))
            path.addLine(to: CGPoint(x: x + 102, y: self.top + 56))
            path.addLine(to: CGPoint(x: x - 102, y: self.top + 56))
            path.close()
        }
        flames.shape.fillColor = paint.fill.cgColor
        addSubview(flames)
        addSubview(handle)
        addSubview(pan)
        for index in 0..<9 {
            let seed = Shape(fill: paint.fill)
            seed.draw { path in
                path.move(to: CGPoint(x: 0, y: -8))
                path.addQuadCurve(to: CGPoint(x: 0, y: 6), controlPoint: CGPoint(x: 12, y: 6))
                path.addQuadCurve(to: CGPoint(x: 0, y: -8), controlPoint: CGPoint(x: -12, y: 6))
            }
            seeds.append(add(seed, x + CGFloat(index - 4) * 21, top + 43))
        }
        heap.isUserInteractionEnabled = false
        add(heap.sized(W, H), W / 2, H / 2)
    }

    override func down(_ p: CGPoint) { if !isBurnt && !isServed { isHeld = true } }
    override func up(_ p: CGPoint) { isHeld = false }

    override func tick(_ dt: Double) {
        heat = (heat + (isHeld ? dt * 0.5 : -dt * (isServed ? 3 : 0.35))).clamped(0, 1.4)
        burn()
        if heat > 0.55 && !isQuiet && !isBurnt {
            pause -= dt
            if pause <= 0 { burst() }
        }
        if isQuiet && !isBurnt && !isServed {
            if isHeld { quiet += dt } else { serve() }
            if quiet > 1.7 { blacken() }
        }
        for index in corns.indices {
            var corn = corns[index]
            corn.speed += 900 * CGFloat(dt)
            corn.y += corn.speed * CGFloat(dt)
            corn.x = (corn.x + corn.across * CGFloat(dt)).clamped(W / 2 - 98, W / 2 + 98)
            if corn.y > corn.rest && corn.speed > 0 { corn.y = corn.rest; corn.speed = 0; corn.across = 0 }
            corn.view.center = CGPoint(x: corn.x, y: corn.y)
            corns[index] = corn
        }
        for (index, seed) in seeds.enumerated() {
            seed.transform = heat > 0.2 ? .init(translationX: 0, y: CGFloat(abs(sin(time * 21 + Double(index) * 2)) * -5 * min(1, heat))) : .identity
        }
    }

    /// The fire; with nobody touching, a pilot light blinks where it would be.
    private func burn() {
        let strength = CGFloat(max(min(1, heat), 0.32 + 0.1 * sin(time * 4))), base = top + 94
        flames.draw { path in
            for index in 0..<4 {
                let x = self.W / 2 + CGFloat(index * 2 - 3) * 24, wide = 5 + 8 * strength
                let high = 28 * strength + CGFloat(sin(self.time * 11 + Double(index))) * 5 * strength
                path.move(to: CGPoint(x: x, y: base))
                path.addCurve(to: CGPoint(x: x, y: base - high), controlPoint1: CGPoint(x: x - wide * 1.5, y: base), controlPoint2: CGPoint(x: x - wide * 0.4, y: base - high * 0.5))
                path.addCurve(to: CGPoint(x: x, y: base), controlPoint1: CGPoint(x: x + wide * 0.4, y: base - high * 0.5), controlPoint2: CGPoint(x: x + wide * 1.5, y: base))
            }
        }
    }

    /// First one, then all of them, then one here and there.
    private func burst() {
        let done = Double(corns.count) / Double(Level56.grains)
        pause = 0.42 - 0.36 * sin(.pi * min(1, done * 1.05))
        let view = UIView(), back = Shape(fill: paint.ground), front = Shape(fill: paint.ink), puffs = [(-6, -2), (5, -6), (7, 4), (-3, 6)] as [(CGFloat, CGFloat)]
        for (shape, radius) in [(back, 9.5), (front, 7.5)] as [(Shape, CGFloat)] {
            for (x, y) in puffs {
                let puff = Shape(fill: UIColor(cgColor: shape.shape.fillColor!))
                puff.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))) }
                shape.addSubview(puff)
            }
            view.addSubview(shape)
        }
        view.transform = CGAffineTransform(rotationAngle: .random(in: 0...6))
        heap.addSubview(view)
        let rest = top + .random(in: 2...38) - CGFloat(corns.count / 9) * 15
        corns.append(Corn(view: view, front: front, x: W / 2 + .random(in: -88...88), y: top + 20, across: .random(in: -60...60), speed: .random(in: -350 ... -240), rest: rest))
        view.center = CGPoint(x: corns.last!.x, y: corns.last!.y)
        seeds[min(8, corns.count * 9 / Level56.grains)].isHidden = true
        if isQuiet { seeds.forEach { $0.isHidden = true } }
        filled = Double(corns.count) / Double(Level56.grains) * 96
        Sounds.shared.play(.click, degree: corns.count % 4)
        tap(.light)
    }

    /// The fire goes out at the right moment: all of it jumps in the pan.
    private func serve() {
        isServed = true
        tap(.medium)
        for index in corns.indices { corns[index].speed = .random(in: -260 ... -150) }
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    private func blacken() {
        isBurnt = true
        isHeld = false
        for corn in corns {
            corn.front.subviews.forEach { ($0 as? Shape)?.shape.fillColor = paint.line.cgColor }
            corn.view.transform = corn.view.transform.scaledBy(x: 0.75, y: 0.75)
        }
        for index in 0..<5 {
            let smoke = Shape(stroke: paint.mid, width: 4), size = CGFloat(12 + index * 3)
            smoke.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -size, y: -size, width: size * 2, height: size * 2))) }
            heap.addSubview(smoke.at(W / 2 + CGFloat(index - 2) * 38, top - 24))
            UIView.animate(withDuration: 1, delay: Double(index % 3) * 0.08, options: .curveEaseOut) {
                smoke.center.y -= 90
                smoke.transform = .init(scaleX: 1.6, y: 1.6)
                smoke.alpha = 0
            }
        }
        fail()
        // The pan is still hot: less to wait the second time
        after(1.1) { [unowned self] in
            self.heap.subviews.forEach { $0.removeFromSuperview() }
            self.corns = []
            self.seeds.forEach { $0.isHidden = false }
            self.heat = 0.5
            self.quiet = 0
            self.pause = 0
            self.isBurnt = false
        }
    }
}

final class Level67: Level {
    private static let half: CGFloat = 280, high: CGFloat = 45
    private let plaster = UIView(), body = Shape(), pad = Shape(), holes = Shape(), flap = Shape(), grip = Grip()
    /// How much has come off, and how far the hand has pulled.
    private var peeled: CGFloat = 14, pull: CGFloat = 0
    private var trail: [(pull: CGFloat, time: Double)] = []
    private var from = CGPoint.zero, isOff = false, isHurt = false, isRefused = false
    /// How fast is fast enough, less and less after each miss.
    private var needed: CGFloat = 900

    override func build() {
        let y = (H * 0.55).rounded()
        bar.sized(barWidth, 34).center.y = y
        bar.set(100, animated: false)
        plaster.isUserInteractionEnabled = false
        add(plaster, W / 2, y)
        for (part, color) in [(body, paint.pale), (pad, paint.mid), (holes, paint.ground), (flap, paint.ink)] {
            part.shape.fillColor = color.cgColor
            plaster.addSubview(part)
        }
        for part in [body, flap] {
            part.shape.strokeColor = paint.ground.cgColor
            part.shape.lineWidth = 4
        }
        grip.sized(150, 150).named("corner")
        add(grip, W / 2 + Level67.half - 25, y)
        grip.onStart = { [unowned self] in
            self.from = $0
            self.isRefused = false
            self.trail = [(0, self.time)]
        }
        grip.onMove = { [unowned self] _, finger in self.pulled(to: finger) }
        grip.onEnd = { [unowned self] _, _, moved in
            guard !self.isOff else { return }
            if !moved { self.peeled = 50 }
            if self.pull > 30 { self.isHurt = true; self.needed = max(350, self.needed * 0.8) }
            self.pull = 0
        }
        lay()
    }

    private func pulled(to finger: CGPoint) {
        guard !isOff else { return }
        // Upwards or downwards will do as well, but it cannot go where it is not stuck
        pull = hypot(max(0, from.x - finger.x), finger.y - from.y)
        if finger.x - from.x > 40 && pull < 40 && !isRefused { isRefused = true; plaster.shakeSideways(6) }
        trail = trail.filter { time - $0.time < 0.12 } + [(pull, time)]
        let first = trail[0], speed = (pull - first.pull) / CGFloat(max(1.0 / 60, time - first.time))
        peeled = max(34, min(pull / 2, Level67.half * 0.6))
        if pull > 130 && speed > needed { tear() }
    }

    private func tear() {
        isOff = true
        pull = 0
        grip.isUserInteractionEnabled = false
        Sounds.shared.play(.peel)
        tap(.heavy)
        number.hop(16, 0.4)
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    /// Anywhere else it holds: only its end shows that it can come off.
    override func down(_ p: CGPoint) { if !isOff && abs(p.y - plaster.center.y) < 70 { peeled = max(peeled, 60) } }

    override func tick(_ dt: Double) {
        if isOff {
            peeled = min(Level67.half * 2, peeled + CGFloat(dt) * 4200)
            if peeled >= Level67.half * 1.6 {
                plaster.center = plaster.center + CGPoint(x: CGFloat(dt) * -2600, y: CGFloat(dt) * -500)
                plaster.transform = plaster.transform.rotated(by: CGFloat(dt) * 1.4)
            }
        } else if !grip.isHeld {
            let rest = 16 + CGFloat(max(0, sin(time * 2.4))) * 14
            peeled = peeled > rest + 4 ? max(rest, peeled - CGFloat(dt) * 700) : rest
            if isHurt && peeled <= rest { isHurt = false; shake(number) }
        } else if pull < 1 {
            peeled = 34
        }
        lay()
    }

    /// Its end is folded back over the rest of it, and stretches when the glue no longer gives way.
    private func lay() {
        let half = Level67.half, high = Level67.high, fold = half - peeled
        let long = max(peeled, min(pull - peeled, peeled * 1.6)), thin = high * (1 - 0.35 * (long / max(1, peeled) - 1))
        body.shape.path = UIBezierPath(roundedRect: CGRect(x: -half, y: -high, width: max(0, fold + half), height: high * 2), byRoundingCorners: [.topLeft, .bottomLeft], cornerRadii: CGSize(width: 26, height: 26)).cgPath
        pad.shape.path = fold > -90 ? CGPath(rect: CGRect(x: -90, y: -high + 8, width: min(90, fold) + 90, height: high * 2 - 16), transform: nil) : nil
        holes.draw { path in
            for x in [120, 150, 180, 210, 240] as [CGFloat] {
                for spot in [CGPoint(x: -x, y: -18), CGPoint(x: -x, y: 18), CGPoint(x: x, y: -18), CGPoint(x: x, y: 18)] where spot.x < fold - 6 {
                    path.append(UIBezierPath(ovalIn: CGRect(x: spot.x - 4, y: spot.y - 4, width: 8, height: 8)))
                }
            }
        }
        flap.shape.path = UIBezierPath(roundedRect: CGRect(x: fold - long, y: -thin, width: long, height: thin * 2), byRoundingCorners: [.topLeft, .bottomLeft], cornerRadii: CGSize(width: min(26, long), height: 26)).cgPath
    }
}

/// A bubble of plastic: domed until it is popped, then a flat dashed ring.
private final class Bubble: UIView {
    private let skin: Shape, shine: Shape, paint: Paint, radius: CGFloat
    private(set) var isFlat = false
    var onPop: (() -> Void)?

    init(_ paint: Paint, radius: CGFloat) {
        self.paint = paint
        self.radius = radius
        skin = Shape(fill: paint.fill.over(paint.ground, 0.22), stroke: paint.fill, width: 3)
        shine = Shape(stroke: paint.fill, width: radius * 0.16)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        sized(radius * 2, radius * 2)
        skin.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))) }
        shine.draw { $0.addArc(withCenter: .zero, radius: radius * 0.62, startAngle: .pi * 1.05, endAngle: .pi * 1.45, clockwise: true) }
        for part in [skin, shine] {
            addSubview(part)
            part.at(radius, radius)
        }
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "○"
    }

    required init?(coder: NSCoder) { nil }

    override func accessibilityActivate() -> Bool { onPop?(); return true }

    func pop() {
        isFlat = true
        accessibilityLabel = "–"
        shine.isHidden = true
        skin.shape.fillColor = nil
        skin.shape.strokeColor = paint.line.cgColor
        skin.shape.lineDashPattern = [5, 6]
        skin.transform = .init(scaleX: 0.84, y: 0.84)
        skin.beat(1.12, 0.16)
        let burst = Shape(stroke: paint.fill, width: 3), radius = radius
        burst.draw { path in
            for turn in 0..<8 {
                let angle = CGFloat(turn) * .pi / 4
                path.move(to: CGPoint(x: cos(angle) * radius * 0.8, y: sin(angle) * radius * 0.8))
                path.addLine(to: CGPoint(x: cos(angle) * radius, y: sin(angle) * radius))
            }
        }
        addSubview(burst)
        burst.at(radius, radius)
        UIView.animate(withDuration: 0.24, delay: 0, options: .curveEaseOut, animations: {
            burst.transform = .init(scaleX: 1.45, y: 1.45)
            burst.alpha = 0
        }, completion: { _ in burst.removeFromSuperview() })
    }
}

final class Level68: Level {
    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.click, degree: degree) }

    private var bubbles: [Bubble] = []
    private var last: Bubble!
    private var left = 19, since = 0.0

    override func build() {
        let apart = min(70, (W - 96 - 56) / 9), sheet = UIView().sized(apart * 10 + 8, 146)
        sheet.isUserInteractionEnabled = false
        sheet.backgroundColor = paint.track
        sheet.layer.cornerRadius = 16
        add(sheet, W / 2, below)
        for index in 0..<19 {
            let bubble = Bubble(paint, radius: 28).named("bubble\(index)")
            let column = index < 10 ? CGFloat(index) - 4.5 : CGFloat(index) - 14
            add(bubble, W / 2 + column * apart, below + (index < 10 ? -33 : 33))
            bubble.onPop = { [unowned self, unowned bubble] in self.press(bubble) }
            bubbles.append(bubble)
        }
        let loop = loopOfTheNumber()
        last = Bubble(paint, radius: loop.radius).named("loop")
        last.alpha = 0
        last.isAccessibilityElement = false
        last.onPop = { [unowned self] in self.finish() }
        add(last, loop.centre.x, loop.centre.y)
    }

    /// The largest hole in the digits, as the font draws it: that of a 0, a 6, an 8 or a 9.
    private func loopOfTheNumber() -> (centre: CGPoint, radius: CGFloat) {
        let font = number.font! as CTFont, kern: CGFloat = -4
        var x: CGFloat = 0, best: CGRect?
        for digit in String(place) {
            var letter = Array(String(digit).utf16), glyph = [CGGlyph](repeating: 0, count: letter.count), advance = CGSize.zero
            CTFontGetGlyphsForCharacters(font, &letter, &glyph, 1)
            CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, &advance, 1)
            if "0689".contains(digit), let path = CTFontCreatePathForGlyph(font, glyph[0], nil) {
                let outside = path.boundingBox.insetBy(dx: 2, dy: 2)
                for hole in outlines(path) where outside.contains(hole) && hole.width * hole.height > (best.map { $0.width * $0.height } ?? 0) {
                    best = hole.offsetBy(dx: x, dy: 0)
                }
            }
            x += advance.width + kern
        }
        guard let best else { return (number.center, 16) }
        let start = number.center.x - (x - kern) / 2
        let base = number.center.y - number.font.lineHeight / 2 + number.font.ascender
        return (CGPoint(x: start + best.midX, y: base - best.midY), max(15, max(best.width, best.height) / 2 + 3))
    }

    private func outlines(_ path: CGPath) -> [CGRect] {
        var all: [CGRect] = [], one = CGMutablePath()
        path.applyWithBlock { element in
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint: one = CGMutablePath(); one.move(to: points[0])
            case .addLineToPoint: one.addLine(to: points[0])
            case .addQuadCurveToPoint: one.addQuadCurve(to: points[1], control: points[0])
            case .addCurveToPoint: one.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .closeSubpath: all.append(one.boundingBoxOfPath)
            @unknown default: break
            }
        }
        return all
    }

    /// Any finger pops, several at once, and one that slides too.
    override func touched(_ p: CGPoint) {
        if let bubble = bubble(at: p) { press(bubble) } else if p.distance(to: last.center) < 46 && left == 0 { finish() } else if number.frame.contains(p) { number.beat(1.06) }
    }

    override func move(_ p: CGPoint) { if let bubble = bubble(at: p), !bubble.isFlat { press(bubble) } }

    private func bubble(at p: CGPoint) -> Bubble? {
        bubbles.min { $0.center.distance(to: p) < $1.center.distance(to: p) }.flatMap { $0.center.distance(to: p) < 37 ? $0 : nil }
    }

    private func press(_ bubble: Bubble) {
        guard !isWon else { return }
        if bubble.isFlat {
            bubble.beat(0.9, 0.18)
            return
        }
        bubble.pop()
        tap(.light)
        left -= 1
        since = time
        if left == 0 { last.isAccessibilityElement = true }
        filled = Double(19 - left) * 5
    }

    private func finish() {
        guard left == 0, !last.isFlat else { return }
        last.alpha = 1
        last.transform = .identity
        last.pop()
        filled = 100
    }

    /// The last one grows in the number, more and more plainly.
    override func tick(_ dt: Double) {
        guard left == 0 else { return }
        let wait = time - since
        last.alpha = CGFloat((0.3 + wait / 5).clamped(0, 1))
        let size = 1 + CGFloat(max(0, sin(wait * 4.5))) * (wait > 5 ? 0.35 : 0.15)
        last.transform = .init(scaleX: size, y: size)
    }
}

/// The bar is the piece that the bricks were waiting for.
final class Level70: Level {
    private enum State { case hovering, falling, down }
    private static let gap = 7
    /// Seconds the full rows light up, then between two rows, between two bricks, and in the air.
    private static let flash = 0.22, betweenRows = 0.17, betweenBricks = 0.012, flight = 0.28
    private let piece = Grip(), landing = Shape()
    /// By rows from the top. Those of the empty column only show once the piece is there.
    private var bricks: [[UIView]] = []
    private var side: CGFloat = 32, state = State.hovering, isUp = false
    private var x: CGFloat = 0, y: CGFloat = 0, goal = CGPoint.zero, start = CGPoint.zero
    private var angle: CGFloat = 0, spin: CGFloat = 0, squash: CGFloat = 0, spring: CGFloat = 0, speed: CGFloat = 0
    private var cleared: Double?, rows = 0

    private var left: CGFloat { W / 2 - side * 5 }
    private var ground: CGFloat { barY + side * 5.56 }
    private var top: CGFloat { ground - side * 4 }
    private var above: CGFloat { barY - side * 1.375 }
    /// The middle of the empty column.
    var well: CGFloat { left + (CGFloat(Level70.gap) + 0.5) * side }
    /// Where the piece would stop if it was let go.
    private var rest: CGFloat { isUp ? (goal.x == well ? ground : top) - side * 2 : top - side / 2 }

    override func build() {
        side = (H * 0.08).clamped(32, 42)
        number.at(barLeft + number.bounds.width / 2, barY / 2 + 2)
        // The piece is the bar: that of every level only comes back to be filled
        bar.alpha = 0
        let walls = Shape(stroke: paint.ink.over(paint.ground, 0.45), width: 4)
        walls.draw { path in
            path.move(to: CGPoint(x: self.left - 5, y: self.top - 34))
            path.addLine(to: CGPoint(x: self.left - 5, y: self.ground + 5))
            path.addLine(to: CGPoint(x: self.left + self.side * 10 + 5, y: self.ground + 5))
            path.addLine(to: CGPoint(x: self.left + self.side * 10 + 5, y: self.top - 34))
        }
        addSubview(walls)
        bricks = (0..<4).map { row in
            (0..<10).map { column in
                let brick = UIView().sized(side - 3, side - 3), home = home(row, column)
                brick.isUserInteractionEnabled = false
                brick.isHidden = column == Level70.gap
                brick.backgroundColor = paint.ink.over(paint.ground, 0.38)
                brick.layer.cornerRadius = 5
                return add(brick, home.x, home.y)
            }
        }
        landing.shape.fillColor = nil
        landing.shape.strokeColor = paint.ink.over(paint.ground, 0.8).cgColor
        landing.shape.lineWidth = 2.5
        landing.shape.lineDashPattern = [7, 7]
        add(landing, 0, 0)
        piece.sized(side * 4 + 24, 68).named("piece")
        piece.isAccessibilityElement = true
        piece.accessibilityValue = bar.accessibilityValue
        // Edged with the ground, to stand out from the bricks where both have one colour
        for (color, edge) in [(paint.ground, 1.5), (paint.fill, -1.5)] as [(UIColor, CGFloat)] {
            let block = UIView().sized(side * 4 + edge * 2, side + edge * 2)
            block.backgroundColor = color
            block.layer.cornerRadius = block.bounds.height / 2
            block.isUserInteractionEnabled = false
            piece.addSubview(block)
            block.at(piece.bounds.midX, piece.bounds.midY)
        }
        goal = CGPoint(x: column(W / 2), y: above)
        x = goal.x
        y = goal.y
        add(piece, x, y)
        piece.onStart = { [unowned self] _ in self.start = self.goal }
        piece.onMove = { [unowned self] centre, _ in self.carry(to: centre) }
        piece.onEnd = { [unowned self] centre, _, moved in
            guard self.state == .hovering else { return }
            // A finger that trembles still only touches
            if !moved || centre.distance(to: self.start) < 12 { self.turn() } else { self.drop() }
        }
    }

    private func home(_ row: Int, _ column: Int) -> CGPoint { CGPoint(x: left + (CGFloat(column) + 0.5) * side, y: top + (CGFloat(row) + 0.5) * side) }

    /// The middle of the columns that the piece would take there.
    private func column(_ x: CGFloat) -> CGFloat {
        let half: CGFloat = isUp ? 0.5 : 2
        return left + (((x - left) / side - half).rounded().clamped(0, isUp ? 9 : 6) + half) * side
    }

    private func turn() {
        isUp.toggle()
        // Between two columns, always the one on the right
        goal = CGPoint(x: column(goal.x + 1), y: above)
        Sounds.shared.play(.press)
        tap(.medium)
    }

    private func carry(to centre: CGPoint) {
        guard state == .hovering else { return }
        // Once in the column it stays there, until it is lifted out
        let isIn = isUp && goal.x == well && goal.y > above + 20
        let new = isIn ? well : column(centre.x), deepest = isUp && new == well ? ground - side * 2 : isUp ? above + 12 : top - side / 2
        if new != goal.x { tap(.light) }
        goal = CGPoint(x: new, y: centre.y.clamped(above - 20, deepest))
    }

    private func drop() {
        state = .falling
        x = goal.x
        angle = isUp ? -.pi / 2 : 0
        spin = 0
        speed = 300
    }

    override func down(_ p: CGPoint) { if state == .hovering { spin -= 4 } }

    override func tick(_ dt: Double) {
        if let cleared { clear(time - cleared); return }
        for _ in 0..<3 {
            let step = CGFloat(dt / 3)
            switch state {
            case .hovering:
                x += (goal.x - x) * min(1, step * 32)
                y += (goal.y - y) * min(1, step * 26)
                spin += ((isUp ? -.pi / 2 : 0) - angle) * 620 * step - spin * 28 * step
                angle += spin * step
            case .falling:
                speed += 5200 * step
                y += speed * step
                if y >= rest { y = rest; land() }
            case .down: break
            }
            spring += -squash * 1100 * step - spring * 24 * step
            squash += spring * step
        }
        // Lying, it lifts one end now and then, as if to stand up
        let lift = state == .hovering && !isUp && !piece.isHeld ? pow(CGFloat(max(0, sin(time * 1.7))), 6) * -0.22 : 0
        let bob = state == .hovering && !piece.isHeld ? CGFloat(sin(time * 2.6)) * 3 : 0
        piece.center = CGPoint(x: x, y: y + bob + squash * side * (isUp ? 2 : 0.5))
        piece.transform = CGAffineTransform(rotationAngle: angle + lift).concatenating(.init(scaleX: 1 + squash * 0.5, y: 1 - squash))
        showLanding()
    }

    private func showLanding() {
        landing.isHidden = !piece.isHeld || state != .hovering
        guard !landing.isHidden else { return }
        let half = CGSize(width: side * (isUp ? 0.5 : 2) - 3, height: side * (isUp ? 2 : 0.5) - 3)
        landing.shape.lineDashPhase = -CGFloat(time * 20)
        landing.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: self.goal.x - half.width, y: self.rest - half.height, width: half.width * 2, height: half.height * 2), cornerRadius: 8)) }
    }

    private func land() {
        state = .down
        Sounds.shared.play(.knock)
        guard isUp && x == well else {
            spring = 6
            shake(piece)
            after(0.5) { [unowned self] in
                self.goal = CGPoint(x: self.column(self.x), y: self.above)
                self.state = .hovering
            }
            return
        }
        tap(.heavy)
        cleared = time
        // It breaks into the bricks that were missing
        piece.isHidden = true
        landing.isHidden = true
        for brick in bricks.joined() { brick.isHidden = false; brick.backgroundColor = paint.fill }
        UIView.animate(withDuration: 0.2) { self.bar.alpha = 1 }
    }

    /// The full rows light up together, then leave for the bar from the top, the nearest to its start first.
    private func clear(_ since: Double) {
        let swell = 1 + 0.14 * CGFloat(sin(min(1, since / Level70.flash) * .pi))
        for (row, line) in bricks.enumerated() {
            for (column, brick) in line.enumerated() {
                let begun = Level70.flash + Double(row) * Level70.betweenRows + Double(column) * Level70.betweenBricks
                let share = CGFloat(max(0, (since - begun) / Level70.flight)), way = share * share, from = home(row, column)
                let end = barLeft + barWidth * (CGFloat(row) + (CGFloat(column) + 0.5) / 10) / 4
                brick.isHidden = share >= 1
                brick.center = CGPoint(x: from.x + (end - from.x) * way, y: from.y + (barY - from.y) * way)
                brick.transform = CGAffineTransform(scaleX: swell, y: swell).scaledBy(x: 1 - way * 0.55, y: 1 - way * 0.55)
            }
        }
        let arrived = bricks.filter { $0.allSatisfy(\.isHidden) }.count
        guard arrived > rows else { return }
        rows = arrived
        tap(.medium)
        number.beat(1.08, 0.14)
        filled = Double(rows) * 25
    }
}

/// The end of the game, as `TheEnd` draws it. But one bar is not full: that of this very level.
final class Level75: Level {
    override var patience: Double { 10 }

    private let field = UIView()
    private var bars: [Bar] = []
    private var began = 0.0, isFound = false
    private var stuck: Int { place - 1 }
    private static let columns = 10, wide: CGFloat = 56, high: CGFloat = 11, stop = 55.0, pace = 0.02

    override var overflow: CGRect { field.convert(bars[stuck].frame, to: self) }

    override func build() {
        Sounds.shared.play(.achievement)
        bar.isHidden = true
        number.font = Fonts.heavy(22)
        number.set(String(place))
        number.fit().at(66, H - 34)
        let columns = Level75.columns, rows = (Levels.order.count + columns - 1) / columns
        let words = Text(text("the_end"), Fonts.heavy(24), paint.ink).fit(W - 110)
        field.isUserInteractionEnabled = false
        field.sized(CGFloat(columns) * Level75.wide, CGFloat(rows) * Level75.high)
        let all = field.bounds.height + 14 + words.bounds.height + 20 + 64 + 22 + 54, top = (H - all) / 2
        add(field, W / 2, top + field.bounds.height / 2)
        for index in Levels.order.indices {
            let small = Bar(game.progress.look.paint(index + 1)).sized(Level75.wide - 8, 6)
            if game.progress.look == .full { small.backgroundColor = paint.track }
            field.addSubview(small)
            small.at((CGFloat(index % columns) + 0.5) * Level75.wide, (CGFloat(index / columns) + 0.5) * Level75.high)
            small.layoutIfNeeded()
            bars.append(small)
        }
        bars[stuck].named("stuck")
        var y = top + field.bounds.height + 14
        add(words, W / 2, y + words.bounds.height / 2)
        y += words.bounds.height + 20
        // Playing again leads here again
        row([key(text("play_again"), "again") { [unowned self] in self.pour() }], gap: 28, y: y + 32)
        _ = cards(y: y + 64 + 22 + 27)
        pour()
    }

    /// The clue takes the right of the screen: the bars leave it to it.
    override func help() {
        super.help()
        guard rank == 1 else { return }
        let left = field.frame.minX
        UIView.animate(withDuration: 0.3) {
            self.field.transform = .init(scaleX: 0.66, y: 1)
            self.field.center.x = left + self.field.frame.width / 2
        }
    }

    private func pour() {
        guard !isFound else { return }
        began = time
        for (index, small) in bars.enumerated() {
            small.set(0, animated: false)
            small.fill(for: 0.35, delay: Double(index) * Level75.pace, to: index == stuck ? Level75.stop : 100)
        }
    }

    /// The bars are far smaller than a finger: near the right one is enough.
    override func down(_ p: CGPoint) {
        guard !isFound else { return }
        let at = convert(p, to: field), aim = bars[stuck]
        if abs(at.x - aim.center.x) < 42 && abs(at.y - aim.center.y) < 27 && time - began > Double(stuck) * Level75.pace + 0.35 {
            isFound = true
            aim.layer.removeAllAnimations()
            aim.set(100)
            aim.beat(1.5, 0.35)
            tap(.medium)
            after(0.4) { [unowned self] in self.filled = 100 }
        } else if field.bounds.insetBy(dx: -16, dy: -16).contains(at),
                  let near = bars.filter({ $0 !== aim }).min(by: { $0.center.distance(to: at) < $1.center.distance(to: at) }) {
            near.hop(7, 0.3)
            tap(.light)
        }
    }

    /// Now and then it tries again, and falls back.
    override func tick(_ dt: Double) {
        let since = time - began - Double(bars.count) * Level75.pace - 0.4
        if since > 0 && !isFound { bars[stuck].set(Level75.stop + 12 * pow(max(0, sin(since * 3)), 3)) }
    }
}

/// The third padlock with a code has none: it was never locked, and its shackle comes when pulled. It looks closed,
/// but each digit turned makes the shackle jump, as only a loose one would.
final class Level76: Level {
    /// From the middle of the shackle to each of its legs.
    private static let leg: CGFloat = 58
    private let shackle = Shape(), grip = Grip(), lock = UIView()
    private var values = [0, 0, 0, 0]
    /// How far the finger holds the shackle up, from 0 to 1, and where it took it.
    private var pulled: CGFloat = 0, from: CGFloat = 0
    /// How high the shackle is, and how fast it goes up: let go, it falls.
    private var lift: CGFloat = 0, speed: CGFloat = 0
    private var turns = 0, open: CGFloat = 0, isOpen = false
    /// The first jump, then the limit of the next ones, a point higher each time.
    private static let lowest: CGFloat = 7, highest: CGFloat = 14, gravity: CGFloat = 460
    /// How high the shackle is once out.
    private static let out: CGFloat = 26

    override func build() {
        // Higher than usual, for a padlock this large
        bar.center.y = (H * 0.26).rounded()
        number.font = Fonts.heavy(64)
        number.fit().at(W / 2, bar.center.y / 2 + 4)
        let leg = Level76.leg, middle = bar.center.y + 186 + (H - 400) * 0.35, top = middle - 49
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
        add(shackle, W / 2 - leg, top)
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
                self.jump(Level76.lowest + CGFloat(self.turns))
                self.turns += 1
            }
            lock.addSubview(digit)
            digit.at(165 + (CGFloat(index) - 1.5) * 76, 49)
        }
        grip.sized(216, 128).named("shackle")
        add(grip, W / 2, top - 64)
        grip.onStart = { [unowned self] in self.from = $0.y; self.jump(Level76.lowest) }
        grip.onMove = { [unowned self] _, finger in self.pull(self.from - finger.y) }
        grip.onEnd = { [unowned self] _, _, _ in self.pulled = 0 }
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
        speed = sqrt(2 * Level76.gravity * max(0, min(height, Level76.highest) - lift))
    }

    private func pull(_ by: CGFloat) {
        guard !isOpen else { return }
        pulled = (by / 56).clamped(0, 1)
        guard pulled == 1 else { return }
        lift = Level76.out
        isOpen = true
        grip.isUserInteractionEnabled = false
        Sounds.shared.play(.click)
        tap(.heavy)
        lock.hop(8, 0.35)
        after(0.45) { [unowned self] in self.filled = 100 }
    }

    override func tick(_ dt: Double) {
        if isOpen {
            open = min(1, open + CGFloat(dt) / 0.45)
        } else {
            speed -= Level76.gravity * CGFloat(dt)
            lift += speed * CGFloat(dt)
            let rest = pulled * Level76.out
            if lift <= rest {
                if lift < 0 && speed < -30 { Sounds.shared.play(.knock, share: 0.4) }
                lift = rest
                speed = 0
            }
        }
        // It leans as it goes up, then swings open
        shackle.transform = CGAffineTransform(translationX: 0, y: -lift).rotated(by: -lift * 0.0052 - open * 0.66)
    }
}

/// The bar is a rubber band.
final class Level79: Level {
    private let back = Shape(), front = Shape()
    private var pull: CGFloat = 0, speed: CGFloat = 0, x: CGFloat = 0, held: CGPoint?
    private var isShot = false, since = 2.5
    /// How far it has to be pulled.
    private static let far: CGFloat = 115

    override func build() {
        bar.isHidden = true
        x = W / 2
        for (part, color) in [(back, paint.track), (front, paint.fill)] {
            part.shape.fillColor = nil
            part.shape.strokeColor = color.cgColor
            part.shape.lineWidth = 16
            addSubview(part)
        }
        for end in [barLeft + 8, barLeft + barWidth - 8] {
            let nail = Shape(fill: paint.ground, stroke: paint.ink, width: 4)
            nail.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -6, y: -6, width: 12, height: 12))) }
            add(nail, end, barY)
        }
        lay()
    }

    override func down(_ p: CGPoint) {
        guard !isShot else { return }
        if abs(p.y - barY) < 56 { held = p; move(p) } else { speed += p.y > barY ? 200 : -200 }
    }

    override func move(_ p: CGPoint) {
        guard let held else { return }
        pull = (p.y - held.y).clamped(-140, 170)
        x = p.x.clamped(barLeft + 90, barLeft + barWidth - 90)
        speed = 0
    }

    override func up(_ p: CGPoint) {
        guard held != nil else { return }
        held = nil
        since = 0
        let share = min(1, abs(pull) / Level79.far)
        guard share > 0.15 else { return }
        speed = -pull * 30
        filled = 0
        tap(share >= 1 ? .heavy : .light)
        if share >= 1 { isShot = true } else { filled = Double(share) * 70 }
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
            if isShot {
                let new = filled + dt * 240
                if new >= 100 { pull = 0; lay(); front.shape.strokeEnd = 1 }
                filled = new
            } else if filled > 0 {
                filled -= dt * 45
            }
        }
        lay()
    }

    private func lay() {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: barLeft + 8, y: barY))
        path.addQuadCurve(to: CGPoint(x: barLeft + barWidth - 8, y: barY), controlPoint: CGPoint(x: x, y: barY + pull * 1.8))
        back.shape.path = path.cgPath
        front.shape.path = path.cgPath
        front.shape.strokeEnd = CGFloat(filled / 100)
        front.isHidden = filled <= 0
    }
}
