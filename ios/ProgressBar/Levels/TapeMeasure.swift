import UIKit

/// The bar is the tape of a tape measure, which winds itself back: push the brake, then pull it to the mark.
final class TapeMeasure: Level {
    private let box = Shape(), coil = Shape(), brake = Shape(), hook = UIView(), tape = UIView(), strip = UIView(), grip = Grip()
    private var out: CGFloat = 0, isLocked = false, isDone = false, pulled: CGFloat = 0
    private var start: CGFloat { barLeft + 106 }
    private var most: CGFloat { barWidth - 112 }
    override var overflow: CGRect { CGRect(x: start - 6, y: barY - 15, width: barWidth - 100, height: 30) }

    override func build() {
        bar.isHidden = true
        let mark = Shape(stroke: paint.mid, width: 4)
        mark.shape.lineDashPattern = [4, 9]
        mark.draw { $0.move(to: CGPoint(x: 0, y: -34)); $0.addLine(to: CGPoint(x: 0, y: 34)) }
        add(mark, barLeft + barWidth, barY)

        // The tape comes out of its box: its marks move with the hook
        tape.clipsToBounds = true
        tape.isUserInteractionEnabled = false
        tape.addSubview(strip)
        strip.backgroundColor = paint.fill
        strip.sized(most + 60, 30)
        let ticks = Shape(stroke: paint.onFill, width: 2)
        ticks.draw { path in
            for index in 0..<Int((self.most + 40) / 12) {
                let x = self.most + 48 - CGFloat(index) * 12
                path.move(to: CGPoint(x: x, y: 30))
                path.addLine(to: CGPoint(x: x, y: index % 5 == 0 ? 17 : 24))
            }
        }
        strip.addSubview(ticks)
        for index in 1...Int(most / 60) {
            let digit = Text(String(index), Fonts.heavy(11), paint.onFill).fit()
            strip.addSubview(digit)
            digit.at(most + 48 - CGFloat(index) * 60, 9)
        }
        add(tape, 0, 0)

        let zone = Key("", paint).named("brake")
        zone.backgroundColor = .clear
        zone.accessibilityLabel = "+"
        zone.sized(96, 74)
        zone.onPress = { [unowned self] in self.pushBrake() }
        brake.shape.fillColor = paint.fill.cgColor
        brake.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -23, y: -13, width: 46, height: 40), cornerRadius: 8)) }
        zone.addSubview(brake)
        brake.at(48, 47)
        add(zone, barLeft + 51, barY - 83)

        box.shape.fillColor = paint.mid.cgColor
        box.shape.strokeColor = paint.ink.cgColor
        box.shape.lineWidth = 5
        box.draw { path in
            path.append(UIBezierPath(roundedRect: CGRect(x: -48, y: -48, width: 96, height: 98), cornerRadius: 22))
        }
        coil.shape.fillColor = paint.ground.cgColor
        coil.shape.strokeColor = paint.ink.cgColor
        coil.shape.lineWidth = 4
        coil.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -26, y: -26, width: 52, height: 52)))
            for spoke in 0..<3 {
                let angle = CGFloat(spoke) * 2 * .pi / 3
                path.move(to: CGPoint(x: cos(angle) * 9, y: sin(angle) * 9))
                path.addLine(to: CGPoint(x: cos(angle) * 18, y: sin(angle) * 18))
            }
        }
        box.addSubview(coil)
        add(box, barLeft + 51, barY - 11)

        hook.sized(12, 48)
        hook.backgroundColor = paint.ink
        hook.layer.cornerRadius = 4
        hook.isUserInteractionEnabled = false
        add(hook, start, barY + 5)
        grip.sized(90, 90).named("hook")
        grip.onStart = { [unowned self] _ in self.pulled = self.out }
        grip.onMove = { [unowned self] centre, _ in
            guard !self.isDone else { return }
            self.out = (centre.x - self.start).clamped(0, self.most)
            self.pulled = max(self.pulled, self.out)
            self.lay()
        }
        grip.onEnd = { [unowned self] _, _, _ in self.settle() }
        add(grip, start, barY + 5)
        lay()
    }

    private func pushBrake() {
        guard !isDone else { return }
        isLocked.toggle()
        tap()
        Sounds.shared.play(.click)
        UIView.animate(withDuration: 0.12) { self.brake.transform = self.isLocked ? .init(translationX: 0, y: 13) : .identity }
        if !isLocked { pulled = 0 }
        settle()
    }

    private func settle() {
        guard isLocked, out > most - 16, !isDone else { return }
        isDone = true
        out = most
        lay()
        hook.beat(1.3)
        after(0.35) { [unowned self] in self.filled = 100 }
    }

    /// A finger on the box itself: what gives way on it is above.
    override func down(_ p: CGPoint) {
        if p.distance(to: box.center) < 70 { brake.hop(8, 0.3) }
    }

    override func tick(_ dt: Double) {
        guard !isDone, !grip.isHeld else { return }
        if !isLocked && out > 0 {
            out = max(0, out - CGFloat(dt) * 1500)
            if out == 0 {
                // It snaps back into its box
                Sounds.shared.play(.click)
                if pulled > 60 { shake(box) }
                brake.hop(10)
                pulled = 0
            }
        }
        lay()
    }

    private func lay() {
        let peek = out == 0 && !grip.isHeld ? CGFloat(max(0, sin(time * 2.5))) * 14 : 0, width = out + peek + 6
        tape.frame = CGRect(x: start - 6, y: barY - 15, width: width, height: 30)
        strip.frame.origin = CGPoint(x: width - strip.bounds.width, y: 0)
        hook.center.x = start + out + peek
        coil.transform = .init(rotationAngle: (out + peek) / 30)
        if !grip.isHeld { grip.center.x = start + out }
    }
}
