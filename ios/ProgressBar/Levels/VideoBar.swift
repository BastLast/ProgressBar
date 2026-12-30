import UIKit

/// The bar is that of a video, and a long one: two quick touches on the right skip ten seconds.
final class VideoBar: Level {
    private let clock = Text("0:00 / 1:40", Fonts.medium(16), .white), icon = Shape(), skip = UIView(), skipped = Text("+10", Fonts.heavy(28), .white)
    private var isPlaying = true, last = -1.0, side = 0.0, isStreak = false, pauseAt: Double?, from: CGPoint?, shown = -1
    private var middle: CGFloat { barY + (H - barY) * 0.4 }

    override func build() {
        // Waiting is a way too: the screen must not go dark meanwhile
        UIApplication.shared.isIdleTimerDisabled = true
        clock.textColor = paint.ink
        clock.textAlignment = .left
        clock.fit()
        clock.bounds.size.width += 20
        add(clock, barLeft + clock.bounds.width / 2, barY + 32)
        icon.shape.fillColor = paint.ink.cgColor
        icon.shape.strokeColor = paint.ink.cgColor
        icon.shape.lineWidth = 6
        add(icon, W / 2, middle)
        drawIcon()
        skip.sized(150, 96)
        skip.backgroundColor = paint.track
        skip.layer.cornerRadius = 48
        skip.isUserInteractionEnabled = false
        skip.alpha = 0
        skipped.textColor = paint.ink
        skip.addSubview(skipped)
        add(skip, W * 0.78, middle)
    }

    private func drawIcon() {
        icon.draw { path in
            if self.isPlaying {
                for x in [-16, 7] as [CGFloat] { path.append(UIBezierPath(rect: CGRect(x: x, y: -20, width: 9, height: 40))) }
            } else {
                path.move(to: CGPoint(x: -14, y: -21))
                path.addLine(to: CGPoint(x: 22, y: 0))
                path.addLine(to: CGPoint(x: -14, y: 21))
                path.close()
            }
        }
    }

    override func down(_ p: CGPoint) {
        from = p
        let half = p.x > W / 2 ? 1.0 : -1.0
        // Once it skips, every touch counts, and there is more time for the next
        if half == side && time - last < (isStreak ? 0.6 : 0.38) {
            pauseAt = nil
            isStreak = true
            show(half)
            filled += 10 * half
        } else {
            isStreak = false
            pauseAt = time + 0.39
        }
        last = time
        side = half
    }

    /// Pulling the bar, as one would: it has no handle.
    override func move(_ p: CGPoint) {
        guard let from, p.distance(to: from) > 24 else { return }
        self.from = nil
        pauseAt = nil
        last = -1
        if abs(from.y - barY) < 44 { shake() }
    }

    override func up(_ p: CGPoint) { from = nil }

    private func show(_ half: Double) {
        skipped.set(half > 0 ? "+10" : "−10")
        skipped.fit().at(75, 48)
        skip.center.x = W * (half > 0 ? 0.78 : 0.22)
        skip.layer.removeAllAnimations()
        skip.alpha = 1
        skip.beat(1.12, 0.2)
        UIView.animate(withDuration: 0.35, delay: 0.25, options: .curveEaseIn) { self.skip.alpha = 0 }
        tap()
    }

    override func tick(_ dt: Double) {
        if let pauseAt, time >= pauseAt {
            self.pauseAt = nil
            isPlaying.toggle()
            drawIcon()
            icon.beat(1.25)
            tap()
        }
        if isPlaying { filled += dt }
        // Stopped, it asks to be started again
        let size = isPlaying ? 1 : 1 + CGFloat(max(0, sin(time * 4))) * 0.1
        icon.transform = .init(scaleX: size, y: size)
        let seconds = Int(filled)
        if seconds != shown {
            shown = seconds
            clock.set("\(seconds / 60):" + String(format: "%02d", seconds % 60) + " / 1:40")
        }
    }
}
