import UIKit

/// Let go of the slider where the bar is full, which is not at its end.
final class SliderStop: Level {
    private static let peak = 0.8
    private let thumb = Grip()
    private var value = 0.0

    override func build() {
        let long: CGFloat = 320, left = W / 2 - long / 2
        let track = add(Bar(paint).sized(long, 16), W / 2, below)
        track.isAccessibilityElement = false
        thumb.sized(70, 70).named("thumb")
        let dot = UIView(frame: CGRect(x: 15, y: 15, width: 40, height: 40))
        dot.backgroundColor = paint.fill
        dot.layer.cornerRadius = 20
        dot.isUserInteractionEnabled = false
        thumb.addSubview(dot)
        thumb.isAccessibilityElement = true
        thumb.accessibilityLabel = text("slider")
        add(thumb, left, below)
        thumb.onMove = { [unowned self] centre, _ in
            self.thumb.center.x = centre.x.clamped(left, left + long)
            let position = Double((self.thumb.center.x - left) / long)
            track.set(position * 100)
            self.value = position > SliderStop.peak ? 100 - 100 * (position - SliderStop.peak) : 100 * position / SliderStop.peak
            self.bar.set(self.value)
        }
        // A finger is not that precise: almost full is full
        thumb.onEnd = { [unowned self] _, _, _ in self.filled = self.value >= 98 ? 100 : self.value }
    }
}
