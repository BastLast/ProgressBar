import UIKit

/// A card that turns over, with what it is worth on its face and a lattice on its back.
final class PlayingCard: UIView {
    private let face = UIView(), back = UIView(), figure: Text
    private var corners: [Text] = []

    /// Its figure is that of the level, or its own.
    init(_ level: Level, _ wide: CGFloat, _ high: CGFloat, _ figure: Text? = nil) {
        let paint = level.paint
        self.figure = figure ?? Text("0", Fonts.heavy(100), paint.ground, kern: -4)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        for side in [back, face] {
            addSubview(side)
            side.box(-wide / 2, -high / 2, wide / 2, high / 2, round: high * 0.1, stroke: paint.ground, width: 6)
            side.box(-wide / 2, -high / 2, wide / 2, high / 2, round: high * 0.1, paint.ink)
        }
        let right = wide / 2 - high * 0.11, low = high / 2 - high * 0.11, inside = back.window(-right, -low, right, low, round: 3)
        inside.backgroundColor = paint.fill
        for x in stride(from: -right - 2 * low, to: right, by: 20) {
            inside.line(x, -low, x + 2 * low, low, paint.ground, 2.5)
            inside.line(x, low, x + 2 * low, -low, paint.ground, 2.5)
        }
        back.box(-right, -low, right, low, round: 3, stroke: paint.ground, width: 2)
        let large = face.group()
        large.addSubview(self.figure.at(0, 0))
        large.transform = .init(scaleX: high * 0.0067, y: high * 0.0067)
        for half in 0...1 {
            let corner = face.group(), one = Text("00", Fonts.heavy(high * 0.125), paint.ground).fit()
            corner.addSubview(one.at(high * 0.15 - wide / 2, high * 0.14 - high / 2))
            corners.append(one)
            corner.disc(high * 0.15 - wide / 2, high * 0.265 - high / 2, high * 0.032, paint.ground)
            corner.transform = .init(rotationAngle: .pi * CGFloat(half))
        }
        show(level.place)
    }

    required init?(coder: NSCoder) { nil }

    func show(_ worth: Int) {
        guard figure.text != String(worth) || corners[0].text != String(worth) else { return }
        corners.forEach { $0.set(String(worth)) }
        if figure.text != String(worth) { figure.set(String(worth)); figure.fit().at(0, 0) }
    }

    /// From its face, 0, to its back, 180.
    func turn(_ degrees: Double) {
        var slant = CATransform3DIdentity
        slant.m34 = -1 / 648
        layer.sublayerTransform = CATransform3DRotate(slant, CGFloat(degrees * .pi / 180), 1, 0, 0)
        face.isHidden = degrees >= 90
        back.isHidden = !face.isHidden
    }
}
