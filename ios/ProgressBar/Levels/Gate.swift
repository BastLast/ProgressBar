import UIKit

/// What the padlock of `UnlockedPadlock` holds: a gate, all alone in the middle of a meadow. The path goes round it: nobody
/// ever needed the code. Where the padlock is really locked, the gate has its fence.
final class Gate {
    private static let ground: CGFloat = 258
    private let stage: Scenery, paint: Paint, field: UIView, low: CGFloat
    private let hinge = UIView(), leaf = UIView(), bird = Shape()
    private var half: CGFloat { stage.reach - 22 }

    /// The bar is higher than usual: all is drawn around its middle.
    init(_ stage: Scenery, _ paint: Paint, barAt y: CGFloat, isFenced: Bool) {
        (self.stage, self.paint) = (stage, paint)
        field = stage.group(0, y)
        low = stage.low - y
        buildMeadow(isFenced)
        bird.shape.fillColor = nil
        bird.shape.strokeColor = stage.shade(0.45).cgColor
        bird.shape.lineWidth = 3.5
        field.addSubview(bird)
        // It opens around its left post
        field.addSubview(hinge.at(-half, 0))
        hinge.addSubview(leaf.at(half, 0))
        buildLeaf()
        buildPosts()
    }

    private func buildMeadow(_ isFenced: Bool) {
        let right = stage.right + 10, ground = Gate.ground, low = self.low + 20
        // Hills, and the sun behind them
        field.disc(stage.reach * 0.3, 70, 62, paint.fill.withAlphaComponent(0.6))
        field.piece(fill: stage.shade(0.07)) { path in
            path.move(to: CGPoint(x: -right, y: 130))
            path.bend(-right * 0.5, 60, -right * 0.2, 150, right * 0.2, 120)
            path.bend(right * 0.5, 90, right * 0.8, 150, right, 96)
            path.to(right, low)
            path.to(-right, low)
        }
        field.box(-right, ground - 14, right, low, stage.shade(0.14))
        if isFenced {
            for side in [-1, 1] as [CGFloat] {
                for pale in 0..<4 {
                    let x = side * (stage.reach + 16 + CGFloat(pale) * 22)
                    field.box(x - 8, -6, x + 8, ground + 4, round: 3, stage.shade(0.3))
                    for y in [40, 200] as [CGFloat] { field.line(x - 14, y, x + 14, y, stage.shade(0.3), 8) }
                }
            }
        } else {
            // The path everybody takes
            field.piece(fill: stage.shade(0.3)) { path in
                path.move(to: CGPoint(x: -right, y: ground + 6))
                path.bend(-right * 0.5, ground + 26, right * 0.4, ground + 34, right * 0.86, ground + 14)
                path.bend(right * 0.96, ground + 8, right * 0.98, ground - 4, right * 0.9, ground - 14)
                path.to(right * 0.945, ground - 14)
                path.bend(right * 1.06, ground + 6, right, ground + 22, right * 0.88, ground + 28)
                path.bend(right * 0.4, ground + 54, -right * 0.5, ground + 46, -right, ground + 26)
            }
        }
        field.piece(stroke: stage.shade(0.4), width: 3) { path in
            for (index, share) in ([-0.97, -0.7, -0.42, -0.1, 0.24, 0.56, 0.8] as [CGFloat]).enumerated() {
                for blade in [-1, 0, 1] as [CGFloat] {
                    let x = share * right + blade * 4, lean = blade * 0.5 + (CGFloat(index % 2) - 0.5) * 0.2
                    path.line(x, ground - 10, x + sin(lean * .pi / 2) * 14, ground - 10 - cos(lean) * 15)
                }
            }
        }
    }

    private func buildLeaf() {
        let count = 13, wide = 2 * half / CGFloat(count), ground = Gate.ground
        for plank in 0..<count {
            let x = -half + CGFloat(plank) * wide, mark = CGFloat(plank * 37 % 120)
            leaf.box(x + 2, 12 + CGFloat(plank * 7 % 4), x + wide - 2, ground - 6 - CGFloat(plank * 5 % 7), round: 3, stage.shade(plank % 3 == 1 ? 0.2 : 0.16))
            leaf.line(x + wide * 0.35, 60 + mark, x + wide * 0.35, 90 + mark, stage.shade(0.1), 2.5)
        }
        leaf.line(-half + 8, ground - 32, half - 8, ground - 32, stage.shade(0.3), 13)
        leaf.line(-half + 8, ground - 34, half - 8, 34, stage.shade(0.3), 13)
        for y in [52, ground - 60] { leaf.line(-half - 4, y, -half + 44, y, stage.shade(0.5), 9) }
    }

    private func buildPosts() {
        for side in [-1, 1] as [CGFloat] {
            let post = field.group(side * (stage.reach - 8), 0)
            post.box(-15, -24, 15, Gate.ground + 10, round: 5, paint.ground)
            post.box(-11, -20, 11, Gate.ground + 7, round: 4, stage.shade(0.42))
            post.facet(stage.shade(0.55), (-13, -18), (0, -34), (13, -18))
        }
        // What the padlock hangs from
        field.box(-34, 12, 34, 34, round: 5, paint.ground)
        field.box(-30, 14, 30, 30, round: 4, stage.shade(0.5))
        for x in [-21, 21] as [CGFloat] { field.disc(x, 22, 3, paint.ground) }
    }

    /// Open from 0 to 1. A bird comes this way, for fun.
    func live(_ t: CGFloat, open: CGFloat) {
        hinge.transform = .init(scaleX: 1 - 0.78 * open * open * (3 - 2 * open), y: 1)
        let way = (t / 9).truncatingRemainder(dividingBy: 1), wing = sin(t * 11) * 7
        bird.center = CGPoint(x: -stage.right - 20 + way * (stage.right * 2 + 40), y: -18 + sin(t * 1.3) * 9)
        bird.draw { path in
            path.move(to: CGPoint(x: -13, y: -wing))
            path.addQuadCurve(to: .zero, controlPoint: CGPoint(x: -6, y: -5))
            path.addQuadCurve(to: CGPoint(x: 13, y: -wing), controlPoint: CGPoint(x: 6, y: -5))
        }
    }
}
