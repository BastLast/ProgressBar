import CoreHaptics
import UIKit

/// The screen is a rubber stamp, which is why its number is back to front: press it face down. A small stamp leans as
/// the phone does, next to what it is to print, and a finger only gets ink on it.
final class RubberStamp: Level {
    private var isFaceDown = false
    /// How far the screen is from facing the floor, and how far the drawing has followed.
    private var lean = Double.pi, shown = Double.pi
    private let stamp = UIView().sized(120, 120), smudge = UIView().sized(54, 72)
    override var usesMotion: Bool { true }

    override func build() {
        number.transform = .init(scaleX: -1, y: 1)
        number.textColor = paint.fill
        let wood = paint.ink.over(paint.ground, 0.45)
        // Ready to press: its handle up, its rubber down
        let neck = CAShapeLayer(), shape = UIBezierPath()
        for (index, corner) in [(52, 26), (68, 26), (80, 74), (40, 74)].enumerated() {
            let corner = CGPoint(x: corner.0, y: corner.1)
            if index == 0 { shape.move(to: corner) } else { shape.addLine(to: corner) }
        }
        shape.close()
        neck.path = shape.cgPath
        neck.fillColor = wood.cgColor
        stamp.layer.addSublayer(neck)
        stamp.addSubview(plate(38, 38, 19, wood).at(60, 18))
        stamp.addSubview(plate(108, 24, 7, wood).at(60, 84))
        stamp.addSubview(plate(96, 12, 3, paint.fill).at(60, 106))
        stamp.isUserInteractionEnabled = false
        add(stamp, W / 2 - 125, below)
        // What it leaves on the paper: this very screen, the right way round and full
        let print = plate(170, 116, 6, paint.ink.over(paint.ground, 0.12))
        title(number.text ?? "", 58, 85, 50, on: print).textColor = paint.fill
        print.addSubview(plate(124, 9, 4.5, paint.fill).at(85, 90))
        add(print, W / 2 + 125, below)
        for ring in 1...3 {
            let line = CAShapeLayer(), wide = CGFloat(ring) * 9, high = CGFloat(ring) * 12
            line.path = UIBezierPath(ovalIn: CGRect(x: 27 - wide, y: 36 - high, width: 2 * wide, height: 2 * high)).cgPath
            line.fillColor = nil
            line.strokeColor = paint.fill.cgColor
            line.lineWidth = 4
            smudge.layer.addSublayer(line)
        }
        smudge.isUserInteractionEnabled = false
        smudge.alpha = 0
        add(smudge, 0, 0)
        turn()
    }

    private func plate(_ width: CGFloat, _ height: CGFloat, _ round: CGFloat, _ colour: UIColor) -> UIView {
        let plate = UIView().sized(width, height)
        plate.backgroundColor = colour
        plate.layer.cornerRadius = round
        plate.isUserInteractionEnabled = false
        return plate
    }

    private func turn() { stamp.transform = .init(rotationAngle: CGFloat(shown)) }

    private func ink(_ p: CGPoint) {
        smudge.center = p
        smudge.alpha = 1
    }

    override func down(_ p: CGPoint) { ink(p) }
    override func move(_ p: CGPoint) { ink(p) }

    override func tick(_ dt: Double) {
        filled += dt * (isFaceDown ? 60 : -60)
        shown += (lean - shown) * min(1, 10 * dt)
        turn()
        smudge.alpha = max(0, smudge.alpha - CGFloat(dt / 1.2))
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        isFaceDown = motion.up.z < -0.87
        lean = acos(max(-1, min(1, -motion.up.z)))
    }
}
