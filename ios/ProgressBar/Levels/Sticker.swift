import UIKit

/// The level is only printed on a poster, pinned on a wall of bricks: one pin has fallen, and that corner curls up. Peel
/// it off. Under it, the bar is already full.
///
/// HARDCORE: there are three posters, one over the other, and each has lost another pin. Whoever pulls a corner that is
/// pinned tears it.
final class Sticker: Level {
    private lazy var sheets = (0..<hard(1, 3)).map { Poster(self, sheetFrame, isLast: $0 == 0) }
    private let flap = Shape(), shade = Shape(), glue = UIView(), grip = Grip()
    private let cut = CAShapeLayer(), cutGlue = CAShapeLayer()
    private var pulled: CGFloat = 40, isPeeling = false, sheetFrame = CGRect.zero
    /// The corners that hold by nothing, from the poster on top: which way each is from the middle.
    private(set) lazy var loose: [CGPoint] = isHard ? [CGPoint(x: 1, y: 1), CGPoint(x: -1, y: 1), CGPoint(x: 1, y: -1)].shuffled() : [CGPoint(x: 1, y: 1)]
    private(set) var gone = 0
    private var corner: CGPoint { loose[min(gone, loose.count - 1)] }
    private var tugged: CGPoint?
    override var fuse: Double { 25 }

    override func build() {
        // What lies under it is already won
        bar.set(100, animated: false)
        let wall = Scenery(self), pale = wall.shade(0.07)
        wall.box(-3000, -3000, 3000, 3000, wall.shade(0.17))
        wall.piece(stroke: pale, width: 3) { path in
            var y = wall.top - 31, row = 0
            while y < wall.low + 60 {
                path.line(-W, y, W, y)
                for x in stride(from: -W - 30 + CGFloat(row % 2) * 30, to: W, by: 60) { path.line(x, y, x, y + 25) }
                y += 25
                row += 1
            }
        }
        for halo in 1...4 { wall.line(-barWidth / 2, 0, barWidth / 2, 0, paint.fill.withAlphaComponent(0.13), 18 + CGFloat(halo) * 13) }
        // Clear of the way back to the menu
        sheetFrame = CGRect(x: 48, y: 14, width: W - 96, height: H - 28)
        for sheet in sheets { addSubview(sheet.view) }
        shade.shape.fillColor = paint.ground.withAlphaComponent(0.45).cgColor
        flap.shape.fillColor = paint.ink.over(paint.ground, 0.62).cgColor
        flap.shape.strokeColor = paint.ground.cgColor
        flap.shape.lineWidth = 2.5
        // The glue it was put up with, along the fold
        for smear in 1...9 { glue.line(-900, CGFloat(smear) * 26, 900, CGFloat(smear) * 26, paint.ink.over(paint.ground, 0.54), 9) }
        let back = UIView().sized(W, H)
        back.isUserInteractionEnabled = false
        back.addSubview(glue)
        back.layer.mask = cutGlue
        addSubview(shade)
        addSubview(flap)
        addSubview(back.at(W / 2, H / 2))
        grip.sized(150, 150).named("corner")
        addSubview(grip)
        grip.onMove = { [unowned self] _, finger in
            let finger = self.turned(finger)
            self.pulled = ((self.sheetFrame.maxX - finger.x) + max(0, self.sheetFrame.maxY - finger.y)).clamped(40, self.far)
            self.lay()
        }
        grip.onEnd = { [unowned self] _, _, _ in
            if self.pulled > self.W * 0.55 { self.isPeeling = true; Sounds.shared.play(.peel); self.grip.isUserInteractionEnabled = false; self.tap(.medium) }
        }
        next()
        lay()
    }

    /// The poster on top is the one to peel.
    private func next() {
        sheets.last?.view.layer.mask = cut
        sheets.last?.pin(but: corner)
        pulled = 40
        grip.isUserInteractionEnabled = true
        grip.center = turned(CGPoint(x: sheetFrame.maxX - 45, y: sheetFrame.maxY - 45))
    }

    /// As if the loose corner were the one at the bottom right, and back.
    private func turned(_ p: CGPoint) -> CGPoint { CGPoint(x: corner.x > 0 ? p.x : W - p.x, y: corner.y > 0 ? p.y : sheetFrame.minY + sheetFrame.maxY - p.y) }

    /// Pulled that far, nothing of the sheet is left.
    private var far: CGFloat { sheetFrame.width + sheetFrame.height + 20 }

    /// The button is printed: pressing it only makes the sheet buckle.
    override func down(_ p: CGPoint) {
        guard let sheet = sheets.last, !isPeeling else { return }
        sheet.view.hop(4, 0.2)
        sheet.gladness = 1
        guard isHard else { pulled = max(pulled, 110); return }
        if [CGPoint(x: 1, y: 1), CGPoint(x: -1, y: 1), CGPoint(x: 1, y: -1), CGPoint(x: -1, y: -1)].contains(where: { p.distance(to: CGPoint(x: $0.x > 0 ? sheetFrame.maxX : sheetFrame.minX, y: $0.y > 0 ? sheetFrame.maxY : sheetFrame.minY)) < 80 }) { tugged = p }
    }

    override func move(_ p: CGPoint) { if let from = tugged, p.distance(to: from) > 26 { Sounds.shared.play(.slice); fall() } }
    override func up(_ p: CGPoint) { tugged = nil }

    override func tick(_ dt: Double) {
        guard let sheet = sheets.last else { return }
        if isPeeling {
            pulled += CGFloat(dt) * 2600
            if pulled >= far {
                sheet.view.removeFromSuperview()
                sheets.removeLast()
                gone += 1
                isPeeling = false
                if sheets.isEmpty { [flap, shade, glue].forEach { $0.isHidden = true }; filled = 100; return }
                next()
            }
        } else if !grip.isHeld {
            let rest = 44 + CGFloat(max(0, sin(time * 2.4))) * 22
            pulled += (rest - pulled) * CGFloat(min(1, dt * 5))
        }
        sheets.last?.live(dt, isWorried: grip.isHeld && pulled > 170)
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
        let shift = sheetFrame.origin
        func outline(_ points: [CGPoint], _ move: (CGPoint) -> CGPoint) -> CGPath {
            let path = UIBezierPath()
            for (index, point) in points.map(move).enumerated() { if index == 0 { path.move(to: point) } else { path.addLine(to: point) } }
            if !points.isEmpty { path.close() }
            return path.cgPath
        }
        // Mirrored across the fold, in the coordinates of the screen
        func over(_ p: CGPoint) -> CGPoint { turned(CGPoint(x: sum - p.y, y: sum - p.x) + shift) }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        cut.path = outline(kept) { self.turned($0 + shift) - shift }
        cutGlue.path = outline(folded, over)
        CATransaction.commit()
        flap.shape.path = outline(folded, over)
        shade.shape.path = outline(folded) { over($0) + CGPoint(x: -8 * self.corner.x, y: -6 * self.corner.y) }
        glue.center = turned(CGPoint(x: box.maxX - pulled / 2, y: box.maxY - pulled / 2) + shift)
        glue.transform = .init(rotationAngle: atan2(-corner.y, -corner.x) - .pi / 2)
    }
}
