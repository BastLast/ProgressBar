import UIKit

/// The screen is only a sticker laid on the real level: peel it off by the corner that curls up.
final class Sticker: Level {
    private let sheet = UIView(), flap = Shape(), shade = Shape(), grip = Grip()
    private let mask63 = CAShapeLayer()
    private var pulled: CGFloat = 40, isPeeling = false, sheetFrame = CGRect.zero

    override func build() {
        // What lies under it is already won
        bar.set(100, animated: false)
        // Clear of the way back to the menu
        sheetFrame = CGRect(x: 48, y: 14, width: W - 96, height: H - 28)
        sheet.frame = sheetFrame
        sheet.backgroundColor = paint.ground
        sheet.layer.borderColor = paint.line.cgColor
        sheet.layer.borderWidth = 2
        sheet.isUserInteractionEnabled = false
        let copy = Text(String(place), Fonts.heavy(100), paint.ink, kern: -4).fit(), track = Bar(paint).sized(barWidth, 16)
        let button = Key("+", paint)
        for (view, y) in [(copy, number.center.y), (track, barY), (button, below)] as [(UIView, CGFloat)] {
            sheet.addSubview(view)
            view.at(W / 2 - 48, y - 14)
            view.isAccessibilityElement = false
        }
        addSubview(sheet)
        sheet.layer.mask = mask63
        shade.shape.fillColor = paint.ink.withAlphaComponent(0.25).cgColor
        flap.shape.fillColor = paint.pale.cgColor
        flap.shape.strokeColor = paint.ground.cgColor
        flap.shape.lineWidth = 2
        addSubview(shade)
        addSubview(flap)
        grip.sized(150, 150).named("corner")
        add(grip, sheetFrame.maxX - 45, sheetFrame.maxY - 45)
        grip.onMove = { [unowned self] _, finger in
            self.pulled = ((self.sheetFrame.maxX - finger.x) + max(0, self.sheetFrame.maxY - finger.y)).clamped(40, self.far)
            self.lay()
        }
        grip.onEnd = { [unowned self] _, _, _ in
            if self.pulled > self.W * 0.55 { self.isPeeling = true; Sounds.shared.play(.peel); self.grip.isUserInteractionEnabled = false; self.tap(.medium) }
        }
        lay()
    }

    /// Pulled that far, nothing of the sheet is left.
    private var far: CGFloat { sheetFrame.width + sheetFrame.height + 20 }

    /// The button is printed: pressing it only makes the sheet buckle.
    override func down(_ p: CGPoint) { pulled = max(pulled, 110); sheet.hop(4, 0.2) }

    override func tick(_ dt: Double) {
        if isPeeling {
            pulled += CGFloat(dt) * 2600
            if pulled >= far { sheet.isHidden = true; flap.isHidden = true; shade.isHidden = true; filled = 100 }
        } else if !grip.isHeld {
            let rest = 44 + CGFloat(max(0, sin(time * 2.4))) * 22
            pulled += (rest - pulled) * CGFloat(min(1, dt * 5))
        }
        lay()
    }

    /// The sheet is folded along a line at 45 degrees: x + y = the far corner less what was pulled.
    private func lay() {
        let box = CGRect(origin: .zero, size: sheetFrame.size), sum = box.width + box.height - pulled
        let corners = [CGPoint.zero, CGPoint(x: box.maxX, y: 0), CGPoint(x: box.maxX, y: box.maxY), CGPoint(x: 0, y: box.maxY)]
        var kept: [CGPoint] = [], folded: [CGPoint] = []
        for (index, a) in corners.enumerated() {
            let b = corners[(index + 1) % 4], da = a.x + a.y - sum, db = b.x + b.y - sum
            if da <= 0 { kept.append(a) } else { folded.append(a) }
            if (da <= 0) != (db <= 0) {
                let share = da / (da - db), cross = CGPoint(x: a.x + (b.x - a.x) * share, y: a.y + (b.y - a.y) * share)
                kept.append(cross)
                folded.append(cross)
            }
        }
        func outline(_ points: [CGPoint], _ move: (CGPoint) -> CGPoint) -> CGPath {
            let path = UIBezierPath()
            for (index, point) in points.map(move).enumerated() { if index == 0 { path.move(to: point) } else { path.addLine(to: point) } }
            if !points.isEmpty { path.close() }
            return path.cgPath
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mask63.path = outline(kept) { $0 }
        CATransaction.commit()
        // Mirrored across the fold, in the coordinates of the screen
        let shift = sheetFrame.origin
        flap.shape.path = outline(folded) { CGPoint(x: sum - $0.y, y: sum - $0.x) + shift }
        shade.shape.path = outline(folded) { CGPoint(x: sum - $0.y, y: sum - $0.x) + shift + CGPoint(x: -7, y: -5) }
    }
}
