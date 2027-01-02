import UIKit

/// The button is no button, it is the piece missing from the bar: drag it into the hole. See `GapBridge` for who waits
/// for it.
///
/// In the hard version the hole slides from side to side. Let go of beside it, the piece falls in the river.
final class MissingPiece: Level {
    override var overflow: CGRect { CGRect(x: barLeft, y: barY - 24, width: barWidth, height: 48) }
    override var fuse: Double { 20 }
    private lazy var bridge = GapBridge(self, behind: true)
    private let piece = Grip()
    private var run = 0.0
    /// How far the middle of the hole is from that of the bar; how far it goes, and how fast at most, in the hard version.
    private(set) var swing: CGFloat = 0
    private static let far: CGFloat = 150, speed: CGFloat = 80
    private static let crossing = 0.9

    override func build() {
        bar.isHidden = true
        let hole: CGFloat = 122
        bridge.half = hole / 2
        bridge.home = below - barY
        bridge.step(0)
        piece.sized(hole, 48).named("piece")
        piece.backgroundColor = paint.fill
        piece.layer.cornerRadius = 7
        piece.isAccessibilityElement = true
        piece.accessibilityLabel = "+"
        let plus = Text("+", Fonts.heavy(22), paint.onFill).fit()
        piece.addSubview(plus)
        plus.at(hole / 2, 24)
        add(piece, W / 2, below)
        let home = piece.center
        piece.onStart = { [unowned self] _ in
            self.piece.hop()
            self.bridge.glow = 1
        }
        piece.onEnd = { [unowned self] centre, _, _ in
            let gap = CGPoint(x: self.W / 2 + self.swing, y: self.barY)
            let fits = self.isHard ? abs(centre.x - gap.x) < 32 && abs(centre.y - gap.y) < 48 : centre.distance(to: gap) < 48
            if self.isHard && !fits && abs(centre.y - gap.y) < 48 {
                self.bridge.splash = 1
                self.piece.isHidden = true
                self.fall()
                return
            }
            UIView.animate(withDuration: 0.16) { self.piece.center = fits ? gap : home }
            guard fits else { return }
            plus.isHidden = true
            self.piece.isUserInteractionEnabled = false
            self.bridge.isFitted = true
            self.tap()
            self.after(0.16) { [unowned self] in self.piece.isHidden = true }
        }
    }

    override func tick(_ dt: Double) {
        if isHard && !bridge.isFitted { swing = CGFloat(cos(time * Double(MissingPiece.speed / MissingPiece.far))) * MissingPiece.far }
        if bridge.isFitted { run += dt / MissingPiece.crossing }
        bridge.gap = swing
        bridge.gone = CGFloat(min(1, run))
        bridge.step(dt)
        if run >= 1 { filled = 100 }
    }

    override func advance(_ dt: Double) { super.advance(dt); if isEnded { bridge.step(dt) } }
}
