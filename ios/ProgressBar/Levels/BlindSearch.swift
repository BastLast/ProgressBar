import simd
import UIKit

/// Two buttons are there, but cannot be seen: the closer the finger, the faster it beats.
final class BlindSearch: Level {
    override var isStepFelt: Bool { false }

    /// Where the button hides, which the tests have to know.
    private(set) var spot = CGPoint.zero
    private var finger: CGPoint?, since = 0.0, hold = 0.0, isFound = false
    private var button = UIView()

    override func build() {
        hide()
        for at in [0.7, 0.95] { after(at) { [unowned self] in self.beat(2.6) } }
    }

    private func hide() {
        let before = spot
        repeat {
            spot = CGPoint(x: .random(in: 80...W - 80), y: .random(in: barY + 54...H - 60))
        } while before != .zero && abs(spot.x - before.x) < 220
        hold = 0
        isFound = false
        button = UIView().sized(76, 76)
        button.backgroundColor = paint.fill
        button.layer.cornerRadius = 22
        button.isUserInteractionEnabled = false
        let plus = Text("+", Fonts.heavy(26), paint.onFill).fit()
        button.addSubview(plus)
        plus.at(38, 38)
        button.alpha = 0
        add(button, spot.x, spot.y)
    }

    override func down(_ p: CGPoint) { finger = p; since = 9 }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        guard !isFound else { return }
        let far = finger.map { Double($0.distance(to: spot)) } ?? 1000
        if far < 48 { hold += dt } else { hold = max(0, hold - dt * 3) }
        button.alpha = hold > 0 ? CGFloat(0.15 + hold * 0.6) : 0
        button.transform = .init(scaleX: 0.5 + CGFloat(hold) * 0.5, y: 0.5 + CGFloat(hold) * 0.5)
        if hold > 0.8 { find(); return }
        since += dt
        guard let finger, since > (far / 420).clamped(0.07, 0.8) else { return }
        since = 0
        tap()
        beat(2.6)
        wave(finger, far)
    }

    private func beat(_ height: CGFloat) {
        let beat = CAKeyframeAnimation(keyPath: "transform.scale.y")
        beat.values = [1, height, 1]
        beat.duration = 0.16
        bar.layer.add(beat, forKey: "beat")
    }

    private func wave(_ p: CGPoint, _ far: Double) {
        let ring = Shape(stroke: paint.ink, width: 5), wide = CGFloat((3.4 - far / 150).clamped(1.1, 3.4))
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -35, y: -35, width: 70, height: 70))) }
        add(ring, p.x, p.y)
        ring.transform = .init(scaleX: 0.4, y: 0.4)
        UIView.animate(withDuration: (far * 0.0016).clamped(0.2, 0.65), delay: 0, options: .curveEaseOut, animations: {
            ring.transform = .init(scaleX: wide, y: wide)
            ring.alpha = 0
        }, completion: { _ in ring.removeFromSuperview() })
    }

    private func find() {
        isFound = true
        button.alpha = 1
        button.transform = .identity
        button.beat(1.35, 0.3)
        tap(.heavy)
        after(0.35) { [unowned self] in
            self.filled += 50
            if !self.isWon { self.finger = nil; self.hide() }
        }
    }
}
