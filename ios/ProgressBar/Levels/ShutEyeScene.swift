import UIKit

/// All that is seen of the level of the eye.
extension ShutEye {
    private var reach: CGFloat { barWidth / 2 }
    private var end: CGFloat { reach - 20 }
    private static let middle: CGFloat = -88, round: CGFloat = 46

    func draw() {
        _ = Picture(self, CGRect(x: -210, y: -barY, width: 420, height: H)) { [unowned self] in self.monster($0) }
        eye = Picture(self, CGRect(x: -56, y: -142, width: 260, height: 108)) { [unowned self] on in on.at(0, ShutEye.middle) { self.eye(on) } }
        mouth = Picture(self, CGRect(x: -40, y: -38, width: 80, height: 28)) { [unowned self] in self.mouth($0) }
        track = Picture(self, CGRect(x: -reach - 6, y: -14, width: barWidth + 12, height: 44)) { [unowned self] in self.track($0) }
        _ = Picture(self, CGRect(x: -200, y: -20, width: 400, height: 46)) { [unowned self] in self.paws($0) }
        gem = Picture(self, CGRect(x: -26, y: -26, width: 52, height: 52)) { [unowned self] in self.gem($0) }
        thief = Picture(self, CGRect(x: -62, y: -122, width: 124, height: 128)) { [unowned self] in self.thief($0) }
    }

    func show() {
        let jump = 60 * CGFloat(sin(min(1, taken * 3) * 1.6)), middle = W / 2
        gem.center = taken > 0 ? CGPoint(x: x, y: barY - 92 - jump) : CGPoint(x: middle + end, y: barY - 33 + CGFloat(sin(life * 2.4)) * 2)
        thief.center = CGPoint(x: x, y: barY - 8 - 58 - jump)
        [eye, mouth, track, gem, thief].forEach { $0.redraw() }
    }

    /// Behind the bar, which it leans on.
    private func monster(_ on: Picture) {
        for side in [-1, 1] as [CGFloat] {
            on.part(.from(side * 74, -134) { $0.bend(side * 84, -160, side * 112, -168); $0.bend(side * 116, -140, side * 100, -112); $0.close() }, on.shade(0.7))
        }
        let low = H - barY + 6, pale = on.shade(0.42)
        on.part(.from(-196, low) {
            $0.curve(-196, 60, -140, 30, -132, -50)
            $0.curve(-128, -176, 128, -176, 132, -50)
            $0.curve(140, 30, 196, 60, 196, low)
            $0.close()
        }, on.shade(0.28), round: 4)
        // Its belly, and a few spots
        on.fill(.from(-112, low) { $0.curve(-112, 40, 112, 40, 112, low); $0.close() }, pale)
        for (x, y, size) in [(-106, -46, 7), (-96, -64, 4.5), (108, -38, 6), (-152, 92, 9), (158, 110, 8), (146, 82, 5)] as [(CGFloat, CGFloat, CGFloat)] { on.circle(x, y, size, pale) }
    }

    private func eye(_ on: Picture) {
        let round = ShutEye.round, lid = CGFloat(openness), pale = on.shade(0.42)
        on.circle(0, 0, round + 5, paint.ground)
        on.circle(0, 0, round, paint.ink)
        on.clip(UIBezierPath(ovalIn: CGRect(x: -round, y: -round, width: round * 2, height: round * 2))) {
            // It never leaves the thief
            let look = (share - 0.5) * 44
            on.circle(look, 13, 23, paint.ground)
            on.circle(look, 13, 18, paint.fill)
            on.circle(look, 13, 9.5, paint.ground)
            on.circle(look + 6, 6, 4, paint.ink)
            // Two lids, which meet low
            let upper = -round + (round + 16) * (1 - lid) * 1.02, lower = round - (round - 20) * (1 - lid)
            on.fill(.from(-60, -60) { $0.to(60, -60); $0.to(60, upper); $0.bend(0, upper + 22 * (1 - lid), -60, upper); $0.close() }, pale)
            on.stroke(.from(-60, upper) { $0.bend(0, upper + 22 * (1 - lid), 60, upper) }, paint.ground, 4)
            on.fill(.from(-60, 60) { $0.to(-60, lower - 6); $0.bend(0, lower + 12, 60, lower - 6); $0.to(60, 60); $0.close() }, pale)
        }
        if lid < 0.15 {
            on.stroke(.from(-34, 8) { $0.bend(0, 34, 34, 8) }, paint.ground, 5)
            for lash in [-22, 0, 22] as [CGFloat] { let y = 21 - abs(lash) * 0.25; on.stroke(lash, y, lash * 1.25, y + 10, paint.ground, 4) }
        }
        if state == .caught { on.stroke(.through(-40, -48, 0, -33, 40, -48, isClosed: false), paint.ink, 9) }
        guard lid < 0.12 else { return }
        for letter in 0...1 {
            let gone = CGFloat((life / 1.7 + Double(letter) / 2).truncatingRemainder(dividingBy: 1)), size = 20 + 16 * gone
            let color = paint.ink.withAlphaComponent(min(1, gone * 5) * (1 - gone))
            NSAttributedString(string: "z", attributes: [.font: Fonts.heavy(size), .foregroundColor: color]).draw(at: CGPoint(x: 138 + gone * 40 - size * 0.3, y: 2 - gone * 50 - size * 0.9))
        }
    }

    private func mouth(_ on: Picture) {
        if state == .caught {
            on.stroke(.from(-34, -20) { $0.bend(0, -34, 34, -20) }, paint.ground, 6)
            for tooth in [-17, 17] as [CGFloat] { on.fill(.through(tooth - 6, -25, tooth + 6, -25, tooth, -13), paint.ink) }
        } else if openness < 0.3 {
            let wide = 7 + 3 * CGFloat(sin(life * 1.5))
            on.oval(-wide, -26 - wide * 0.4, wide, -26 + wide * 0.8, paint.ground)
        } else {
            on.stroke(-15, -24, 15, -24, paint.ground, 6)
        }
    }

    private func track(_ on: Picture) {
        let outline = UIBezierPath.box(-reach, -8, reach, 8, 8)
        on.stroke(outline, paint.ground, 8)
        on.fill(outline, paint.track)
        if share > 0.002 { on.clip(outline) { on.box(-reach, -8, taken > 0 ? reach : x - W / 2, 8, 0, paint.fill) } }
        // Where it goes back to, once seen
        for third in [-1, 1] as [CGFloat] { let x = (reach - 14) * third / 3; on.stroke(x, 15, x, 24, on.shade(0.6), 4) }
        if taken == 0 { on.box(end - 20, -14, end + 20, -6, 4, on.shade(0.6)) }
    }

    private func paws(_ on: Picture) {
        for side in [-1, 1] as [CGFloat] {
            for finger in 0...2 {
                let x = side * (150 + CGFloat(finger) * 17)
                on.stroke(x, -7, x, 10, paint.ground, 21)
                on.stroke(x, -7, x, 10, on.shade(0.42), 14)
                on.circle(x, 13, 3.4, paint.ink)
            }
        }
    }

    /// At the end of the bar, then over the head of the thief.
    private func gem(_ on: Picture) {
        on.part(.through(-9, -12, 9, -12, 16, -3, 0, 14, -16, -3), paint.fill)
        on.stroke(.through(-16, -3, -6, -3, 0, -12, 6, -3, 16, -3, isClosed: false), paint.ground.withAlphaComponent(0.6), 2.4)
        let gleam = max(0, CGFloat(sin(life * 2.1)) - 0.6) * 2.5
        guard gleam > 0 else { return }
        for (x, y) in [(0, 24), (24, 0)] as [(CGFloat, CGFloat)] { on.stroke(-x * gleam, -y * gleam, x * gleam, y * gleam, paint.ink.withAlphaComponent(gleam), 2) }
    }

    /// On tiptoe with its bag; and behind a plant as soon as it stops. Its feet are at the origin.
    private func thief(_ on: Picture) {
        let isCaught = state == .caught, step = sin(walked * 0.14), moving = 1 - cover
        for side in [-1, 1] as [CGFloat] {
            let x = side * (4 + 7 * step * moving), y = -3 - max(0, side * step) * 7 * moving
            on.stroke(side * 3, -20, x, y, paint.ground, 13)
            on.stroke(side * 3, -20, x, y, on.shade(0.75), 6.5)
        }
        on.at(0, 3 * cover - abs(step) * 2 * moving, turn: 7 * moving) {
            // What was taken elsewhere
            on.part(.from(-12, -38) { $0.curve(-34, -46, -40, -14, -18, -16); $0.close() }, on.shade(0.6))
            on.part(.box(-10, -42, 10, -14, 8), paint.ink)
            for stripe in [-34, -25] as [CGFloat] { on.stroke(-9, stripe, 9, stripe, paint.ground, 3.6) }
            on.circle(1, -53, 17, paint.ground)
            on.circle(1, -53, 13, paint.ink)
            on.stroke(-10, -55, 13, -55, paint.ground, 9)
            for eye in [-1, 8] as [CGFloat] { on.circle(eye, -55, isCaught ? 3.4 : 2.4, paint.ink) }
            on.fill(.from(-12, -60) { $0.curve(-10, -72, 10, -72, 13, -60); $0.close() }, paint.fill)
            if isCaught || taken > 0 { for side in [-1, 1] as [CGFloat] { on.stroke(side * 9, -36, side * 20, -58, paint.ink, 6) } }
        }
        if isCaught { on.stroke(0, -106, 0, -92, paint.fill, 6); on.circle(0, -82, 3.4, paint.fill) }
        if cover > 0.03 { plant(on) }
        guard noise > 0.15 else { return }
        for wave in [26, 37] as [CGFloat] {
            let arc = UIBezierPath(arcCenter: .zero, radius: wave, startAngle: .pi * 1.11, endAngle: .pi * 1.39, clockwise: true)
            on.stroke(arc, paint.ink.withAlphaComponent(noise), 4)
        }
    }

    private func plant(_ on: Picture) {
        on.at(6, (1 - cover) * 12, scale: CGSize(width: cover, height: cover)) {
            for leaf in -2...2 {
                let lean = CGFloat(leaf) * 30 + CGFloat(sin(life * 1.8 + Double(leaf))) * 2
                on.at(0, -18, turn: lean) {
                    on.part(.from(0, 2) { let top = -48 + CGFloat(abs(leaf)) * 6; $0.bend(-14, -22, 0, top); $0.bend(14, -22, 0, 2); $0.close() }, on.shade(leaf % 2 == 0 ? 0.6 : 0.48), round: 2, gap: 2.5)
                }
            }
            on.part(.through(-15, -22, 15, -22, 10, -1, -10, -1), paint.fill, round: 4, gap: 3)
        }
    }
}
