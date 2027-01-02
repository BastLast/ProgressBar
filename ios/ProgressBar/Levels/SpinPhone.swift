import UIKit

/// Spin the phone on the table, one full turn clockwise. It is a turntable: the bar is the arm that follows the groove,
/// to the heart of the record. A finger may scratch the record, which plays nothing.
///
/// HARDCORE: one turn that way, then one turn back, for the other side of the record: its arrow says so. Going on the same
/// way makes the needle jump, and is a fall.
final class SpinPhone: Level {
    private struct Note { var x: CGFloat, y: CGFloat; let lean: CGFloat; var age = 0.0 }

    private static let radius: CGFloat = 134, middleY: CGFloat = 68, pivotY: CGFloat = 104, noteSeconds = 1.3
    /// The record turns as its arrow did: once in four seconds.
    private static let turn = CGFloat.pi / 2

    private var turned = 0.0
    override var usesMotion: Bool { true }

    private var record: UIView!, arm: Picture!, air: Picture!
    private var life = 0.0
    /// How fast the phone turns clockwise, in radians per second.
    private var pace: CGFloat = 0
    /// How the record is turned and how fast it goes, in radians; the finger that holds it, by its angle.
    private var angle: CGFloat = 0, speed = SpinPhone.turn, grip: CGFloat?
    /// How far the arm is along its way, from 0 to 1, and how high it jumps.
    private var way: CGFloat = 0, bump: CGFloat = 0
    private var notes: [Note] = [], nextNote: CGFloat = 1, played = 0

    private var reach: CGFloat { barWidth / 2 }
    private var middle: CGFloat { 152 - reach }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + SpinPhone.pivotY
        let size = SpinPhone.radius + 14, area = CGRect(x: middle - size, y: SpinPhone.middleY - size, width: size * 2, height: size * 2)
        // Drawn once, then only turned
        _ = Picture(self, area) { [unowned self] in self.disc($0) }
        record = Picture(self, area) { [unowned self] in self.turning($0) }
        arm = Picture(self, CGRect(x: middle - 20, y: 60, width: barWidth - 110, height: 170)) { [unowned self] in self.arm($0) }
        air = Picture(self, CGRect(x: middle + 40, y: -110, width: 170, height: 290)) { [unowned self] on in self.notes.forEach { self.note(on, $0) } }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        pace = CGFloat(-motion.spin)
        if isHard { turnBack(-motion.spin * dt); return }
        turned = max(0, turned - motion.spin * dt)
        filled = turned / (2 * .pi) * 100
    }

    /// What is enough of a turn in the HARDCORE mode, and how much further it may go: a hand does not stop at once.
    private static let aTurn = Double.pi * 1.75, tooFar = Double.pi * 0.75
    /// Whether it has made its turn, and has to come back.
    private(set) var isComingBack = false
    override var fuse: Double { 40 }

    private func turnBack(_ moved: Double) {
        turned = isComingBack ? turned - moved : max(0, turned + moved)
        if isComingBack && turned < -SpinPhone.tooFar { fall(); return }
        filled = (isComingBack ? 50 : 0) + turned.clamped(0, SpinPhone.aTurn) / SpinPhone.aTurn * 50
        if !isComingBack && turned >= SpinPhone.aTurn {
            isComingBack = true
            turned = 0
            bump = 1
            tap(.heavy)
        }
    }

    private func seen(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x - W / 2 - middle, y: p.y - barY - SpinPhone.middleY) }

    override func down(_ p: CGPoint) {
        let finger = seen(p)
        if hypot(finger.x, finger.y) < SpinPhone.radius + 12 {
            grip = atan2(finger.y, finger.x)
            bump = 1
            Sounds.shared.play(.press, share: 0.5)
            tap()
        } else if finger.x > 0 && finger.y > -28 {
            bump = 1
        }
    }

    override func move(_ p: CGPoint) {
        guard let grip else { return }
        let finger = seen(p), place = atan2(finger.y, finger.x), turn = atan2(sin(place - grip), cos(place - grip))
        angle += turn
        bump = max(bump, min(1, abs(turn) * 4))
        self.grip = place
    }

    override func up(_ p: CGPoint) { grip = nil }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        speed = grip != nil ? 0 : speed.towards(SpinPhone.turn + 1.6 * pace + (isWon ? 14 : 0), 5, dt)
        angle += speed * CGFloat(dt)
        // Its arrow tells when to come back
        record.transform = CGAffineTransform(rotationAngle: angle).scaledBy(x: isComingBack ? -1 : 1, y: 1)
        way = way.towards(CGFloat(filled) / 100, 12, dt)
        bump = bump.towards(0, 6, dt)
        nextNote -= CGFloat(dt) * (isWon ? 6 : max(0, pace) * 0.9)
        if nextNote <= 0 {
            nextNote = 1
            Sounds.shared.play(.accordion, share: 0.5, degree: [0, 2, 4, 2, 5, 4][played % 6])
            played += 1
            let lean = self.lean * .pi / 180
            notes.append(Note(x: pivot - long * cos(lean) + 50, y: SpinPhone.pivotY - long * sin(lean) - 40, lean: notes.count % 2 == 0 ? -14 : 11))
        }
        for index in notes.indices {
            notes[index].age += dt
            notes[index].y -= 90 * CGFloat(dt)
            notes[index].x += sin(CGFloat(notes[index].age) * 5 + notes[index].lean * 0.16) * 40 * CGFloat(dt)
        }
        let wasPlaying = !notes.isEmpty
        notes.removeAll { $0.age > SpinPhone.noteSeconds }
        arm.redraw()
        if wasPlaying { air.redraw() }
    }

    private func disc(_ on: Picture) {
        on.at(middle, SpinPhone.middleY) {
            let radius = SpinPhone.radius
            on.circle(0, 0, radius + 11, on.shade(0.3))
            on.circle(0, 0, radius, on.isInkDark ? paint.ink : paint.ground)
            on.circle(0, 0, radius - 2, on.isInkDark ? paint.ink : paint.track)
            let groove = on.isInkDark ? paint.ground.withAlphaComponent(0.28) : paint.ink.withAlphaComponent(0.13)
            for ring in 0..<6 { on.circle(0, 0, 58 + CGFloat(ring) * 13, groove, line: 1.6) }
            // The light does not turn with it
            for side in [-62, 118] as [CGFloat] {
                let shine = UIBezierPath(arcCenter: .zero, radius: radius - 4, startAngle: side * .pi / 180, endAngle: (side + 24) * .pi / 180, clockwise: true)
                shine.addArc(withCenter: .zero, radius: 50, startAngle: (side + 24) * .pi / 180, endAngle: side * .pi / 180, clockwise: false)
                shine.close()
                on.fill(shine, on.isInkDark ? paint.ground.withAlphaComponent(0.2) : paint.ink.withAlphaComponent(0.1))
            }
            on.circle(0, 0, 46, on.isInkDark ? paint.ground : paint.fill)
        }
    }

    /// The marks around the platter, and the arrow of the label.
    private func turning(_ on: Picture) {
        on.at(middle, SpinPhone.middleY) {
            for mark in 0..<36 {
                let at = CGFloat(mark) * .pi / 18, radius = SpinPhone.radius + 5.5
                on.circle(radius * cos(at), radius * sin(at), 1.9, paint.ink)
            }
            let arrow = on.isInkDark ? paint.ink : paint.onFill
            on.stroke(UIBezierPath(arcCenter: .zero, radius: 27, startAngle: -.pi / 3, endAngle: 225 * .pi / 180, clockwise: true), arrow, 7)
            // Its head, at the end of the arc
            on.at(0, 0, turn: 228) { on.at(27, 0) { on.part(.through(-12, -1, 12, -1, 0, 16), arrow, gap: 0) } }
            on.circle(0, 0, 5, paint.ground)
        }
    }

    /// Where the arm turns, how long it is, and how it leans: down to the left at first, then up to the label.
    private var pivot: CGFloat { reach - 54 }
    private var long: CGFloat { pivot - middle - 46 }
    private var lean: CGFloat { -9.2 + 11.4 * way - bump * 2 * CGFloat(sin(life * 60)) }

    private func arm(_ on: Picture) {
        on.at(pivot, SpinPhone.pivotY) {
            on.circle(0, 0, 37, on.shade(0.3))
            on.circle(0, 0, 29, paint.ground)
        }
        on.at(pivot, SpinPhone.pivotY, turn: lean) {
            // Its counterweight, then the bar, and the head with its needle
            on.box(12, -6, 50, 6, 5, on.shade(0.6))
            on.box(26, -19, 46, 19, 6, paint.ink)
            let start = 30 - long, end: CGFloat = 14, outline = UIBezierPath.box(start, -8, end, 8, 8)
            on.stroke(outline, paint.ground, 9)
            on.fill(outline, paint.track)
            if filled > 0 { on.clip(outline) { on.box(start, -8, start + (end - start) * CGFloat(filled) / 100, 8, 0, paint.fill) } }
            on.at(start + 4, 0, turn: -24) {
                on.part(.through(4, -8, -38, -11, -44, -6, -44, 9, -38, 13, 4, 8), paint.ink)
                on.stroke(-34, 1, -18, 1, paint.ground, 3.4)
            }
            on.circle(0, 0, 9, paint.ink)
            on.circle(0, 0, 3.4, paint.ground)
        }
    }

    private func note(_ on: Picture, _ note: Note) {
        let seen = paint.ink.withAlphaComponent(CGFloat(min(1, note.age * 8) * max(0, min(1, (SpinPhone.noteSeconds - note.age) * 2))))
        on.at(note.x, note.y, turn: note.lean) {
            on.at(0, 0, turn: -20) { on.oval(-9, -6.5, 9, 6.5, seen) }
            on.stroke(.from(7.5, -3) {
                $0.to(7.5, -36)
                $0.bend(10, -26, 19, -22)
            }, seen, 4)
        }
    }
}
