import CoreHaptics
import UIKit

/// The piece of bar lies on the glass of a photocopier, and the frame is the sheet that comes out of it: copy the one
/// and paste it in the other, with the menu of the phone, until it is long enough. Each copy flies up to the bar.
final class CopyPaste: Level {
    override var whenLeft: WhenLeft { .burns }
    override var fuse: Double { 75 }
    private static let piece = "██████████", pieces = 2, lid: CGFloat = 26, lasts = 0.45
    private let frameToFill = UITextField()
    private let stage = UIView(), machine = UIView(), lid = Shape(), pad = Shape(), light = UIView(), start = UIView(), copy = UIView()
    private var lamps: [Shape] = []
    /// Where the piece and the frame are, seen from the middle of the bar.
    private var original = CGRect.zero, sheet = CGRect.zero
    /// Seconds since the last copy, and since the machine was pressed for nothing.
    private var copied = 9.0, pressed = 9.0, clock = 0.0

    /// The ink, laid that much over the ground.
    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    override func build() {
        let piece = UITextView()
        piece.isEditable = false
        piece.isScrollEnabled = false
        piece.backgroundColor = .clear
        piece.text = CopyPaste.piece
        piece.font = Fonts.heavy(26)
        piece.textColor = paint.fill
        piece.tintColor = paint.ink
        piece.textContainer.maximumNumberOfLines = 1
        piece.named("piece")
        let size = piece.sizeThatFits(CGSize(width: 400, height: 64))
        piece.sized(size.width + 4, size.height)
        frameToFill.sized(size.width * 2 + 8, 64)
        frameToFill.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 10))
        frameToFill.leftViewMode = .always
        frameToFill.font = Fonts.heavy(26)
        frameToFill.textColor = paint.fill
        frameToFill.tintColor = paint.ink
        // The keyboard would cover the level, and has nothing to do here
        frameToFill.inputView = UIView()
        frameToFill.inputAssistantItem.leadingBarButtonGroups = []
        frameToFill.inputAssistantItem.trailingBarButtonGroups = []
        frameToFill.accessibilityLabel = text("frame")
        frameToFill.named("frame")
        frameToFill.addTarget(self, action: #selector(changed), for: .editingChanged)
        let row = row([piece, frameToFill], gap: 28, y: below, width: barWidth - 60)
        stage.isUserInteractionEnabled = false
        insertSubview(stage.at(W / 2, barY), belowSubview: bar)
        original = stage.convert(piece.bounds, from: piece)
        original = CGRect(x: original.minX, y: original.midY - 32, width: original.width, height: 64)
        sheet = stage.convert(frameToFill.bounds, from: frameToFill)
        bringSubviewToFront(row)
        buildTray()
        buildMachine()
        copy.backgroundColor = paint.fill
        copy.isHidden = true
        stage.addSubview(copy)
        live(0)
    }

    /// What holds the sheet as it comes out.
    private func buildTray() {
        let y = sheet.maxY + 11, left = original.maxX, right = sheet.maxX
        stage.piece(stroke: shade(0.22), width: 9) { [sheet] path in
            for x in [sheet.minX + 66, right - 52] { path.line(x, y, x, y + 42) }
            path.line(sheet.minX + 40, y + 42, right - 26, y + 42)
        }
        stage.piece(stroke: shade(0.34), width: 9) { path in
            path.line(left, y, right + 4, y)
            path.addQuadCurve(to: CGPoint(x: right + 19, y: y - 17), controlPoint: CGPoint(x: right + 19, y: y))
        }
        // The sheet goes on under the machine
        stage.piece(fill: shade(0.1), stroke: shade(0.34), width: 2) { [sheet] in $0.box(left, sheet.minY, right, sheet.maxY, 11) }
    }

    private func buildMachine() {
        let left = original.minX - 20, right = original.maxX + 9, top = original.minY - 12, bottom = original.maxY + 12
        stage.addSubview(machine)
        for (shape, colour) in [(lid, shade(0.3)), (pad, shade(0.62))] {
            shape.shape.fillColor = colour.cgColor
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = 6
            machine.addSubview(shape)
        }
        machine.piece(fill: paint.ground) { $0.box(left - 2, top - 7, right + 2, bottom + 50, 15) }
        machine.piece(fill: shade(0.26)) { $0.box(left, top - 5, right, bottom + 48, 13) }
        machine.piece(fill: shade(0.42)) { $0.box(left, top - 5, right, bottom + 5, 13) }
        machine.piece(fill: paint.ground) { $0.box(left + 9, top + 4, right - 9, bottom - 4, 7) }
        // It goes back and forth under the piece
        machine.addSubview(light)
        for halo in [27, 18, 9] as [CGFloat] { light.piece(stroke: paint.ink.withAlphaComponent(0.16), width: halo) { $0.line(0, top + 9, 0, bottom - 9) } }
        light.piece(stroke: paint.ink, width: 3.5) { $0.line(0, top + 9, 0, bottom - 9) }
        for lamp in 0..<CopyPaste.pieces {
            let x = left + 22 + CGFloat(lamp) * 20
            lamps.append(machine.piece(fill: paint.ground) { $0.box(x - 5.5, bottom + 21.5, x + 5.5, bottom + 32.5, 3) })
        }
        machine.addSubview(start.at(right - 26, bottom + 27))
        start.piece(fill: paint.fill) { $0.disc(0, 0, 12) }
    }

    @objc private func changed() {
        let before = filled
        filled = Double((frameToFill.text ?? "").filter { $0 == CopyPaste.piece.first }.count) * 100 / Double(CopyPaste.piece.count * CopyPaste.pieces)
        if filled > before { copied = 0; fly(from: before) }
        if isWon { endEditing(true) }
    }

    /// Up to the part of the bar that it fills.
    private func fly(from before: Double) {
        let wide = barWidth / CGFloat(CopyPaste.pieces), x = -barWidth / 2 + barWidth * CGFloat(before) / 100 + wide / 2
        copy.isHidden = false
        copy.bounds.size = CGSize(width: 180, height: 28)
        copy.center = CGPoint(x: sheet.minX + 100, y: sheet.midY)
        UIView.animate(withDuration: 0.34, delay: 0, options: .curveEaseInOut, animations: {
            self.copy.bounds.size = CGSize(width: wide, height: 16)
            self.copy.center = CGPoint(x: x, y: 0)
        }, completion: { _ in self.copy.isHidden = true })
    }

    override func down(_ p: CGPoint) { if pressed > CopyPaste.lasts { pressed = 0 } }

    override func advance(_ dt: Double) { super.advance(dt); if isWon { live(dt) } }
    override func tick(_ dt: Double) { live(dt) }

    private func live(_ dt: Double) {
        clock += dt
        copied += dt
        pressed += dt
        let busy = min(copied, pressed), isBusy = busy < CopyPaste.lasts
        let left = original.minX - 20, right = original.maxX + 9, top = original.minY - 12
        // It works hard at it, and its lid claps
        machine.transform = .init(translationX: isBusy ? CGFloat(sin(busy * 70)) * 1.5 : 0, y: 0)
        let clap = isBusy ? CGFloat(sin(busy / CopyPaste.lasts * .pi)) : 0
        let high = min(70, top - CopyPaste.lid) * (1 - clap * 0.55) + CGFloat(sin(clock * 1.6)) * 1.5
        func open(_ shape: Shape, _ inside: CGFloat, _ spread: CGFloat, _ y: CGFloat, _ high: CGFloat) {
            shape.draw { $0.chain([(left + inside, y), (left + inside - spread, y - high), (right - inside + spread, y - high), (right - inside, y)], closed: true) }
        }
        open(lid, 6, 13, top, high)
        open(pad, 19, 10, top - 5, high - 12)
        let way = CGFloat(isBusy ? busy / CopyPaste.lasts : (1 - cos(clock * 1.5)) / 2)
        light.transform = .init(translationX: left + 19 + (right - left - 38) * way, y: 0)
        start.transform = busy < 0.15 ? .init(scaleX: 0.83, y: 0.83) : .identity
        for (index, lamp) in lamps.enumerated() { lamp.shape.fillColor = (filled >= Double(index + 1) * 100 / Double(CopyPaste.pieces) ? paint.fill : paint.ground).cgColor }
    }
}
