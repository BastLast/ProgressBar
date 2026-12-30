import UIKit

/// Stretch the bar with two fingers.
final class StretchBar: Level {
    override func build() {
        let sign = add(symbol("arrow.left.and.right", 50, paint.fill), W / 2, below)
        idle(sign) { .init(scaleX: 1 + CGFloat(1 - cos($0 * 2 * .pi / 1.8)) * 0.12, y: 1) }
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(stretch)))
    }

    @objc private func stretch(_ pinch: UIPinchGestureRecognizer) {
        switch pinch.state {
        // How much further apart the fingers end up: from a thumb's width to most of the screen
        case .began, .changed: if question == nil { filled = Double(pinch.scale - 1) / 1.5 * 100 }
        default: filled = 0
        }
    }
}
