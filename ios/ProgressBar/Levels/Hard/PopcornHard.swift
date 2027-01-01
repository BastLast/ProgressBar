import UIKit

/// What only the HARDCORE version of `Popcorn` has, hung from the rail: how hot the pan is, from 0 to 1. The coloured
/// part is where it pops, up to the mark; the teeth are where it burns.
final class Dial {
    private static let from = 150.0, over = 240.0
    private let needle = UIView(), burns: Double

    init(_ stage: Scenery, _ paint: Paint, pops: Double, burns: Double) {
        self.burns = burns
        let dial = stage.group(216, 46)
        dial.line(0, -40, 0, -28, stage.shade(0.45), 3)
        dial.disc(0, 0, 32, paint.ground)
        dial.disc(0, 0, 28, stage.shade(0.16), stroke: stage.shade(0.62), width: 4)
        dial.arc(19, from: CGFloat(Dial.from + Dial.over * pops), over: CGFloat(Dial.over * (burns - pops)), paint.fill, 7)
        for tooth in 0...3 {
            let angle = CGFloat(Dial.from + Dial.over * (burns + 0.05 + (0.95 - burns) * Double(tooth) / 3)) * .pi / 180
            dial.line(cos(angle) * 15, sin(angle) * 15, cos(angle) * 22, sin(angle) * 22, paint.ink, 3.5)
        }
        for (colour, width) in [(paint.ground, 8), (paint.ink, 3.5)] as [(UIColor, CGFloat)] { needle.line(-5, 0, 18, 0, colour, width) }
        dial.addSubview(needle)
        dial.disc(0, 0, 4.5, paint.ink)
    }

    /// Over the mark, the needle trembles.
    func show(_ heat: Double, _ t: CGFloat) {
        needle.transform = .init(rotationAngle: (CGFloat(Dial.from + Dial.over * heat) + (heat > burns ? sin(t * 50) * 4 : 0)) * .pi / 180)
    }
}
