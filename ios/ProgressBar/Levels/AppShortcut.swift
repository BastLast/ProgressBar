import UIKit

/// The button is not in the game but on its icon, on the home screen, under a long press.
final class AppShortcut: Level {
    override var whenLeft: WhenLeft { .burns }
    static let button = "com.bastlast.progressbar.fill"
    static func leaveIcon() { UIApplication.shared.shortcutItems = [] }

    /// The button of the icon was pressed: seen once the game is back on the screen.
    var isPressed = false { didSet { backAt = time } }
    private var backAt = 0.0
    private let icon = UIImageView(image: UIImage(named: "icon")), finger = UIView(), rings = [UIView(), UIView(), UIView()]
    private var pressedAt: Double?, awayUntil = 0.0
    /// Where the finger lands, on the icon.
    private var tip: CGPoint { CGPoint(x: W / 2 + 22, y: below + 14) }

    override func build() {
        // Stays there once the level is left: it is while away that it is looked for
        UIApplication.shared.shortcutItems = [UIApplicationShortcutItem(type: AppShortcut.button, localizedTitle: "100 %", localizedSubtitle: nil, icon: .init(type: .confirmation))]
        icon.sized(112, 112).named("icon")
        icon.layer.cornerRadius = 26
        icon.layer.cornerCurve = .continuous
        icon.layer.borderColor = paint.ink.over(paint.ground, 0.55).cgColor
        icon.layer.borderWidth = 4
        icon.clipsToBounds = true
        add(icon, W / 2, below - 14)
        for ring in rings {
            // Edged with the ground, to be seen over the icon too
            for (colour, width) in [(paint.ground, 11), (paint.ink, 5)] as [(UIColor, CGFloat)] {
                let line = Shape(stroke: colour, width: width)
                line.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: -40, y: -40, width: 80, height: 80))) }
                ring.addSubview(line)
            }
            ring.isUserInteractionEnabled = false
            ring.alpha = 0
            add(ring, tip.x, tip.y)
        }
        let nail = Shape(stroke: paint.ink, width: 3.5), skin = Shape(fill: paint.ground, stroke: paint.ink, width: 5)
        // Long enough to come from under the screen, whatever its height
        skin.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -19, y: -19, width: 38, height: 320), cornerRadius: 19)) }
        nail.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -9, y: -12, width: 18, height: 22), cornerRadius: 9)) }
        finger.addSubview(skin)
        finger.addSubview(nail)
        finger.isUserInteractionEnabled = false
        finger.transform = .init(rotationAngle: -0.56)
        add(finger, tip.x, tip.y)
    }

    override func tick(_ dt: Double) {
        if isPressed && time > backAt + 0.45 {
            AppShortcut.leaveIcon()
            filled = 100
            return
        }
        // A finger comes down, stays there while the waves of its long press spread, and goes up again
        let beat = CGFloat(time.truncatingRemainder(dividingBy: 3.2))
        let up = beat < 0.3 ? 1 - beat / 0.3 : ((beat - 2.5) / 0.3).clamped(0, 1)
        let isAlone = pressedAt == nil && time > awayUntil
        finger.isHidden = !isAlone
        finger.center = CGPoint(x: tip.x + up * 22, y: tip.y + up * 16)
        for (index, ring) in rings.enumerated() {
            let age = beat - 0.3 - CGFloat(index) * 0.5, size = (14 + age * 66) / 40
            ring.alpha = isAlone && (0...1).contains(age) ? 1 - age : 0
            if ring.alpha > 0 { ring.transform = .init(scaleX: size, y: size) }
        }
        let size: CGFloat = pressedAt != nil ? 0.92 : isAlone ? 0.96 + 0.04 * up : 1
        icon.transform = .init(scaleX: size, y: size)
        if let since = pressedAt, time - since > 0.45 { pressedAt = nil; goAway() }
    }

    override func down(_ p: CGPoint) {
        guard time > awayUntil, icon.frame.insetBy(dx: -24, dy: -24).contains(p) else { return }
        pressedAt = time
    }

    override func up(_ p: CGPoint) { pressedAt = nil }

    /// As a game that is being left: that is where to go.
    private func goAway() {
        tap(.medium)
        let away = CAKeyframeAnimation(keyPath: "transform")
        let small = CATransform3DScale(CATransform3DMakeTranslation(0, H - below, 0), 0.2, 0.2, 1)
        away.values = [CATransform3DIdentity, small, small, CATransform3DIdentity].map { NSValue(caTransform3D: $0) }
        away.keyTimes = [0, 0.35, 0.6, 1]
        away.duration = 1.3
        awayUntil = time + 1.3
        icon.layer.add(away, forKey: "away")
    }
}
