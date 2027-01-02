import UIKit

/// The button of the first level, still stuck where it was pressed, in the throat of the robot that holds the bar: pull it
/// out, then press it again.
///
/// HARDCORE: more often, and it has to be pulled the way the robot leans its head; left alone, it is swallowed again.
final class StuckButton: Level {
    private let grip = Grip(), arrow = Shape()
    /// How far out it is, and how far it is shown to be.
    private var lift: CGFloat = 0, shown: CGFloat = 0
    private var wasOut = false, from = CGPoint.zero, tries = 0
    private(set) var isOut = false
    private static let out: CGFloat = 30
    /// The middle of its mouth, from the bar; and where it holds the bar.
    private static let mouth: CGFloat = 128, arms: CGFloat = 214
    /// How its head leans, in degrees, and how it is going to; seconds the button has been out.
    private var lean: CGFloat = 0, outFor = 0.0
    private(set) var way: CGFloat = 0
    /// How far that is in the hard version, how askew it may be pulled, and what the robot waits.
    private static let turned: CGFloat = 42, askew: CGFloat = 0.55, sinksAfter = 1.1
    /// What makes its eyes what they are: where the finger is, how relieved it is, how hard it coughs, and how it shakes its head.
    private var finger: CGPoint?, relief: CGFloat = 0, cough: CGFloat = 0, jolt: CGFloat = 0
    private var life = 0.0
    private var head: Picture!, hands: [Picture] = []

    override var fuse: Double { 25 }

    override func build() {
        _ = Picture(self, CGRect(x: -236, y: 0, width: 472, height: H - barY + 2)) { [unowned self] in self.body($0) }
        head = Picture(self, CGRect(x: -150, y: -20, width: 300, height: 260)) { [unowned self] in self.head($0) }
        for side in [-1, 1] as [CGFloat] {
            hands.append(Picture(self, CGRect(x: side * StuckButton.arms - 20, y: -18, width: 40, height: 38)) { [unowned self] in self.hand($0, side) })
        }
        arrow.shape.strokeColor = paint.ink.cgColor
        arrow.shape.fillColor = nil
        arrow.shape.lineWidth = 6
        arrow.draw { path in
            path.move(to: CGPoint(x: -15, y: 7))
            path.addLine(to: CGPoint(x: 0, y: -7))
            path.addLine(to: CGPoint(x: 15, y: 7))
        }
        arrow.alpha = 0
        add(arrow, W / 2, barY + StuckButton.mouth - 54)
        idle(arrow) { .init(translationX: 0, y: CGFloat(sin($0 * 5)) * 5) }
        grip.sized(136, 94).named("key")
        grip.isAccessibilityElement = true
        grip.accessibilityLabel = "+"
        addSubview(grip)
        grip.onStart = { [unowned self] finger in
            self.wasOut = self.isOut
            self.from = finger
            self.finger = finger
            if self.isOut { self.lift = 14 }
            Sounds.shared.touched()
        }
        grip.onMove = { [unowned self] _, finger in
            self.finger = finger
            if self.wasOut { self.lift = abs(finger.y - self.from.y) > 60 ? StuckButton.out : 14; return }
            guard !self.isOut else { return }
            self.lift = (self.along(finger) * 0.7).clamped(0, StuckButton.out)
            if self.lift > 25 { self.comeOut() }
        }
        grip.onEnd = { [unowned self] _, _, _ in self.finger = nil; self.release() }
        live(0)
    }

    /// How far it is pulled its own way; straight up, unless the head leans.
    private func along(_ finger: CGPoint) -> CGFloat {
        if way == 0 { return from.y - finger.y }
        let turn = way * .pi / 180, x = finger.x - from.x, y = finger.y - from.y, pulled = x * sin(turn) - y * cos(turn)
        // Pulled askew, it jams
        return abs(x * cos(turn) + y * sin(turn)) > pulled * StuckButton.askew ? 0 : pulled
    }

    private func comeOut() {
        isOut = true
        outFor = 0
        lift = StuckButton.out
        tap(.medium)
        Sounds.shared.play(.click)
        UIView.animate(withDuration: 0.2) { self.arrow.alpha = 0 }
    }

    private func release() {
        if wasOut {
            // Slid away from it, the finger changed its mind
            guard isOut, lift < StuckButton.out else { return }
            isOut = false
            lift = 0
            tries = 0
            filled += hard(50, 20)
            if isHard { way = [-StuckButton.turned, 0, StuckButton.turned].filter { $0 != way }.randomElement() ?? 0 }
        } else if !isOut {
            if lift < 8 {
                jolt = 1
                shake(head)
                tries += 1
                if tries > 2 { UIView.animate(withDuration: 0.5, delay: 0, options: .allowUserInteraction) { self.arrow.alpha = 0.85 } }
            }
            lift = 0
        }
    }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        // It starts now and then, as if trying to come out
        let beat = time.truncatingRemainder(dividingBy: 3.5) - 3.2, isLeft = !isOut && !grip.isHeld && !isWon
        let start = isLeft && beat > 0 ? CGFloat(sin(beat / 0.3 * .pi)) * 6 : 0
        cough = cough.towards(isLeft && beat > -0.25 ? 1 : 0, 14, dt)
        relief = relief.towards(isOut || isWon ? 1 : 0, 10, dt)
        lean = lean.towards(way, 9, dt)
        jolt = max(0, jolt - CGFloat(dt) * 3)
        if isHard && isOut && !grip.isHeld { swallow(dt) }
        shown += (lift + start - shown) * CGFloat(min(1, dt * 26))
        let turn = lean * .pi / 180, low = barY + StuckButton.mouth
        grip.at(W / 2 + sin(turn) * shown, low - cos(turn) * shown)
        // What it holds trembles with it
        let held = CGFloat(sin(life * 38)) * cough * 2.2 - (isWon ? 7 : 0)
        bar.center.y = barY + held
        for (index, hand) in hands.enumerated() { hand.center = CGPoint(x: W / 2 + (index == 0 ? -1 : 1) * StuckButton.arms, y: barY + held + 1) }
        head.redraw()
    }

    private func swallow(_ dt: Double) {
        outFor += dt
        // It trembles, then it goes
        if outFor > StuckButton.sinksAfter / 2 { lift = StuckButton.out + CGFloat(sin(life * 60)) * 2.4 }
        guard outFor > StuckButton.sinksAfter else { return }
        isOut = false
        lift = 0
        Sounds.shared.play(.press, share: 0.6)
    }

    // MARK: The robot

    /// Its arms go up to the bar.
    private func body(_ on: Picture) {
        let iron = on.shade(0.3)
        on.part(.through(-46, 196, 46, 196, 96, 250, -96, 250), iron, round: 10, gap: 0)
        for side in [-1, 1] as [CGFloat] {
            on.stroke(.from(side * 78, 226) { $0.curve(side * 150, 236, side * 206, 170, side * StuckButton.arms, 6) }, iron, 17)
            // Its joints
            for (x, y) in [(137, 214), (184, 148), (206, 74)] as [(CGFloat, CGFloat)] { on.circle(side * x, y, 4, on.shade(0.6)) }
        }
        on.box(-26, 180, 26, 206, 6, on.shade(0.45))
    }

    private func hand(_ on: Picture, _ side: CGFloat) {
        on.at(side * StuckButton.arms, 0) {
            on.box(-17, -14, 17, 15, 9, paint.ground)
            for claw in [-8, 8] as [CGFloat] { on.stroke(claw, -8, claw, 9, on.shade(0.6), 11) }
        }
    }

    /// Seen from the middle of its mouth, which is the housing of the button.
    private func head(_ on: Picture) {
        let turn = lean + CGFloat(sin(life * 1.6)) * 1.2 + CGFloat(sin(life * 40)) * cough * 1.5
        on.at(0, StuckButton.mouth, turn: turn) {
            for side in [-112, 112] as [CGFloat] { on.box(side - 9, -34, side + 9, 18, 6, on.shade(0.45)) }
            on.part(.through(-104, -96, 104, -96, 104, 62, -104, 62), on.shade(0.3), round: 16)
            for side in [-1, 1] as [CGFloat] { on.at(side * 44, -75) { eye(on, side) } }
            // The housing, then its well, which the button fills when it is down
            on.box(-80, -48, 80, 48, 26, paint.ground)
            on.stroke(.box(-80, -48, 80, 48, 26), on.shade(0.6), 4)
            button(on)
        }
    }

    /// They water when it coughs, look at the finger that helps, and smile once it breathes.
    private func eye(_ on: Picture, _ side: CGFloat) {
        if relief > 0.5 {
            on.stroke(.from(-13, 5) { $0.bend(0, -16, 13, 5) }, paint.ink, 6)
        } else if cough > 0.5 || jolt > 0.3 {
            on.stroke(.through(side * -10, -9, side * 8, 0, side * -10, 9, isClosed: false), paint.ink, 5.5)
        } else {
            on.circle(0, 0, 15, paint.ink)
            let look = finger.map { CGPoint(x: (($0.x - W / 2 - side * 44) / 18).clamped(-6, 6), y: (($0.y - barY - StuckButton.mouth + 75) / 18).clamped(-6, 6)) } ?? CGPoint(x: -side * 3, y: 6)
            if life.truncatingRemainder(dividingBy: 4.1) > 0.14 { on.circle(look.x, look.y, 6.5, paint.ground) } else { on.box(-16, -16, 16, 11, 0, on.shade(0.3)) }
            // Worried
            on.stroke(side * -12, -22, side * 13, -15, paint.ink, 4.5)
        }
    }

    private func button(_ on: Picture) {
        let share = shown / StuckButton.out, top = -shown
        // Its side, only seen when it stands out
        if share > 0.02 {
            on.box(-62, top - 32, 62, 32, 17, on.shade(0.5))
            on.stroke(.box(-62, top - 32, 62, top + 32, 17), paint.ground, 5)
        }
        on.box(-62, top - 32, 62, top + 32, 17, paint.fill.over(paint.ground, 0.58 + 0.42 * share.clamped(0, 1)))
        for plus in [UIBezierPath.through(-8, top, 8, top, isClosed: false), .through(0, top - 8, 0, top + 8, isClosed: false)] { on.stroke(plus, paint.onFill, 5) }
    }
}
