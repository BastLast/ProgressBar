import UIKit

/// The game has no bar left: it has been hiding one above the screen, which comes down with the finger. It is the front of
/// the awning of an ice cream stall: see `IceAwning`.
///
/// In the hard version the awning rolls up again, twice, and must never be down when the wind blows.
final class HiddenBar: Level {
    private var from: CGPoint?
    private lazy var awning = IceAwning(self, behind: true)
    private var pulled: CGFloat = 0
    override var edges: UIRectEdge { .top }
    override var overflow: CGRect { bar.frame }
    override var fuse: Double { 30 }

    /// In the hard version: how many times it was pulled, and when it rolls up.
    private var pulls = 0, isDown = false
    /// The wind: how often, and for how long it is calm, then about to blow.
    private static let every = 4.2, calm = 2.3, warning = 0.7
    private var weather: Double { time.truncatingRemainder(dividingBy: HiddenBar.every) }
    /// Seconds before the wind blows again; less than 0, it does.
    var calmFor: Double { HiddenBar.calm + HiddenBar.warning - weather }

    override func build() {
        bar.set(100, animated: false)
        bar.center.y = -30
        live(0)
    }

    override func down(_ p: CGPoint) {
        guard !isDown else { return }
        from = p.y < 56 ? p : nil
        if from == nil { awning.tug = 1 }
    }

    override func move(_ p: CGPoint) {
        guard let from else { return }
        pulled = p.y - from.y
        bar.center.y = min(barY, -30 + pulled * 1.2)
        if pulled * 1.2 - 30 >= barY * 0.8 { land() }
    }

    override func up(_ p: CGPoint) {
        guard from != nil else { return }
        from = nil
        if pulled > 60 { land() } else { UIView.animate(withDuration: 0.2) { self.bar.center.y = -30 } }
    }

    private func land() {
        from = nil
        isDown = true
        UIView.animate(withDuration: 0.15) { self.bar.center.y = self.barY }
        if isHard && calmFor < 0 { fall(); return }
        pulls += 1
        after(0.2) { [unowned self] in
            guard self.isHard && self.pulls < 3 else { self.filled = 100; return }
            self.filled = Double(self.pulls) * 100 / 3
            self.bar.set(100, animated: false)
            self.after(0.7) { [unowned self] in self.rollUp() }
        }
    }

    /// Its spring is worn out.
    private func rollUp() {
        isDown = false
        UIView.animate(withDuration: 0.2) { self.bar.center.y = -30 }
    }

    override func tick(_ dt: Double) { live(dt) }
    override func advance(_ dt: Double) { super.advance(dt); if isEnded { live(dt) } }

    private func live(_ dt: Double) {
        if isHard { awning.wind = weather < HiddenBar.calm ? 0 : calmFor > 0 ? 0.35 : 1 }
        // As it is seen, while it slides
        let y = bar.layer.presentation()?.position.y ?? bar.center.y
        awning.edge = max(bar.center.y == barY ? y : min(y, bar.center.y), -40) - barY
        awning.step(dt)
    }
}
