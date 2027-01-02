import UIKit

/// The hospital room where the bar of `Plaster` lies: its bed, a drip, its heart on a screen; and the face it makes.
final class Ward {
    /// What is over the bar: its face and its feet. Its origin is the middle of the bar, which is lower than usual.
    let front = UIView()
    /// The finger it does not take its eyes off.
    var fears: CGPoint?
    private let stage: Scenery, paint: Paint, room: UIView, low: CGFloat, top: CGFloat
    private let trace = Shape(), drop = Shape(), face = UIView(), tear = Shape()
    private let open = UIView(), shut = Shape(), glad = Shape(), pupils = UIView(), gape = Shape(), teeth = UIView(), pout = UIView(), smile = Shape()
    private var feet: [UIView] = []
    private var hurting: CGFloat = 0, surprised: CGFloat = 0, cured: CGFloat = 0, beat: CGFloat = 0, look = CGPoint.zero

    init(_ stage: Scenery, _ paint: Paint, lower: CGFloat) {
        (self.stage, self.paint) = (stage, paint)
        room = stage.group(0, lower)
        (low, top) = (stage.low - lower, stage.top - lower)
        front.isUserInteractionEnabled = false
        buildRoom()
        buildDrip()
        buildBed()
        buildFace()
    }

    private func buildRoom() {
        let far = stage.right + 20, left = 12 - stage.reach
        room.box(-far, low - 14, far, low + 20, stage.shade(0.16))
        // The screen of its heart, on its arm
        room.line(left + 46, -70, left + 46, 40, stage.shade(0.3), 6)
        room.box(left - 8, -136, left + 100, -64, round: 9, stage.shade(0.45))
        let screen = room.window(left, -128, left + 92, -72, round: 4)
        screen.box(left, -128, left + 92, -72, stage.shade(0.07))
        trace.shape.fillColor = nil
        trace.shape.strokeColor = paint.fill.cgColor
        trace.shape.lineWidth = 3
        screen.addSubview(trace)
    }

    private func buildDrip() {
        let metal = stage.shade(0.5), x = stage.reach - 34
        room.line(x + 26, low - 14, x + 26, -152, metal, 5)
        room.line(x, -152, x + 26, -152, metal, 5)
        room.line(x, -152, x, -144, metal, 3)
        room.box(x - 16, -144, x + 16, -104, round: 8, stage.shade(0.3))
        room.box(x - 12, -126, x + 12, -108, round: 4, paint.fill)
        room.box(x - 5, -102, x + 5, -70, round: 4, nil, stroke: metal, width: 2.5)
        room.piece(stroke: stage.shade(0.6), width: 2.5) { path in
            path.move(to: CGPoint(x: x, y: -70))
            path.bend(x, -40, x - 46, -60, x - 30, -14)
        }
        drop.shape.fillColor = paint.fill.cgColor
        drop.draw { $0.disc(0, 0, 2.6) }
        room.addSubview(drop)
    }

    /// Its headboard, its pillow, its mattress, and its wheels.
    private func buildBed() {
        let metal = stage.shade(0.5), reach = stage.reach, floor = low - 14
        for x in [-reach - 22, reach + 22] { room.line(x, x < 0 ? -44 : -20, x, floor - 14, metal, 8) }
        room.box(-reach - 18, 15, reach + 18, 42, round: 9, stage.shade(0.8))
        room.oval(-reach - 16, -30, -reach + 88, 26, stage.shade(0.66))
        room.line(-reach - 20, 50, reach + 20, 50, metal, 8)
        for way in [-1, 1] as [CGFloat] {
            room.line(way * reach * 0.8, 52, -way * reach * 0.8, floor - 22, stage.shade(0.3), 6)
            room.disc(way * (reach + 22), floor - 9, 9, stage.shade(0.7))
            room.disc(way * (reach + 22), floor - 9, 3, paint.ground)
        }
        room.line(-reach * 0.8, floor - 22, reach * 0.8, floor - 22, stage.shade(0.3), 6)
    }

    private func buildFace() {
        for foot in [0, 9] as [CGFloat] {
            let one = front.group(stage.reach - 7 + foot, 2)
            one.oval(-10, -33, 10, 1, paint.ground)
            one.oval(-7, -30, 7, 1, paint.fill)
            feet.append(one)
        }
        front.addSubview(face.at(36 - stage.reach, 0))
        // White and black in every look: eyes are
        let dark = paint.onFill, white = stage.isInkDark ? paint.ground : paint.ink, black = stage.isInkDark ? paint.ink : paint.ground
        for x in [-11, 11] as [CGFloat] {
            open.disc(x, -5, 8.5, dark)
            open.disc(x, -5, 7, white)
            pupils.disc(x, -5, 3.2, black)
        }
        open.addSubview(pupils)
        for (shape, width) in [(shut, 3.5), (glad, 3.5), (smile, 3)] as [(Shape, CGFloat)] {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = dark.cgColor
            shape.shape.lineWidth = width
        }
        shut.draw { for side in [-1, 1] as [CGFloat] { $0.chain([(side * 17, -10), (side * 7, -5), (side * 17, 0)]) } }
        glad.draw { for x in [-11, 11] as [CGFloat] { $0.arc(x, -3, 6, 190, 160) } }
        smile.draw { $0.arc(0, 5, 8, 15, 150) }
        gape.shape.fillColor = dark.cgColor
        gape.draw { $0.disc(0, 9.5, 4, 4.5) }
        teeth.box(-9, 5, 9, 13, round: 3, dark)
        for tooth in [-4.5, 0, 4.5] as [CGFloat] { teeth.line(tooth, 6, tooth, 12, paint.fill, 1.5) }
        pout.piece(stroke: dark, width: 3) { $0.arc(0, 12, 6, 205, 130) }
        // A thermometer
        pout.line(5, 9, 27, 2, paint.ground, 8)
        pout.line(5, 9, 27, 2, paint.ink, 4.5)
        tear.shape.fillColor = paint.ink.cgColor
        tear.draw { $0.disc(0, 0, 4) }
        for view in [open, shut, glad, gape, teeth, pout, smile, tear] { face.addSubview(view) }
    }

    func hurt() { hurting = 1 }
    func surprise() { surprised = 1 }

    func live(_ dt: CGFloat, _ t: CGFloat, strain: CGFloat, isCured: Bool) {
        hurting = max(0, hurting - dt * 1.1)
        surprised = max(0, surprised - dt * 3)
        if isCured { cured += dt }
        beat += dt * (0.9 + strain * 1.6 + (fears == nil ? 0 : 0.5))
        let way = fears.map { CGPoint(x: $0.x + stage.reach - 36, y: $0.y) }, far = max(1, way.map { hypot($0.x, $0.y) } ?? 1)
        look = CGPoint(x: look.x.towards(way.map { $0.x / far } ?? sin(t * 0.9), 10, dt), y: look.y.towards(way.map { $0.y / far } ?? -0.2, 10, dt))
        pupils.center = CGPoint(x: look.x * 3, y: look.y * 3)
        // A drop, now and then
        let fall = (t / 1.3).truncatingRemainder(dividingBy: 1)
        drop.center = CGPoint(x: stage.reach - 34, y: -98 + fall * fall * 26)
        layTrace()
        let isGlad = isCured && surprised < 0.3, suffers = hurting > 0.15
        face.center = CGPoint(x: 36 - stage.reach + (strain * 2 + hurting * 2.5) * sin(t * 70), y: isGlad ? -abs(sin(cured * 14)) * 5 : 0)
        shut.isHidden = isGlad || !(suffers || strain > 0.75)
        glad.isHidden = !isGlad
        open.isHidden = !shut.isHidden || isGlad
        gape.isHidden = surprised <= 0.3
        smile.isHidden = !isGlad
        teeth.isHidden = !gape.isHidden || isGlad || !(suffers || strain > 0.35)
        pout.isHidden = !gape.isHidden || isGlad || !teeth.isHidden
        tear.isHidden = hurting < 0.1
        tear.center = CGPoint(x: -20, y: -4 + (1 - hurting) * 30)
        for (index, foot) in feet.enumerated() {
            let turn = (index == 0 ? -6 : 12) + sin(t * (2 + strain * 30) + CGFloat(index) * 2) * (3 + strain * 9)
            foot.transform = .init(rotationAngle: turn * .pi / 180)
        }
    }

    /// A peak at each beat, which goes by.
    private func layTrace() {
        let left = 12 - stage.reach
        func bump(_ at: CGFloat, _ middle: CGFloat, _ thin: CGFloat) -> CGFloat { exp(-pow((at - middle) * thin, 2)) }
        trace.draw { path in
            path.chain((0...46).map { step in
                let x = CGFloat(step) * 2, at = self.beat - (92 - x) / 92 * 1.6, share = at - floor(at)
                return (left + x, -98 - 20 * bump(share, 0.5, 26) + 9 * bump(share, 0.58, 24))
            })
        }
    }
}
