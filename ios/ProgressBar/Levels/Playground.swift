import UIKit

/// What is around the seesaw: a slide, swings that no one is on, grass, and the child at its end.
final class Playground {
    static let grass: CGFloat = 124
    private static let shirt = UIBezierPath.told("M -13 -36 L 13 -36 L 15 -6 L -15 -6 Z")
    private static let cap = UIBezierPath.told("M -17 -55 C -17 -78 17 -78 17 -55 Z")

    private unowned let level: Level
    private let scene: Scenery
    private(set) var child: Picture!
    private var swings: [UIView] = [], tufts: [UIView] = []
    private var life = 0.0, height: CGFloat = 1, isWet = false

    init(_ level: Level, pivot: CGFloat) {
        self.level = level
        scene = Scenery(level)
        scene.center.y = pivot
        child = Picture(level, CGRect(x: -36, y: -82, width: 72, height: 114)) { [unowned self] in self.draw($0) }
    }

    func shade(_ amount: CGFloat) -> UIColor { scene.shade(amount) }

    func raise() {
        let far = shade(0.17), grass = Playground.grass, paint = level.paint
        func told(_ view: UIView, _ path: String, fill: UIColor? = nil, _ stroke: UIColor? = nil, _ width: CGFloat = 0) { view.piece(fill: fill, stroke: stroke, width: width) { $0.append(.told(path)) } }
        let frame = scene.group(-215, grass), slide = scene.group(190, grass)
        told(frame, "M -70 0 L -46 -122 L -22 0 M 52 0 L 76 -122 L 100 0 M -46 -122 L 76 -122", far, 7)
        for x in [-8, 38] as [CGFloat] {
            let swing = frame.group(x, -122)
            for side in [-9, 9] as [CGFloat] { swing.line(side, 0, side, 82, far, 2.5) }
            swing.line(-12, 84, 12, 84, far, 7)
            swings.append(swing)
        }
        told(slide, "M -86 0 L -86 -92 M -58 0 L -58 -92 M -86 -24 L -58 -24 M -86 -48 L -58 -48 M -86 -72 L -58 -72", far, 6)
        told(slide, "M -58 -92 C -20 -84 10 -10 62 -8", far, 12)
        scene.box(-3000, grass, 3000, grass + 3000, shade(0.13))
        var x = 20 - level.W / 2, index = 0
        while x < level.W / 2 {
            let tuft = scene.group(x, grass)
            for blade in -1...1 { tuft.line(CGFloat(blade) * 4, 2, CGFloat(blade) * 7, -9 + CGFloat(abs(blade)) * 3, shade(0.28), 3) }
            tufts.append(tuft)
            x += CGFloat(67 + index * 29 % 41)
            index += 1
        }
        let foot = "M 0 4 L 38 124 L -38 124 Z"
        told(scene, foot, paint.ground, 8)
        told(scene, foot, fill: shade(0.45))
        told(scene, "M -16 62 L 16 62 M -25 92 L 25 92", shade(0.3), 7)
    }

    /// The child from 1, left up there, to -1, back on the ground.
    func live(_ dt: Double, height: CGFloat, isWet: Bool) {
        life += dt
        (self.height, self.isWet) = (height, isWet)
        for (index, swing) in swings.enumerated() { swing.transform = .init(rotationAngle: CGFloat(sin(life * 1.3 + Double(index))) * 0.157) }
        for (index, tuft) in tufts.enumerated() { tuft.transform = CGAffineTransform(a: 1, b: 0, c: CGFloat(sin(life * 1.4 + Double(index))) * 0.2, d: 1, tx: 0, ty: 0) }
        child.redraw()
    }

    private func draw(_ art: Picture) {
        let ink = art.paint.ink, dark = art.paint.ground, isDown = height < -0.3, kick = isDown ? 0 : CGFloat(sin(life * 5)) * 7
        for side in [-1, 1] as [CGFloat] {
            // Holding on, or hands up
            let hand = isWet ? CGPoint(x: side * 12, y: -64) : isDown ? CGPoint(x: side * 26, y: -66 - CGFloat(abs(sin(life * 9 + Double(side)))) * 6) : CGPoint(x: -22, y: -14)
            for (colour, wide) in [(dark, 13), (ink, 7.5)] as [(UIColor, CGFloat)] {
                art.stroke(side * 7, -6, side * 11, 8, colour, wide)
                art.stroke(side * 11, 8, side * (12 + kick), 24, colour, wide)
                art.stroke(side * 12, -31, hand.x, hand.y, colour, wide - 1)
            }
        }
        art.part(Playground.shirt, art.paint.fill, round: 3)
        for stripe in [-27, -16] as [CGFloat] { art.stroke(-13, stripe, 13, stripe, dark, 3.5) }
        art.circle(0, -50, 18, dark)
        art.circle(0, -50, 15, ink)
        for side in [-8, 2] as [CGFloat] { art.circle(side, isDown ? -49 : -47, 2.3, dark) }
        if isDown && !isWet {
            let mouth = UIBezierPath()
            mouth.arc(-3, -44, 6, 0, 180, closed: true)
            art.fill(mouth, dark)
        } else {
            art.stroke(.from(-8, -40) { $0.bend(-3, -44, 2, -40) }, dark, 2.5)
        }
        art.part(Playground.cap, art.shade(0.5), round: 2)
        art.stroke(-14, -53, -27, -51, dark, 9)
        art.stroke(-14, -53, -27, -51, art.shade(0.5), 5)
        art.circle(0, -71, 3, art.paint.fill)
    }
}
