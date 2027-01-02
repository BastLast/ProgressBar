import UIKit

/// The ice, its crack, and its penguins.
extension MirrorBalls {
    /// What never moves. The sheets of ice float side by side, each the mirror of the other.
    func ice(_ on: Picture) {
        let high = top - barY, low = high + room.height, wall = on.shade(0.72), sheet = on.shade(0.13)
        on.box(-W / 2 - 4, 30, W / 2 + 4, H - barY + 4, 0, on.shade(0.045))
        for (x, y) in [(-0.47, 0.3), (-0.45, 0.72), (0.465, 0.42), (0.45, 0.86)] as [(CGFloat, CGFloat)] {
            on.stroke(.from(x * W - 9, y * (H - barY)) { $0.bend(x * self.W - 4, y * (self.H - self.barY) - 5, x * self.W, y * (self.H - self.barY)); $0.bend(x * self.W + 4, y * (self.H - self.barY) + 5, x * self.W + 9, y * (self.H - self.barY)) }, on.shade(0.28), 3)
        }
        for side in [-1, 1] as [CGFloat] {
            let inner = side * gap, outer = side * (gap + room.width), left = min(inner, outer), right = max(inner, outer)
            on.box(left, high + 5, right, low + 7, 20, on.shade(0.26))
            on.box(left, high, right, low, 20, sheet)
            // What skates left on it
            on.clip(.box(left, high, right, low, 20)) {
                for (x, y, long) in [(0.14, 0.72, 26), (0.34, 0.2, 34), (0.5, 0.86, 30), (0.82, 0.3, 24), (0.86, 0.8, 32)] as [(CGFloat, CGFloat, CGFloat)] {
                    let at = inner + side * self.room.width * x, down = high + self.room.height * y
                    on.stroke(at, down, at + side * long, down - long * 0.45, on.shade(0.22), 3)
                }
            }
            // The snow heaped along its edge, which stops them
            on.stroke(.box(left, high, right, low, 20), wall, 5)
            for (x, size) in [(0.08, 7), (0.2, 5), (0.46, 6), (0.72, 5), (0.93, 8)] as [(CGFloat, CGFloat)] {
                on.circle(inner + side * self.room.width * x, low + 1, size, wall)
                on.circle(inner + side * self.room.width * (1 - x), high - 1, size * 0.8, wall)
            }
            // The fishing hole, as deep as it is dark
            let hole = self.hole(side < 0 ? 0 : 1), x = side * (gap + hole.x), y = high + hole.y
            on.oval(x - 31, y - 20, x + 31, y + 23, on.shade(0.5))
            on.oval(x - 26, y - 16, x + 26, y + 17, paint.ground)
            on.oval(x - 26, y - 9, x + 26, y + 17, on.shade(0.2))
            on.stroke(.from(x - 12, y + 5) { $0.bend(x - 6, y + 1, x, y + 5); $0.bend(x + 6, y + 9, x + 12, y + 5) }, on.shade(0.5), 2.5)
        }
        if let block = blockAt { self.block(on, -gap - block.x, high + block.y) }
        // The crack is the mirror
        var crack: [CGPoint] = [CGPoint(x: 0, y: high - 6)]
        while crack.last!.y < low + 20 { crack.append(CGPoint(x: crack.count % 2 == 0 ? -5 : 5, y: crack.last!.y + 17)) }
        let path = UIBezierPath()
        path.move(to: crack[0])
        crack.dropFirst().forEach { path.addLine(to: $0) }
        on.stroke(path, on.shade(0.4), 3)
        far(on)
    }

    /// Cut out of the ice, and left there.
    private func block(_ on: Picture, _ x: CGFloat, _ y: CGFloat) {
        let half = MirrorBalls.block
        on.box(x - half - 2, y - half + 6, x + half + 2, y + half + 9, 8, paint.ground)
        on.box(x - half, y - half + 8, x + half, y + half + 6, 7, on.shade(0.42))
        on.box(x - half, y - half - 4, x + half, y + half - 8, 7, on.shade(0.66))
        on.stroke(x - half + 9, y + half - 17, x - 2, y - half + 6, on.shade(0.85), 4)
        on.stroke(x + 4, y + half - 17, x + 12, y, on.shade(0.85), 3)
    }

    /// The land of ice, beyond the bar, and the igloo they come from.
    private func far(_ on: Picture) {
        let snow = on.shade(0.5)
        for (x, wide, tall) in [(-0.36, 70, 74), (-0.27, 48, 44), (-0.46, 46, 50), (0.46, 52, 62)] as [(CGFloat, CGFloat, CGFloat)] {
            let at = x * barWidth
            on.part(.through(at - wide, -4, at - wide * 0.2, -tall, at + wide * 0.15, -tall * 0.82, at + wide, -4), on.shade(0.2), round: 4, gap: 0)
            on.part(.through(at - wide * 0.2, -tall, at + wide * 0.15, -tall * 0.82, at + wide * 0.4, -tall * 0.58, at + wide * 0.1, -tall * 0.5, at - wide * 0.1, -tall * 0.62, at - wide * 0.45, -tall * 0.55), snow, round: 3, gap: 0)
        }
        on.at(barWidth * 0.33, -4) {
            on.part(.from(-44, 0) { $0.curve(-44, -56, 44, -56, 44, 0); $0.close() }, snow, round: 2)
            for (y, half) in [(-15, 41), (-29, 30)] as [(CGFloat, CGFloat)] { on.stroke(-half, y, half, y, self.paint.ground, 2.5) }
            for (x, y) in [(-22, -42), (6, -42), (-30, -29), (-8, -29), (16, -29), (-34, -15), (30, -15)] as [(CGFloat, CGFloat)] { on.stroke(x, y, x, y + 13, self.paint.ground, 2.5) }
            on.part(.from(-17, 0) { $0.curve(-17, -28, 17, -28, 17, 0); $0.close() }, snow, round: 2)
            on.fill(.from(-10, 0) { $0.curve(-10, -19, 10, -19, 10, 0); $0.close() }, self.paint.ground)
        }
    }

    func penguins(_ on: Picture) {
        let high = top - barY
        for (index, ball) in balls.enumerated() {
            let side: CGFloat = index == 0 ? -1 : 1, hole = self.hole(index), place = dived == nil ? ball.at : hole, x = side * (gap + place.x), y = high + place.y
            if near[index] && dived == nil { on.stroke(.init(ovalIn: CGRect(x: side * (gap + hole.x) - 34, y: high + hole.y - 23, width: 68, height: 49)), paint.fill, 5) }
            guard let since = dived.map({ CGFloat($0) }) else {
                let fast = ball.speed.x * side
                on.oval(x - 19, y + 11, x + 19, y + 20, paint.ground.withAlphaComponent(0.5))
                on.at(x, y - 4, turn: (fast * 0.16).clamped(-64, 64)) {
                    on.at(0, 19 + CGFloat(sin(self.life * 3 + Double(index) * 2)) * 0.8) { self.penguin(on, looks: ball.looks, hurry: min(1, abs(fast) / 260), isIn: false) }
                }
                continue
            }
            // In it goes, and out comes its head, with a fish
            let sink = min(1, since / 0.22), rise = ((since - 0.3) / 0.25).clamped(0, 1), up = 1 - sink + rise * 1.05
            on.clip(.box(x - 60, y - 130, x + 60, y + 9, 8)) {
                on.at(x, y + 15 + (1 - up) * 56) { self.penguin(on, looks: -side, hurry: rise < 1 ? 1 : 0, isIn: rise > 0) }
            }
            on.stroke(.from(x - 24, y + 8) { $0.bend(x - 12, y + 14, x, y + 9); $0.bend(x + 12, y + 14, x + 24, y + 8) }, on.shade(0.75), 3.5)
            guard since > 0.12, since < 0.9 else { continue }
            let age = since - 0.12
            for drop in -3...3 {
                let way = CGFloat(drop), rises = 190 - abs(way) * 24
                on.circle(x + way * (8 + age * 42), y - rises * age + 330 * age * age, 4.2 * (1 - age), on.shade(0.85))
            }
        }
    }

    /// Its feet are at the origin.
    private func penguin(_ on: Picture, looks: CGFloat, hurry: CGFloat, isIn: Bool) {
        let coat = on.isInkDark ? paint.ink : on.shade(0.42), belly = on.isInkDark ? paint.ground : paint.ink, eyes = on.isInkDark ? paint.ink : paint.ground, beak = paint.fill, flap = CGFloat(sin(life * 22)) * hurry * 9
        for side in [-1, 1] as [CGFloat] { on.oval(side * 7 - 7, -5, side * 7 + 7, 3, beak) }
        let body = UIBezierPath.from(0, -49) { $0.curve(15, -49, 15, -34, 16, -24); $0.curve(18, -6, 11, -2, 0, -2); $0.curve(-11, -2, -18, -6, -16, -24); $0.curve(-15, -34, -15, -49, 0, -49); $0.close() }
        for side in [-1, 1] as [CGFloat] {
            on.part(.from(side * 13, -29) { $0.bend(side * (22 + flap), -24 - flap, side * (21 + hurry * 9), -10 - hurry * 12); $0.bend(side * 15, -11, side * 13, -19); $0.close() }, coat, round: 2, gap: 2.5)
        }
        on.part(body, coat, round: 2, gap: 3)
        on.fill(.from(looks * 2, -37) { $0.curve(looks * 2 + 11, -35, looks * 1 + 12, -5, looks, -5); $0.curve(looks - 12, -5, looks * 2 - 11, -35, looks * 2, -37); $0.close() }, belly)
        // Its face turns where it goes
        for eye in [-5, 5] as [CGFloat] {
            on.circle(looks * 3 + eye, -39, 4, belly)
            on.circle(looks * 4 + eye, -39, 1.9, eyes)
        }
        on.part(.through(looks * 3 - 4, -34, looks * 3 + 4, -34, looks * 7, -28), beak, round: 1.5, gap: on.isInkDark ? 1.5 : 0)
        // A scarf tells them from the ice
        on.stroke(-12, -26, 12, -26, paint.ground, 8)
        on.stroke(-12, -26, 12, -26, beak, 5)
        guard isIn else { return }
        on.at(looks * 13, -31, turn: looks * 12 + CGFloat(sin(life * 16)) * 9) {
            on.part(.from(-10, 0) { $0.bend(0, -9, 10, 0); $0.bend(0, 9, -10, 0); $0.close() }, on.shade(0.85), round: 1.5, gap: 2.5)
            on.part(.through(-9, 0, -16, -6, -16, 6), on.shade(0.85), round: 1.5, gap: 0)
            on.circle(5, -1, 1.6, paint.ground)
        }
    }
}
