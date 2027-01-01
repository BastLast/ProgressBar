import UIKit

/// The robot of `UsbKey`, whose battery is the bar: its origin is the middle of its socket, by the height.
final class Robot {
    private static let wrench = "M -6 46 L -6 -8 C -18 -16 -18 -34 -8 -42 L -8 -24 L 8 -24 L 8 -42 C 18 -34 18 -16 6 -8 L 6 46 Q 0 54 -6 46 Z"
    private static let driver = "M -8 -44 L 8 -44 L 9 -8 L 3 -4 L 3 36 L -3 36 L -3 -4 L -9 -8 Z"

    private unowned let level: Level
    private let lamps: Int, socket: CGFloat, end: CGFloat
    private var picture: Picture!
    private var life = 0.0, bump = 0.0, open: CGFloat = 0, isCross = false, lit = 0
    /// Seconds since it woke up.
    private(set) var awakeFor = 0.0

    /// Between these two places, told from the middle of the screen.
    init(_ level: Level, from socket: CGFloat, to end: CGFloat, low: CGFloat, lamps: Int) {
        (self.level, self.socket, self.end, self.lamps) = (level, socket, end, lamps)
        workshop(low)
        picture = Picture(level, CGRect(x: socket - 50, y: -176, width: end - socket + 110, height: 306)) { [unowned self] in self.draw($0) }
        picture.center.y += low
    }

    /// A wall with its tools, and the floor.
    private func workshop(_ low: CGFloat) {
        let scene = Scenery(level), far = scene.shade(0.15), left = -level.barWidth / 2
        scene.center.y += low
        scene.line(left + 10, -150, -110, -150, far, 7)
        for (x, y, turn, tool) in [(48, -96, 0.07, Robot.wrench), (104, -98, -0.05, Robot.driver)] as [(CGFloat, CGFloat, CGFloat, String)] {
            let hung = scene.group(left + x, y)
            hung.piece(fill: far) { $0.append(.told(tool)) }
            hung.transform = .init(rotationAngle: turn)
        }
        scene.disc(left + 166, -104, 26, stroke: far, width: 10)
        scene.disc(left + 166, -104, 12, stroke: far, width: 5)
        scene.box(-3000, 120, 3000, 3000, scene.shade(0.13))
    }

    func live(_ dt: Double, bump: Double, isAwake: Bool, isCross: Bool, lit: Int) {
        life += dt
        (self.bump, self.isCross, self.lit) = (bump, isCross, lit)
        if isAwake { awakeFor += dt }
        // It half opens an eye each time it is pushed
        open = open.towards(isAwake || bump > 0 || isCross ? 1 : 0, 12, dt)
        picture.redraw()
    }

    private func draw(_ art: Picture) {
        let paint = art.paint, dark = art.shade(0.3), middle = (socket + end) / 2 + 8, joy = CGFloat(min(1, awakeFor * 4)), jolt = CGFloat(sin(bump * 6 * .pi) * bump) * 3
        art.at(jolt, -CGFloat(abs(sin(awakeFor * 9))) * 9 * joy) {
            for side in [-1, 1] as [CGFloat] {
                let x = middle + side * 74
                art.stroke(x, 70, x, 108, paint.ground, 30)
                art.stroke(x, 70, x, 108, art.shade(0.45), 22)
                art.box(x - 27, 104, x + 27, 122, 9, dark)
            }
            art.box(self.socket + 2, -66, self.end + 12, 84, 30, paint.ground)
            art.box(self.socket + 6, -62, self.end + 8, 80, 26, dark)
            for lamp in 0..<self.lamps {
                let x = middle - CGFloat(self.lamps - 1) * 13 + CGFloat(lamp) * 26
                art.circle(x, 64, 7, paint.ground)
                art.circle(x, 64, 4.5, lamp < self.lit ? paint.fill : art.shade(0.15))
            }
            if self.lamps == 0 { for y in [57, 65, 73] as [CGFloat] { art.stroke(middle - 32, y, middle + 32, y, art.shade(0.17), 3) } }
            self.arm(art, self.end - 8, joy)
            art.at(middle + 10, -68) { self.head(art) }
        }
    }

    private func arm(_ art: Picture, _ x: CGFloat, _ joy: CGFloat) {
        let swing = 8 + joy * 148 + CGFloat(sin(life * 11)) * 9 * joy
        art.at(x, -44, turn: -swing) {
            art.stroke(0, 0, 0, 66, art.paint.ground, 25)
            art.stroke(0, 0, 0, 66, art.shade(0.45), 18)
            for (colour, wide) in [(art.paint.ground, 16), (art.paint.ink, 8)] as [(UIColor, CGFloat)] {
                let claw = UIBezierPath()
                claw.arc(0, 78, 14, 130, 280)
                art.stroke(claw, colour, wide)
            }
        }
    }

    /// Its origin is its neck.
    private func head(_ art: Picture) {
        let paint = art.paint, dark = paint.ground, isAwake = awakeFor > 0, isNo = bump > 0 && !isAwake
        let nod = CGFloat(isNo ? sin(bump * 26) * 9 : isAwake ? sin(life * 6) * 4 : 7 + sin(life * 1.6) * 2)
        art.stroke(0, 2, 0, -12, art.shade(0.45), 22)
        art.at(isNo ? nod : 0, -6, turn: isNo ? 0 : nod) {
            art.at(0, 6) {
                art.stroke(0, -66, 0, -80, art.shade(0.45), 4)
                art.circle(0, -84, 7, isAwake || self.isCross && self.life.truncatingRemainder(dividingBy: 0.3) < 0.15 ? paint.fill : art.shade(0.3))
                art.box(-58, -72, 58, -4, 20, dark)
                art.box(-54, -68, 54, -8, 17, art.shade(0.78))
                art.box(-44, -59, 44, -25, 15, dark)
                for side in [-1, 1] as [CGFloat] {
                    art.box(side * 58 - 5, -48, side * 58 + 5, -28, 4, art.shade(0.45))
                    let x = side * 20
                    if isAwake { art.stroke(.from(x - 8, -38) { $0.bend(x, -52, x + 8, -38) }, paint.fill, 5) }
                    else if self.open < 0.2 { art.stroke(x - 8, -40, x + 8, -40, art.shade(0.6), 4) }
                    else {
                        art.circle(x, -42, 9 * self.open, paint.fill)
                        // It squints at the key
                        art.circle(x - 4 * self.open, -40, 4 * self.open, dark)
                        if isNo || self.isCross { art.stroke(x - side * 11, -50, x + side * 9, -57, dark, 7) }
                    }
                }
                if isAwake { art.stroke(.from(-15, -19) { $0.bend(0, -9, 15, -19) }, dark, 4) }
                else if isNo || self.isCross { art.stroke(.through(-15, -16, -8, -20, 0, -14, 8, -20, 15, -16, isClosed: false), dark, 3.5) }
                else { art.stroke(-10, -17, 10, -17, dark, 3.5) }
            }
        }
        guard open < 0.2, !isAwake else { return }
        for letter in 0...1 {
            let age = CGFloat((life * 0.32 + Double(letter) * 0.5).truncatingRemainder(dividingBy: 1))
            let font = Fonts.heavy(17 + age * 12), colour = paint.ink.withAlphaComponent(sin(age * .pi) * 0.7)
            ("z" as NSString).draw(at: CGPoint(x: 66 + sin(age * 5) * 5 + age * 10, y: -66 - age * 44), withAttributes: [.font: font, .foregroundColor: colour])
        }
    }
}
