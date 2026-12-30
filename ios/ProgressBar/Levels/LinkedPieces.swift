import UIKit

/// The bar is in five pieces, and each one takes its neighbours along.
final class LinkedPieces: Level {
    private var pieces: [Key] = [], fills: [UIView] = [], on = [false, true, true, true, false], isDone = false
    private var high: CGFloat { min(90, (H - barY) * 0.29) }
    private var line: CGFloat { barY + 29 }
    override var overflow: CGRect { CGRect(x: barLeft, y: line - high / 2, width: barWidth, height: high) }

    override func build() {
        bar.isHidden = true
        let gap = (barWidth + 6) / 5
        for index in 0..<5 {
            let piece = Key("", paint).named("piece\(index)"), fill = UIView()
            piece.sized(gap - 6, high)
            piece.backgroundColor = paint.track
            piece.layer.cornerRadius = 16
            piece.layer.borderColor = paint.ink.cgColor
            piece.accessibilityLabel = String(index + 1)
            piece.onPress = { [unowned self] in self.press(index) }
            fill.sized(gap - 14, high - 8)
            fill.backgroundColor = paint.fill
            fill.layer.cornerRadius = 12
            fill.isUserInteractionEnabled = false
            piece.addSubview(fill)
            fill.at((gap - 6) / 2, high / 2)
            pieces.append(add(piece, barLeft + gap * (CGFloat(index) + 0.5) - 3, line))
            fills.append(fill)
        }
        for index in 0..<5 { show(index) }
        count()
    }

    private func press(_ index: Int) {
        guard !isDone else { return }
        for near in index - 1...index + 1 where on.indices.contains(near) {
            on[near].toggle()
            // From the finger outwards
            UIView.animate(withDuration: 0.3, delay: near == index ? 0 : 0.07, usingSpringWithDamping: 0.65, initialSpringVelocity: 0, options: [.beginFromCurrentState, .allowUserInteraction]) { self.show(near) }
            if near != index { pieces[near].shakeSideways(5) }
        }
        count()
    }

    private func show(_ index: Int) {
        fills[index].transform = on[index] ? .identity : .init(scaleX: 0.001, y: 1)
        pieces[index].accessibilityValue = on[index] ? "100 %" : "0 %"
    }

    private func count() {
        isDone = on.allSatisfy { $0 }
        if isDone { after(0.4) { [unowned self] in self.filled = 100 } } else { filled = Double(on.filter { $0 }.count) * 20 }
    }

    /// The first press of the shortest way to a full bar.
    private var wanted: Int? {
        var best: Int?
        for way in 1..<32 {
            var after = on
            for index in 0..<5 where way >> index & 1 == 1 {
                for near in index - 1...index + 1 where after.indices.contains(near) { after[near].toggle() }
            }
            if after.allSatisfy({ $0 }), way.nonzeroBitCount < (best ?? 63).nonzeroBitCount { best = way }
        }
        return best?.trailingZeroBitCount
    }

    override func tick(_ dt: Double) {
        guard rank >= 2 else { return }
        let next = isDone ? nil : wanted, beat = CGFloat(max(0, sin(time * 6)))
        for (index, piece) in pieces.enumerated() where !piece.isHighlighted {
            piece.transform = index == next ? .init(scaleX: 1 + beat * 0.05, y: 1 + beat * 0.16) : .identity
            piece.layer.borderWidth = index == next ? 4 : 0
        }
    }
}
