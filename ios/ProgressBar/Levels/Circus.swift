import UIKit

/// What is around the rope of `RubberBand`: the tent, the public, and the moustachioed acrobat.
final class Circus {
    enum Pose { case balance, fly, hang }
    static let size: CGFloat = 1.15
    private static let suit = UIBezierPath.told("M -13 -50 Q 0 -46 13 -50 L 9 -24 L 10 -14 L -10 -14 L -9 -24 Z")
    private static let moustache = UIBezierPath.told("M 0 -57 C 4 -61 8 -59 13 -62 C 12 -55 5 -52 0 -55 C -5 -52 -12 -55 -13 -62 C -8 -59 -4 -61 0 -57 Z")
    private static let hat = UIBezierPath.told("M -8 -71 L -10 -89 Q 0 -92 10 -89 L 8 -71 Z")

    private unowned let level: Level
    private let beam = Shape(), pool = Shape()
    private var public_: [UIView] = [], arms: [UIView] = []
    private(set) var poles = UIView(), acrobat: Picture!
    private var flags: [Shape] = []
    private var life = 0.0, pose = Pose.balance, squeezed: CGFloat = 0, turn: CGFloat = 0
    /// From 1, just frightened, to 0.
    var fright: CGFloat = 0

    init(_ level: Level) { self.level = level }

    func raise() {
        let paint = level.paint, scene = Scenery(level), end = level.barWidth / 2 - 8
        // The edge of the tent
        let wide = (level.W + 60) / 19
        for fold in 0..<19 {
            let x = -level.W / 2 - 30 + CGFloat(fold) * wide
            scene.piece(fill: scene.shade(fold % 2 == 0 ? 0.24 : 0.13)) { $0.chain([(x, scene.top - 60), (x + wide, scene.top - 60), (x + wide, scene.top + 8)]); $0.bend(x + wide / 2, scene.top + 26, x, scene.top + 8); $0.close() }
        }
        for row in 0...1 {
            for seat in 0..<Int(level.W / 46) + 4 {
                let one = scene.group(-level.W / 2 - 56 + CGFloat(seat) * 46 + CGFloat(row) * 23, scene.low - 34 + CGFloat(row) * 24), colour = scene.shade(row == 0 ? 0.13 : 0.22)
                let up = one.group()
                for side in [-1, 1] as [CGFloat] { up.line(side * 17, 20, side * 21, -9, colour, 8) }
                up.isHidden = true
                one.disc(0, 0, 14, colour)
                one.box(-20, 12, 20, 90, round: 16, colour)
                public_.append(one)
                arms.append(up)
            }
        }
        beam.shape.fillColor = paint.ink.withAlphaComponent(0.07).cgColor
        pool.shape.fillColor = paint.ink.withAlphaComponent(0.1).cgColor
        scene.addSubview(beam)
        scene.addSubview(pool)
        let over = Scenery(level, over: true)
        poles = over
        for side in [-1, 1] as [CGFloat] {
            over.line(side * end, -54, side * end, over.low + 60, paint.ground, 18)
            over.line(side * end, -54, side * end, over.low + 60, over.shade(0.4), 10)
            let flag = Shape(fill: paint.fill)
            over.addSubview(flag)
            flags.append(flag)
            over.disc(side * end, -56, 8, paint.ink)
            over.disc(side * end, 0, 9, paint.ground)
            over.disc(side * end, 0, 6, paint.ink)
        }
        acrobat = Picture(level, CGRect(x: -80, y: -130, width: 160, height: 160)) { [unowned self] in self.draw($0) }
    }

    /// His feet are told from the middle of the bar.
    func show(_ dt: Double, _ feet: CGPoint, _ pose: Pose, squeezed: CGFloat, turn: CGFloat, isCheering: Bool) {
        life += dt
        fright = max(0, fright - CGFloat(dt) * 1.4)
        (self.pose, self.squeezed, self.turn) = (pose, squeezed, turn)
        for (seat, one) in public_.enumerated() {
            let up = isCheering ? abs(sin(life * 11 + Double(seat))) * 16 : sin(life * 1.6 + Double(seat) * 1.9) * 2
            one.transform = .init(translationX: 0, y: -CGFloat(up))
            arms[seat].isHidden = !isCheering
        }
        let end = level.barWidth / 2 - 8
        for (flag, side) in zip(flags, [-end, end]) {
            let wave = CGFloat(sin(life * 4 + Double(side))) * 5
            flag.draw { $0.move(to: CGPoint(x: side + 3, y: -52)); $0.bend(side + 14, -56 + wave, side + 32, -42 + wave); $0.bend(side + 14, -36 + wave / 2, side + 3, -32); $0.close() }
        }
        let top = -level.barY - 60, source = feet.x * 0.4 - 60
        beam.draw { $0.chain([(source - 6, top), (source + 6, top), (feet.x + 62, feet.y + 4), (feet.x - 62, feet.y + 4)], closed: true) }
        pool.draw { $0.disc(feet.x, feet.y + 4, 62, 10) }
        acrobat.center = CGPoint(x: level.W / 2 + feet.x, y: level.barY + feet.y - 50)
        acrobat.redraw()
    }

    private func draw(_ art: Picture) {
        let wobble = pose == .balance ? CGFloat(sin(life * 2.1)) * 3 + CGFloat(sin(life * 26)) * 7 * fright : 0, low = squeezed * 12
        art.at(0, 0, scale: CGSize(width: Circus.size, height: Circus.size)) {
            let pivot: CGFloat = pose == .hang ? -95 : -42
            art.at(0, pivot, turn: turn) {
                art.at(0, -pivot, turn: wobble) {
                    self.limbs(art, low, wobble)
                    art.at(0, low) {
                        art.part(Circus.suit, art.paint.fill, round: 2)
                        for stripe in 0...2 { art.stroke(-9, -43 + CGFloat(stripe) * 9, 9, -43 + CGFloat(stripe) * 9, art.paint.ground, 3) }
                        self.head(art)
                    }
                }
            }
        }
    }

    private func limbs(_ art: Picture, _ low: CGFloat, _ wobble: CGFloat) {
        let kick = pose == .balance ? 0 : CGFloat(sin(life * 9)) * 5
        for side in [-1, 1] as [CGFloat] {
            let foot = pose == .balance ? side * 7 : side * (5 + kick), knee = side * (8 + low * 0.9)
            let hand = pose == .balance ? CGPoint(x: side * 34, y: -47 + low - side * wobble * 1.5 - fright * 16) : pose == .fly ? CGPoint(x: side * 20, y: -84) : CGPoint(x: side * 15, y: -95)
            for (colour, wide) in [(art.paint.ground, 13), (art.paint.ink, 7)] as [(UIColor, CGFloat)] {
                art.stroke(side * 5, -17 + low, knee, -9 + low / 2, colour, wide)
                art.stroke(knee, -9 + low / 2, foot, -2, colour, wide)
                art.stroke(side * 11, -46 + low, hand.x, hand.y, colour, wide - 1)
            }
        }
        guard pose == .balance else { return }
        // The pole he balances with
        let tilt = wobble * 2.5, y = -50 + low - fright * 16
        art.stroke(-58, y + tilt, 58, y - tilt, art.paint.ground, 9)
        art.stroke(-58, y + tilt, 58, y - tilt, art.shade(0.55), 4)
    }

    private func head(_ art: Picture) {
        let paint = art.paint, isWorried = squeezed > 0.3 || fright > 0
        art.circle(0, -62, 14, paint.ground)
        art.circle(0, -62, 11, paint.ink)
        for side in [-4, 4] as [CGFloat] { art.circle(side, -65, isWorried ? 2.6 : 1.8, paint.ground) }
        art.fill(Circus.moustache, paint.ground)
        if isWorried { art.circle(0, -53.5, 2.2, paint.ground) }
        art.at(0, -squeezed * 3 - fright * 9) {
            art.part(Circus.hat, art.shade(0.45), round: 2)
            art.stroke(-9, -76, 9, -76, paint.fill, 4)
            art.stroke(-14, -71, 14, -71, paint.ground, 8)
            art.stroke(-14, -71, 14, -71, art.shade(0.45), 4)
        }
    }
}
