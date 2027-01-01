import UIKit

/// The burglar of `SafeCracking`, hung by the tail from the bar, a stethoscope on the door. However the phone is turned, it
/// hangs down; and its ears tell, a little, what the hand feels. Its origin is the middle of the bar.
final class Raccoon: UIView {
    private static let x: CGFloat = -258, door: CGFloat = -180
    private let paint: Paint, hung = UIView(), face = UIView()
    private let tubes = [Shape(), Shape()], arms = [Shape(), Shape()]
    private var ears: [UIView] = [], eyes: [UIView] = [], pupils: [Shape] = []
    private let shut = Shape(), glad = Shape(), smile = Shape(), gasp = Shape()
    private var swing: CGFloat = 0, twitch: CGFloat = 0, joy: CGFloat = 0, fear: CGFloat = 0, t: CGFloat = 0

    private func shade(_ share: CGFloat) -> UIColor { paint.ink.over(paint.ground, share) }

    init(_ stage: Scenery, _ paint: Paint) {
        self.paint = paint
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        for (shape, colour, width) in [(tubes[0], paint.ground, 9), (tubes[1], shade(0.75), 4), (arms[0], paint.ground, 17), (arms[1], shade(0.5), 11)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
        }
        tubes.forEach(addSubview)
        disc(Raccoon.door + 28, 76, 14, paint.ground)
        disc(Raccoon.door + 28, 76, 11, shade(0.75))
        disc(Raccoon.door + 28, 76, 5, shade(0.4))
        arms.forEach(addSubview)
        disc(Raccoon.door + 17, 84, 7, shade(0.25))
        addSubview(hung.at(Raccoon.x, 0))
        hung.addSubview(Stamped(Stamped.picture(195) { [unowned self] in self.drawBody($0) }))
        hung.addSubview(face.at(0, 148))
        // Upside down
        face.transform = .init(rotationAngle: .pi)
        buildFace()
    }

    required init?(coder: NSCoder) { nil }

    private func drawBody(_ body: UIView) {
        // The tail, round the bar: a ring then another
        for (colour, width) in [(paint.ground, 20), (shade(0.55), 14)] as [(UIColor, CGFloat)] {
            body.piece(stroke: colour, width: width) { path in
                path.move(to: CGPoint(x: -6, y: 62))
                path.bend(-22, 40, 16, 30, 11, 8)
                path.bend(8, -8, -12, -8, -12, 8)
                path.addQuadCurve(to: CGPoint(x: -5, y: 22), controlPoint: CGPoint(x: -12, y: 18))
            }
        }
        for (x, y, lean) in [(-5, 46, 0.5), (7, 27, -0.6), (-2, -4, 1.5)] as [(CGFloat, CGFloat, CGFloat)] { body.line(x - 8 * cos(lean), y - 8 * sin(lean), x + 8 * cos(lean), y + 8 * sin(lean), shade(0.14), 7) }
        // Its feet, in the air
        for side in [-1, 1] as [CGFloat] {
            body.line(side * 13, 66, side * 19, 48, paint.ground, 17)
            body.line(side * 13, 66, side * 19, 48, shade(0.25), 11)
        }
        // The other arm, which hangs
        for (colour, width) in [(paint.ground, 16), (shade(0.5), 10)] as [(UIColor, CGFloat)] {
            body.piece(stroke: colour, width: width) { path in
                path.move(to: CGPoint(x: -16, y: 104))
                path.addQuadCurve(to: CGPoint(x: -25, y: 140), controlPoint: CGPoint(x: -30, y: 122))
            }
        }
        body.oval(-27, 50, 27, 132, paint.ground)
        body.oval(-23, 54, 23, 128, shade(0.5))
        body.oval(-13, 66, 13, 120, shade(0.8))
        // A scarf
        body.line(-15, 124, 15, 124, paint.fill, 9)
    }

    private func buildFace() {
        for side in [-19, 19] as [CGFloat] {
            let ear = face.group(side, -19)
            ear.disc(0, -5, 11, paint.ground)
            ear.disc(0, -5, 8.5, shade(0.5))
            ear.disc(0, -4, 4.5, paint.fill)
            ears.append(ear)
        }
        func head(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -27, y: 2))
            path.bend(-27, -18, -14, -25, 0, -25)
            path.bend(14, -25, 27, -18, 27, 2)
            path.bend(24, 14, 12, 23, 0, 23)
            path.bend(-12, 23, -24, 14, -27, 2)
            path.close()
        }
        face.piece(fill: shade(0.55), stroke: paint.ground, width: 6, head)
        face.piece(fill: shade(0.55), head)
        face.piece(fill: paint.ink) { path in
            path.move(to: CGPoint(x: 0, y: -14))
            path.bend(6, -12, 8, 4, 24, 9)
            path.bend(18, 18, 10, 23, 0, 23)
            path.bend(-10, 23, -18, 18, -24, 9)
            path.bend(-8, 4, -6, -12, 0, -14)
            path.close()
        }
        for side in [-1, 1] as [CGFloat] {
            face.piece(fill: shade(0.14)) { path in
                path.move(to: CGPoint(x: side * 3.5, y: -5))
                path.bend(side * 8, -12, side * 20, -10, side * 25, 4)
                path.bend(side * 20, 12, side * 8, 10, side * 3.5, -5)
                path.close()
            }
            let eye = face.group(side * 10.5, -1)
            eye.disc(0, 0, 6.5, paint.ink)
            pupils.append(eye.disc(0, 0, 2.2, paint.ground))
            eyes.append(eye)
        }
        for (shape, colour, width) in [(shut, paint.ink, 2.4), (glad, paint.ink, 2.4), (smile, paint.ground, 2)] as [(Shape, UIColor, CGFloat)] {
            shape.shape.fillColor = nil
            shape.shape.strokeColor = colour.cgColor
            shape.shape.lineWidth = width
            face.addSubview(shape)
        }
        shut.draw { for x in [-10.5, 10.5] as [CGFloat] { $0.arc(x, -1, 4, 10, 160) } }
        glad.draw { for x in [-10.5, 10.5] as [CGFloat] { $0.arc(x, -1, 4, 190, 160) } }
        smile.draw { $0.arc(0, 15, 4.5, 20, 140) }
        gasp.shape.fillColor = paint.ground.cgColor
        gasp.draw { $0.disc(0, 18, 2.5) }
        face.addSubview(gasp)
        face.oval(-4, 8, 4, 13.5, paint.ground)
    }

    /// The phone is turned by so much; what is felt is from 0 to 1, as is how close the notch is.
    func live(_ dt: CGFloat, angle: CGFloat, felt: CGFloat, near: CGFloat, isGlad: Bool, isAfraid: Bool) {
        t += dt
        swing = swing.towards((-angle * 0.9).clamped(-38, 30), 5, dt)
        twitch = twitch.towards(felt, 20, dt)
        joy = joy.towards(isGlad ? 1 : 0, 8, dt)
        fear = fear.towards(isAfraid ? 1 : 0, 12, dt)
        let turn = (swing + sin(t * 1.7) * 2.2 * (1 - fear)) * .pi / 180, door = Raccoon.door
        hung.transform = .init(rotationAngle: turn)
        // The tube goes from its ears to the door, whatever it does; and an arm holds it there
        let ear = CGPoint(x: Raccoon.x - sin(turn) * 168, y: cos(turn) * 168), hand = CGPoint(x: Raccoon.x - sin(turn) * 104, y: cos(turn) * 104)
        for tube in tubes { tube.draw { $0.move(to: ear); $0.bend(ear.x + 44, ear.y + 34, door - 40, 96, door + 26, 76) } }
        for arm in arms { arm.draw { $0.move(to: CGPoint(x: hand.x + 14, y: hand.y)); $0.addQuadCurve(to: CGPoint(x: door + 16, y: 84), controlPoint: CGPoint(x: hand.x + 34, y: hand.y + 20)) } }
        for (index, ear) in ears.enumerated() { ear.transform = .init(rotationAngle: CGFloat(index * 2 - 1) * (18 + twitch * 22 * sin(t * 40) - fear * 30) * .pi / 180) }
        // Shut to hear better, and wide open when it matters
        let open = max(fear, joy > 0.5 ? 0 : near), size = (4.5 + 2 * open) / 6.5
        for (eye, pupil) in zip(eyes, pupils) {
            eye.isHidden = open < 0.3
            eye.transform = .init(scaleX: size, y: size)
            pupil.center.x = 1.5 * (1 - fear)
        }
        shut.isHidden = open >= 0.3 || joy > 0.5
        glad.isHidden = open >= 0.3 || joy <= 0.5
        gasp.isHidden = fear <= 0.5
        smile.isHidden = !gasp.isHidden
    }
}
