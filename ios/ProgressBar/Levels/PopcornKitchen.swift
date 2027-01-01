import UIKit

extension Paint {
    /// The colour of a hard grain: never that of a white one, even in the looks that have a single colour.
    var corn: UIColor { fill == ink ? ink.over(ground, 0.5) : fill }
}

/// Around the pan of `Popcorn`: the bar is the rail its tools hang from; below, the stove, and the knob of its fire.
final class Kitchen {
    private let stage: Scenery, paint: Paint, pointer = UIView()
    private var tools: [UIView] = []
    private static let top: CGFloat = 192

    init(_ stage: Scenery, _ paint: Paint) {
        (self.stage, self.paint) = (stage, paint)
        buildStove()
        buildTools()
        buildTub()
        buildCob()
    }

    private var ink: UIColor { stage.shade(1) }
    private var ground: UIColor { stage.shade(0) }

    private func buildStove() {
        let top = Kitchen.top, far = stage.right + 20, low = stage.low + 20
        stage.box(-far, top, far, low, stage.shade(0.1))
        stage.box(-far, top, far, top + 7, stage.shade(0.3))
        for side in [-1, 1] as [CGFloat] { stage.line(side * 262, top + 20, side * 312, top + 20, stage.shade(0.3), 5) }
        stage.box(-196, top + 7, 196, low, stage.shade(0.2))
        if stage.low > 300 {
            // The oven, where the screen is high enough
            stage.box(-160, 262, 160, low + 20, round: 14, stage.shade(0.08))
            stage.line(-140, 248, 140, 248, stage.shade(0.45), 7)
        }
        func knob(_ x: CGFloat, _ radius: CGFloat, _ colour: UIColor, _ pointer: UIView) {
            stage.disc(x, top + 22, radius, colour)
            pointer.line(radius * 0.2, 0, radius * 0.75, 0, ground, radius * 0.24)
            stage.addSubview(pointer.at(x, top + 22))
            pointer.transform = .init(rotationAngle: -130 * .pi / 180)
        }
        for x in [-132, -84, 84, 132] as [CGFloat] { knob(x, 9, stage.shade(0.38), UIView()) }
        stage.disc(-34, top + 30, 2.5, stage.shade(0.5))
        knob(0, 14, ink, pointer)
        let sign = stage.group(36, top + 21)
        sign.piece(fill: paint.fill) { path in
            path.move(to: CGPoint(x: 0, y: -9))
            path.addCurve(to: CGPoint(x: 6, y: 4), controlPoint1: CGPoint(x: 2, y: -4), controlPoint2: CGPoint(x: 7, y: -1))
            path.addCurve(to: CGPoint(x: -6, y: 4), controlPoint1: CGPoint(x: 5, y: 9), controlPoint2: CGPoint(x: -5, y: 9))
            path.addCurve(to: CGPoint(x: -3, y: -3), controlPoint1: CGPoint(x: -6, y: 1), controlPoint2: CGPoint(x: -3, y: 0))
            path.addCurve(to: CGPoint(x: 0, y: -9), controlPoint1: CGPoint(x: -1, y: -3), controlPoint2: CGPoint(x: 0, y: -6))
        }
        // The burner, and what the pan stands on
        stage.box(-118, top - 7, 118, top + 1, round: 4, stage.shade(0.45))
        for x in [-128, 128] as [CGFloat] { stage.piece(stroke: stage.shade(0.3), width: 6) { $0.chain([(x, top), (x, 161), (x * 0.84, 161)]) } }
    }

    /// A ladle, a slice and a glove.
    private func buildTools() {
        let grey = stage.shade(0.45)
        tools = [34 - stage.reach, 72 - stage.reach, stage.reach - 40].map { stage.group($0, 0) }
        for tool in tools { tool.line(0, 2, 0, 16, grey, 3) }
        tools[0].line(0, 20, 0, 62, grey, 5)
        tools[0].piece(fill: grey) { path in
            path.move(to: CGPoint(x: -14, y: 62))
            path.addLine(to: CGPoint(x: 14, y: 62))
            path.addCurve(to: CGPoint(x: -14, y: 62), controlPoint1: CGPoint(x: 14, y: 84), controlPoint2: CGPoint(x: -14, y: 84))
        }
        tools[1].line(0, 20, 0, 52, grey, 5)
        tools[1].box(-11, 52, 11, 82, round: 4, grey)
        for slot in [-6, 0, 6] as [CGFloat] { tools[1].line(slot, 59, slot, 74, ground, 2.5) }
        tools[2].piece(fill: paint.fill, stroke: paint.fill, width: 4) { path in
            path.move(to: CGPoint(x: -13, y: 18))
            path.addLine(to: CGPoint(x: 13, y: 18))
            path.addLine(to: CGPoint(x: 13, y: 56))
            path.addCurve(to: CGPoint(x: -9, y: 56), controlPoint1: CGPoint(x: 13, y: 74), controlPoint2: CGPoint(x: -9, y: 74))
            path.addLine(to: CGPoint(x: -10, y: 50))
            path.addCurve(to: CGPoint(x: -13, y: 36), controlPoint1: CGPoint(x: -22, y: 54), controlPoint2: CGPoint(x: -24, y: 42))
            path.close()
        }
        tools[2].line(-13, 28, 13, 28, ground, 3)
    }

    /// What it is all for: a striped tub, still empty.
    private func buildTub() {
        let tub = stage.group(-252, Kitchen.top)
        tub.piece(fill: ink, stroke: ground, width: 8) { $0.chain([(-30, -72), (30, -72), (21, 0), (-21, 0)], closed: true) }
        tub.facet(paint.fill == paint.ink ? stage.shade(0.3) : ink, (-30, -72), (30, -72), (21, 0), (-21, 0))
        for stripe in [-1, 0, 1] as [CGFloat] { tub.facet(paint.fill, (stripe * 21 - 5.5, -72), (stripe * 21 + 5.5, -72), (stripe * 15 + 4, 0), (stripe * 15 - 4, 0)) }
        tub.line(-31, -72, 31, -72, ground, 7)
        tub.line(-31, -72, 31, -72, stage.shade(0.8), 4)
    }

    /// Where the grains come from.
    private func buildCob() {
        let cob = stage.group(272, Kitchen.top)
        cob.transform = .init(rotationAngle: 14 * .pi / 180)
        let grains = cob.window(-15, -78, 15, 2, round: 15)
        grains.box(-15, -78, 15, 2, paint.corn)
        for row in 0...5 { grains.line(-20, CGFloat(row) * 11 - 66, 20, CGFloat(row) * 11 - 66, ground, 2) }
        for row in [-9, 0, 9] as [CGFloat] { grains.line(row, -80, row, 0, ground, 2) }
        func leaves(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -2, y: 0))
            path.addCurve(to: CGPoint(x: -20, y: -48), controlPoint1: CGPoint(x: -22, y: -6), controlPoint2: CGPoint(x: -24, y: -32))
            path.addCurve(to: CGPoint(x: 2, y: -8), controlPoint1: CGPoint(x: -10, y: -38), controlPoint2: CGPoint(x: 0, y: -24))
            path.addCurve(to: CGPoint(x: 22, y: -44), controlPoint1: CGPoint(x: 4, y: -26), controlPoint2: CGPoint(x: 12, y: -36))
            path.addCurve(to: CGPoint(x: 6, y: 0), controlPoint1: CGPoint(x: 24, y: -24), controlPoint2: CGPoint(x: 20, y: -6))
            path.close()
        }
        cob.piece(stroke: ground, width: 6, leaves)
        cob.piece(fill: stage.shade(0.5), leaves)
    }

    /// From 0, shut, to 1, towards the flame.
    func turn(_ share: CGFloat) { pointer.transform = .init(rotationAngle: (-130 + 130 * share) * .pi / 180) }

    func swing(_ t: CGFloat) {
        for (index, tool) in tools.enumerated() { tool.transform = .init(rotationAngle: sin(t * 1.5 + CGFloat(index) * 1.3) * 0.052) }
    }
}
