import UIKit

/// Far behind the hourglass, under a sun that burns.
final class Desert {
    private unowned let level: Level
    private let rays = UIView()
    init(_ level: Level) { self.level = level }

    func build() {
        let scene = Scenery(level), floor = scene.low - 46
        func told(_ view: UIView, _ path: String, fill: UIColor? = nil, stroke: UIColor? = nil, _ width: CGFloat = 0) { view.piece(fill: fill, stroke: stroke, width: width) { $0.append(.told(path)) } }
        scene.addSubview(rays.at(-245, 66))
        for ray in 0..<12 { let turn = CGFloat(ray) * .pi / 6; rays.line(30 * cos(turn), 30 * sin(turn), 38 * cos(turn), 38 * sin(turn), scene.shade(0.2), 5) }
        scene.disc(-245, 66, 21, scene.shade(0.2))
        let far = scene.group(0, floor)
        told(far, "M 176 0 L 262 -92 L 348 0 Z", fill: scene.shade(0.17))
        told(far, "M 262 -92 L 348 0 L 284 0 Z", fill: scene.shade(0.11))
        told(far, "M -700 0 C -560 -60 -430 -50 -330 -18 C -260 4 -200 -10 -150 0 L 150 0 C 220 -36 300 -44 380 -14 C 480 20 600 -50 700 0 L 700 1300 L -700 1300 Z", fill: scene.shade(0.14))
        for (x, size) in [(-318, 1), (-176, 0.7)] as [(CGFloat, CGFloat)] {
            let cactus = far.group(x, 6)
            told(cactus, "M 0 0 L 0 -66 M 0 -26 L -20 -26 L -20 -46 M 0 -36 L 18 -36 L 18 -56", stroke: scene.shade(0.26), 11)
            cactus.transform = .init(scaleX: size, y: size)
        }
    }

    func live(_ time: Double) { rays.transform = .init(rotationAngle: CGFloat(time) * 0.1) }
}

/// The one who is at the beach in it: each time, where they touch the sand is the origin.
enum Bather {
    private static let canopy = UIBezierPath.told("M -25 0 C -24 -24 24 -24 25 0 Q 17 -5 8 0 Q 0 -5 -8 0 Q -17 -5 -25 0 Z")
    private static let stripe = UIBezierPath.told("M -8 0 C -8 -12 -4 -18 0 -18 C 4 -18 8 -12 8 0 Q 0 -5 -8 0 Z")

    private static func parasol(_ art: Picture, _ x: CGFloat, _ y: CGFloat, _ lean: CGFloat, high: CGFloat = 31) {
        art.at(x, y, turn: lean) {
            art.stroke(0, 2, 0, -high - 3, art.paint.ground, 6)
            art.stroke(0, 2, 0, -high - 3, art.shade(0.6), 3)
            art.at(0, -high) {
                art.stroke(canopy, art.paint.ground, 5)
                art.fill(canopy, art.paint.ink)
                art.fill(stripe, art.shade(0.45))
                art.circle(0, -19, 2.5, art.paint.ink)
            }
        }
    }

    private static func head(_ art: Picture, _ x: CGFloat, _ y: CGFloat, isScared: Bool) {
        let dark = art.paint.ground
        art.circle(x, y, 9.5, dark)
        art.circle(x, y, 7.5, art.paint.ink)
        if isScared {
            for side in [-3, 3] as [CGFloat] { art.circle(x + side, y - 1.5, 1.5, dark) }
            art.circle(x, y + 3.5, 1.8, dark)
        } else {
            // Sunglasses
            art.stroke(x - 5, y - 1.5, x + 5, y - 1.5, dark, 4)
            art.stroke(x - 2, y + 3.5, x + 2, y + 3.5, dark, 1.8)
        }
    }

    private static func layers(_ art: Picture, _ wide: CGFloat, _ draw: (UIColor, CGFloat) -> Void) {
        draw(art.paint.ground, wide + 5)
        draw(art.paint.ink, wide)
    }

    /// Lying in the shade, one foot beating time; the more the glass is turned, the less at ease.
    static func resting(_ art: Picture, _ t: CGFloat, upset: CGFloat) {
        parasol(art, 13, 0, 10 + sin(t * 1.3) * 3 + upset * 16, high: 23)
        let foot = sin(t * 5) * 2
        layers(art, 6) { colour, wide in
            art.stroke(4, -6, -12, -5, colour, wide)
            art.stroke(-12, -5, -19, -13, colour, wide)
            art.stroke(-19, -13, -28, -6 + foot, colour, wide)
        }
        art.stroke(-4, -5.5, -11, -5, art.shade(0.45), 7)
        head(art, 11, -10, isScared: upset > 0.3)
    }

    /// Hung from the parasol, which will do for a parachute.
    static func floating(_ art: Picture, _ t: CGFloat) {
        let kick = sin(t * 8) * 4
        parasol(art, 0, -16, 0)
        layers(art, 5.5) { colour, wide in
            art.stroke(0, -18, 0, -6, colour, wide)
            for side in [-5, 5] as [CGFloat] { art.stroke(0, -6, side + kick, 4, colour, wide) }
            art.stroke(0, -16, 4, -32, colour, wide - 1)
        }
        head(art, -3, -25, isScared: true)
    }

    /// In the neck up to the waist, legs in the void.
    static func stuck(_ art: Picture, _ t: CGFloat) {
        let kick = sin(t * 17) * 7
        layers(art, 6) { colour, wide in
            art.stroke(0, -14, 0, 2, colour, wide)
            art.stroke(0, 2, -4 + kick, 20, colour, wide)
            art.stroke(0, 2, 4 - kick, 20, colour, wide)
            for side in [-17, 17] as [CGFloat] { art.stroke(0, -14, side, -24 - abs(kick), colour, wide - 1) }
        }
        head(art, 0, -23, isScared: true)
    }
}
