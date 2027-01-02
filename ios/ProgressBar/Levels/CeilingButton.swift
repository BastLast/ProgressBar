import simd
import UIKit

/// The screen is a window on a room, where a teddy bear has let go of its balloon: only the end of the string still
/// hangs in sight. The button is the balloon, against the ceiling: raise the phone to see it.
///
/// In the hard version there are three, on one side then on the other.
final class CeilingButton: Level {
    /// What slides with the phone, and where each thing is at the start.
    private var room: [(view: UIView, home: CGFloat, rise: CGFloat)] = []
    private var button: Key!
    /// What is on the wall, between the two: its origin is the middle of the bar, which is a shelf.
    private let stage = UIView(), string = Shape(), balloon = UIView(), burst = UIView()
    private let arm = Shape(), sleeve = Shape(), head = UIView(), muzzle = UIView(), nose = UIView(), eyes = UIView()
    private var leaves: [UIView] = []
    /// How far the string is thrown aside, and how fast.
    private var swing: CGFloat = 0, swinging: CGFloat = 0
    private static let balloonX: CGFloat = -186, bearX: CGFloat = -244
    private var start: Double?, angle = 0.0
    /// 1 when the button is higher, -1 for who already looks at the ceiling: it is on the floor then.
    private var way = 1.0
    /// How far the room has slid, and how far a finger drags it.
    private var slid = 0.0, pull: CGFloat = 0, from: CGFloat?
    private var isPressed = false, isSeen = false
    private var popped = 0
    override var fuse: Double { 40 }
    private var turned: Double { start.map { ((angle - $0) * way).clamped(-50, 50) } ?? 0 }
    override var usesMotion: Bool { true }

    override func build() {
        let rise: CGFloat = 600
        // Both begin just out of sight; the number and the bar are on the wall between them
        let ceiling = surface(max(260, barY + 20)), floor = surface(max(260, H - barY + 30)), rose = rose()
        floor.transform = .init(scaleX: 1, y: -1)
        insertSubview(ceiling.at(W / 2, barY), belowSubview: bar)
        insertSubview(floor.at(W / 2, barY), belowSubview: bar)
        insertSubview(rose, belowSubview: bar)
        string.shape.fillColor = nil
        string.shape.strokeColor = paint.ink.cgColor
        string.shape.lineWidth = 3.5
        stage.isUserInteractionEnabled = false
        insertSubview(stage.at(W / 2, barY), belowSubview: bar)
        buildFurniture()
        stage.addSubview(string)
        buildBear()
        button = key("+", "key") { [unowned self] in self.press() }
        buildBalloon()
        let x = W / 2 + CeilingButton.balloonX
        room = [(number, number.center.y, 0), (bar, barY, 0), (stage, barY, 0), (ceiling, barY, 0), (floor, barY, 0), (rose, below, rise), (button, below, rise)]
        rose.at(x, below - rise)
        add(button, x, below - rise)
    }

    /// Under the shelf an armchair, and a plant that grows towards the light.
    private func buildFurniture() {
        stage.piece(stroke: shade(0.3), width: 6) { path in
            for side in [-1, 1] as [CGFloat] { path.line(side * 250, 8, side * 250, 44); path.line(side * 250, 38, side * 224, 10) }
        }
        let chair = stage.part(112)
        chair.piece(stroke: shade(0.5), width: 9) { $0.line(-70, 240, -74, 258); $0.line(70, 240, 74, 258) }
        chair.piece(fill: shade(0.26)) { $0.box(-82, 74, 82, 236, 38) }
        chair.piece(stroke: paint.ground, width: 3) { $0.line(0, 92, 0, 160) }
        chair.piece(fill: paint.fill) { $0.box(-76, 170, 76, 206, 14) }
        chair.piece(fill: shade(0.34)) { $0.box(-90, 204, 90, 242, 12) }
        for side in [-86, 86] as [CGFloat] { chair.piece(fill: shade(0.42), stroke: paint.ground, width: 4) { $0.box(side - 23, 140, side + 23, 243, 20) } }
        let plant = stage.part(-150, 200)
        for (index, lean) in ([-0.95, 0.95, -0.5, 0.5, 0] as [CGFloat]).enumerated() {
            let leaf = plant.part(), tall = 104 - abs(lean) * 34
            leaf.piece(fill: shade(index % 2 == 0 ? 0.45 : 0.34)) { path in
                path.move(to: CGPoint(x: 0, y: 4))
                path.addQuadCurve(to: CGPoint(x: 0, y: 4 - tall), controlPoint: CGPoint(x: -19, y: 4 - tall * 0.6))
                path.addQuadCurve(to: CGPoint(x: 0, y: 4), controlPoint: CGPoint(x: 19, y: 4 - tall * 0.6))
            }
            leaf.piece(stroke: paint.ground.withAlphaComponent(0.6), width: 2) { $0.line(0, -4, 0, 14 - tall * 0.9) }
            leaf.tag = Int(lean * 100)
            leaves.append(leaf)
        }
        plant.piece(fill: shade(0.62)) { $0.chain([(-34, -4), (34, -4), (24, 60), (-24, 60)], closed: true) }
        plant.piece(fill: shade(0.75)) { $0.box(-38, -10, 38, 6, 5) }
    }

    /// It sits on the shelf, and never takes its eyes off its balloon.
    private func buildBear() {
        let bear = stage.part(CeilingButton.bearX, -8), fur = shade(0.72)
        func round(_ on: UIView, _ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ high: CGFloat, _ colour: UIColor? = nil) {
            on.piece(fill: paint.ground) { $0.disc(x, y, wide + 2.5, high + 2.5) }
            on.piece(fill: colour ?? fur) { $0.disc(x, y, wide, high) }
        }
        round(bear, 0, -25, 23, 26)
        round(bear, 0, -21, 13, 15, shade(0.9))
        for (colour, width) in [(paint.ground, 20), (fur, 15)] as [(UIColor, CGFloat)] { bear.piece(stroke: colour, width: width) { $0.line(-18, -38, -29, -17) } }
        for (shape, colour, width) in [(arm, paint.ground, 20), (sleeve, fur, 15)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            bear.addSubview(shape)
        }
        bear.addSubview(head)
        for side in [-18, 18] as [CGFloat] { round(head, side, -89, 9, 9) }
        round(head, 0, -70, 25, 22)
        for view in [muzzle, nose, eyes] { head.addSubview(view) }
        muzzle.piece(fill: shade(0.95)) { $0.disc(0, -64, 11, 8) }
        nose.piece(fill: paint.ground) { $0.disc(0, -66, 4, 3) }
        eyes.piece(fill: paint.ground) { $0.disc(-10, -74, 2.8); $0.disc(10, -74, 2.8) }
        for side in [-17, 17] as [CGFloat] { round(bear, side, -8, 12, 9) }
        bear.piece(fill: paint.fill) { $0.chain([(0, -47), (14, -54), (14, -40), (0, -47), (-14, -54), (-14, -40)], closed: true) }
    }

    /// The button itself: it is held and pressed as any other.
    private func buildBalloon() {
        button.backgroundColor = .clear
        button.label.font = Fonts.heavy(32)
        balloon.isUserInteractionEnabled = false
        button.insertSubview(balloon.at(button.bounds.midX, button.bounds.midY), at: 0)
        balloon.piece(fill: paint.fill) { path in
            path.chain([(0, 54), (9, 68), (-9, 68)], closed: true)
            path.move(to: CGPoint(x: 0, y: 60))
            path.bend(-34, 44, -56, 18, -56, -8)
            path.bend(-56, -76, 56, -76, 56, -8)
            path.bend(56, 18, 34, 44, 0, 60)
        }
        balloon.piece(stroke: paint.onFill.withAlphaComponent(0.45), width: 5) { $0.arc(0, -8, 42, 190, 50) }
        burst.isUserInteractionEnabled = false
        burst.isHidden = true
        button.addSubview(burst.at(button.bounds.midX, button.bounds.midY))
        for shred in 0..<9 {
            let one = burst.part()
            one.piece(fill: paint.fill) { $0.disc(0, 0, 15, 6) }
            one.tag = shred
        }
    }

    /// The ink, laid that much over the ground.
    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    /// The ceiling, from its cornice so far above the bar; the floor is the same upside down.
    private func surface(_ cornice: CGFloat) -> UIView {
        let surface = UIView(), wide = W / 2 + 10, deep: CGFloat = 840
        surface.isUserInteractionEnabled = false
        func across(_ y: CGFloat, _ colour: UIColor, _ width: CGFloat) {
            surface.piece(stroke: colour, width: width) { $0.move(to: CGPoint(x: -wide, y: -y)); $0.addLine(to: CGPoint(x: wide, y: -y)) }
        }
        surface.piece(fill: shade(0.1)) { $0.append(UIBezierPath(rect: CGRect(x: -wide, y: -cornice - deep, width: wide * 2, height: deep))) }
        // Everything is larger the nearer it comes to the head: 1 at the cornice, more than 3 right above
        func size(_ y: CGFloat) -> CGFloat { 1 + y / deep * 2.23 }
        // The joists, one behind another at equal distances
        for joist in 1...5 {
            let near = 1 / (1 - CGFloat(joist) * 0.13), y = (near - 1) / 2.23 * deep
            across(cornice + y, shade(0.2), 2 * near)
        }
        // The beams spread out as they come over the head
        surface.piece(fill: shade(0.2), stroke: shade(0.34), width: 2.5) { path in
            for beam in -4...4 {
                let x = CGFloat(beam) * 130, half: CGFloat = 7
                path.move(to: CGPoint(x: x - half, y: -cornice))
                path.addLine(to: CGPoint(x: (x - half) * size(deep), y: -cornice - deep))
                path.addLine(to: CGPoint(x: (x + half) * size(deep), y: -cornice - deep))
                path.addLine(to: CGPoint(x: x + half, y: -cornice))
                path.close()
            }
        }
        // The cornice, with its moulding down the wall
        surface.piece(fill: shade(0.18)) { $0.append(UIBezierPath(rect: CGRect(x: -wide, y: -cornice, width: wide * 2, height: 16))) }
        across(cornice, paint.ink, 5)
        across(cornice - 16, shade(0.45), 3)
        return surface
    }

    /// The round of plaster of the ceiling, with the button in its middle.
    private func rose() -> UIView {
        let rose = UIView()
        rose.isUserInteractionEnabled = false
        func oval(_ wide: CGFloat, _ high: CGFloat) -> UIBezierPath { UIBezierPath(ovalIn: CGRect(x: -wide, y: -high, width: wide * 2, height: high * 2)) }
        rose.piece(fill: shade(0.1), stroke: shade(0.55), width: 3) { $0.append(oval(190, 104)) }
        // Its flutes, between the two rounds
        rose.piece(stroke: shade(0.3), width: 3) { path in
            for flute in 0..<28 {
                let angle = CGFloat(flute) / 28 * 2 * .pi
                path.move(to: CGPoint(x: cos(angle) * 142, y: sin(angle) * 76))
                path.addLine(to: CGPoint(x: cos(angle) * 176, y: sin(angle) * 95))
            }
        }
        rose.piece(fill: shade(0.1), stroke: shade(0.55), width: 3) { $0.append(oval(128, 68)) }
        return rose
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let long = length(motion.held)
        guard long > 0.5 else { return }
        // How high the back of the phone looks: -90 lying on a table, 0 upright, 90 held above the head
        let now = -asin((motion.held.z / long).clamped(-1, 1)) * 180 / .pi
        if start == nil {
            start = now
            angle = now
            way = now > 25 ? -1 : 1
        }
        angle += (now - angle) * min(1, dt * 10)
    }

    /// Pulled with a finger, the room resists, then comes back; the string slips through the fingers.
    override func down(_ p: CGPoint) {
        from = p.y
        let side = p.x - W / 2 - CeilingButton.balloonX
        if abs(side) < 60 { swinging += side < 0 ? 190 : -190 }
    }
    override func move(_ p: CGPoint) { if let from { pull = (p.y - from) * 0.22 } }
    override func up(_ p: CGPoint) { from = nil }

    override func tick(_ dt: Double) {
        guard !isPressed else { return }
        let before = slid
        if from == nil { pull *= CGFloat(exp(-dt * 9)) }
        slid += (turned * 12 * way - slid) * (1 - exp(-dt * 18))
        for one in room { one.view.center.y = one.home - one.rise * CGFloat(way) + CGFloat(slid) + pull }
        swinging += (-swing * 30 - swinging * 2.2) * CGFloat(dt) + CGFloat(slid - before) * 0.25
        swing += swinging * CGFloat(dt)
        lay()
        let isIn = (0...H).contains(button.center.y)
        if isIn && !isSeen { tap() }
        isSeen = isIn
    }

    private func lay() {
        let sway = swing + CGFloat(sin(time * 1.5)) * 9, y = below - barY - 600 * CGFloat(way), x = CeilingButton.balloonX
        string.draw { path in
            path.move(to: CGPoint(x: x, y: y + CGFloat(way) * 64))
            // Down to just above the bear, or from the shelf to the floor
            if way > 0 { path.bend(x + 20 + sway * 0.3, y / 2, x - 22 + sway * 0.6, y / 3, x + sway, -84) }
            else { path.bend(x + 24 + sway, y * 0.7, x - 24 - sway, y * 0.3, CeilingButton.bearX + 30, -30) }
        }
        balloon.transform = CGAffineTransform(rotationAngle: sway * 0.0044).scaledBy(x: 1, y: CGFloat(way))
        for (index, leaf) in leaves.enumerated() { leaf.transform = .init(rotationAngle: CGFloat(leaf.tag) / 100 + CGFloat(sin(time * 1.3 + Double(index))) * 0.03) }
        // The bear reaches for it now and then
        let stretches = way > 0 ? CGFloat(max(0, sin(time * 2.1))) : 0
        for shape in [arm, sleeve] { shape.draw { way > 0 ? $0.line(18, -40, 36 + stretches * 2, -62 - stretches * 9) : $0.line(18, -38, 30, -26) } }
        head.transform = .init(translationX: 0, y: -stretches * 3)
        let farX = x - CeilingButton.bearX, farY = y + 78, far = hypot(farX, farY), look = CGPoint(x: farX / far, y: farY / far)
        for (view, much) in [(muzzle, 5), (nose, 7), (eyes, 4.5)] as [(UIView, CGFloat)] { view.transform = .init(translationX: look.x * much, y: look.y * much) }
    }

    /// The next one is on the other side.
    private func launch() {
        // From how the phone is held now: looking down again is enough
        start = angle
        way = -way
        for view in [balloon, button.label] as [UIView] { view.isHidden = false }
        burst.isHidden = true
        string.layer.removeAllAnimations()
        string.transform = .identity
        isPressed = false
    }

    /// The balloon flies to pieces, and its string falls.
    private func pop() {
        balloon.isHidden = true
        button.label.isHidden = true
        burst.isHidden = false
        for shred in burst.subviews {
            let angle = CGFloat(shred.tag) * 0.698 + 0.3
            shred.transform = CGAffineTransform(translationX: cos(angle) * 40, y: sin(angle) * 40).rotated(by: angle)
        }
        UIView.animate(withDuration: 0.5, delay: 0, options: .curveEaseOut) {
            for shred in self.burst.subviews {
                let angle = CGFloat(shred.tag) * 0.698 + 0.3
                shred.transform = CGAffineTransform(translationX: cos(angle) * 230, y: sin(angle) * 230).rotated(by: angle + 2.5).scaledBy(x: 0.3, y: 0.3)
            }
            self.string.transform = .init(translationX: 0, y: 300)
        }
    }

    private func press() {
        // Not where the window goes further than the canvas, and nothing is drawn
        guard !isPressed, bounds.contains(button.center) else { return }
        isPressed = true
        pop()
        popped += 1
        if isHard && popped < 3 {
            filled = Double(popped * 100 / 3)
            after(0.5) { [unowned self] in self.launch() }
            return
        }
        tap(.medium)
        // The bar, left behind, comes back to be filled, and the ceiling makes room for it
        UIView.animate(withDuration: 0.36, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0) {
            for one in self.room { one.view.center.y = one.home + (636 - one.rise) * CGFloat(self.way) }
            self.bar.center.y = self.barY
        }
        after(0.42) { [unowned self] in self.filled = 100 }
    }
}
