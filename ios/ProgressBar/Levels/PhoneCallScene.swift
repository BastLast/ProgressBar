import UIKit

/// What stands on the bar beside the telephone, and would like somebody to answer it. Each has its foot at the origin.
extension PhoneCall {
    func shelf(_ on: Picture) {
        for side in [-1, 1] as [CGFloat] {
            let x = side * (barWidth / 2 - 70), iron = on.shade(0.45)
            on.stroke(x, 18, x, 48, iron, 7)
            on.stroke(x, 42, x - side * 28, 18, iron, 7)
        }
    }

    /// It hates the noise, and covers its ears; then it looks at who does nothing.
    func parrot(_ on: Picture) {
        let metal = on.shade(0.5), laugh = CGFloat(lifted), foot = on.shade(0.75)
        on.stroke(0, -4, 0, -74, metal, 6)
        on.box(-26, -8, 26, 0, 4, metal)
        let jolt = CGFloat(sin(life * 52)) * 2 * noise + CGFloat(sin(life * 24)) * 3 * laugh
        on.at(jolt, -76 - 4 * noise) {
            // Its tail hangs behind the perch
            for feather in 0...2 {
                let low = 40 - CGFloat(feather) * 6
                on.at(0, 0, turn: 14 - CGFloat(feather) * 7 + CGFloat(sin(life * 2)) * 2) {
                    on.part(.from(-7, -8) { $0.to(-9, low); $0.bend(-4, low + 12, 2, low); $0.to(5, -8); $0.close() }, feather == 1 ? on.shade(0.6) : paint.fill, round: 2, gap: 2.5)
                }
            }
            on.part(.from(-23, -36) {
                $0.curve(-24, -78, 22, -78, 24, -38)
                $0.curve(25, -14, 14, 2, 0, 2)
                $0.curve(-14, 2, -24, -12, -23, -36)
                $0.close()
            }, paint.fill)
            on.fill(.from(-9, -30) { $0.curve(-8, -50, 18, -50, 18, -28); $0.curve(18, -10, 8, -3, 1, -3); $0.curve(-5, -4, -10, -14, -9, -30); $0.close() }, paint.ground.withAlphaComponent(0.28))
            on.at(0, -50, turn: noise > 0.5 ? -4 : CGFloat(sin(life * 0.9)) * 5) { on.at(0, 50) { head(on, laugh) } }
            for side in [-1, 1] as [CGFloat] { wing(on, side) }
        }
        on.stroke(-36, -72, 36, -72, paint.ground, 13)
        on.stroke(-36, -72, 36, -72, metal, 7)
        for x in [-8, 8] as [CGFloat] { on.stroke(x + jolt, -76, x + jolt, -70, foot, 9) }
    }

    private func head(_ on: Picture, _ laugh: CGFloat) {
        // Its crest stands up when it is startled
        for feather in 0...2 {
            on.at(0, -76, turn: -34 + CGFloat(feather) * 20 + 16 * noise) {
                on.part(.from(-4, -8) { $0.bend(-7, -24 - 8 * noise, 2, -32 - 10 * noise); $0.bend(7, -22, 4, -8); $0.close() }, on.shade(0.6), round: 2, gap: 2)
            }
        }
        on.part(UIBezierPath(ovalIn: CGRect(x: -19, y: -92, width: 40, height: 40)), paint.fill)
        on.circle(9, -74, 9.5, paint.ink)
        if noise > 0.5 {
            on.stroke(.through(4, -79, 13, -74, 4, -69, isClosed: false), paint.ground, 3.4)
        } else if laugh > 0.2 {
            on.stroke(.from(4, -72) { $0.bend(9, -80, 14, -72) }, paint.ground, 3.4)
        } else if life.truncatingRemainder(dividingBy: 3.1) > 0.14 {
            on.circle(life.truncatingRemainder(dividingBy: 6) < 3.4 ? 12 : 8, -73.5, 3.8, paint.ground)
        }
        let open = (noise > 0.5 ? 7 : 0) + 5 * laugh * (0.5 + 0.5 * CGFloat(sin(life * 24)))
        on.part(.from(17, -82) { $0.curve(34, -84, 38, -68, 30, -58); $0.curve(28, -66, 22, -68, 16, -68); $0.close() }, on.shade(0.8), round: 2, gap: 2.5)
        on.part(.from(16, -66 + open * 0.4) { $0.bend(26, -64 + open, 25, -56 + open); $0.bend(17, -57 + open, 15, -62 + open * 0.4); $0.close() }, on.shade(0.55), round: 2, gap: 2)
    }

    /// At its side, or over its ears.
    private func wing(_ on: Picture, _ side: CGFloat) {
        on.at(side * 19, -46, turn: side * (-158 * noise + 6)) {
            on.part(.from(-8, -7) { $0.curve(-14, 18, -8, 34, 0, 42); $0.curve(11, 30, 14, 12, 8, -7); $0.close() }, on.shade(0.6), gap: 3)
            for line in [12, 22] as [CGFloat] { on.stroke(.from(-6, line) { $0.bend(0, line + 6, 7, line) }, paint.ground.withAlphaComponent(0.5), 2.6) }
        }
    }

    /// With a flower that droops between two calls.
    func vase(_ on: Picture) {
        let lean = 10 * (1 - noise) + CGFloat(sin(life * 1.3)) * 2
        on.at(CGFloat(sin(life * 61)) * 2.2 * noise, 0, turn: CGFloat(sin(life * 47)) * 4 * noise) {
            on.stroke(.from(0, -44) { $0.curve(0, -70, lean * 0.4, -92, lean, -112) }, on.shade(0.55), 5)
            on.part(.from(1, -66) { $0.bend(22, -90, 34, -86); $0.bend(28, -62, 1, -58); $0.close() }, on.shade(0.55), round: 2, gap: 2)
            on.at(lean, -114, turn: lean * 1.5) {
                for petal in [-28, 28, 0] as [CGFloat] {
                    on.at(0, 0, turn: petal) { on.part(.from(0, 6) { $0.curve(-15, -4, -11, -24, 0, -33); $0.curve(11, -24, 15, -4, 0, 6); $0.close() }, paint.fill, round: 2, gap: 2) }
                }
            }
            on.part(.from(-15, -50) { $0.to(15, -50); $0.curve(8, -38, 30, -30, 24, -8); $0.bend(22, 0, 14, 0); $0.to(-14, 0); $0.bend(-22, 0, -24, -8); $0.curve(-30, -30, -8, -38, -15, -50); $0.close() }, on.shade(0.4), round: 4)
            on.stroke(.from(-22, -20) { $0.bend(0, -10, 22, -20) }, on.shade(0.6), 5)
        }
    }
}
