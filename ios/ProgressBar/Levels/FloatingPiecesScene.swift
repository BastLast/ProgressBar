import UIKit

/// The museum: its room, its rope, and its visitor.
extension FloatingPieces {
    private static let floor: CGFloat = 176, place: CGFloat = 62

    /// What never moves, and the light of its lamps: the warmer, the brighter.
    func hang() {
        let top = -barY, place = FloatingPieces.place, floor = FloatingPieces.floor
        light = Picture(self, CGRect(x: -290, y: top, width: 580, height: barY + 120), behind: true) { [unowned self] on in
            for side in [-1, 1] as [CGFloat] {
                let x = side * 190
                on.fill(.through(x - 9, top + 22, x + 9, top + 22, side * 60 + 150, place + 44, side * 60 - 150, place + 44), self.paint.fill.withAlphaComponent(0.14))
            }
        }
        let room = Picture(self, CGRect(x: -W / 2, y: top, width: W, height: H), behind: true) { [unowned self] on in
            let metal = on.shade(0.45), edge = self.W / 2 + 4, low = self.H - self.barY + 4, work = self.barWidth * 0.36
            on.box(-edge, floor, edge, low, 0, on.shade(0.13))
            on.stroke(-edge, floor, edge, floor, on.shade(0.3), 4)
            for plank in -7...7 { on.stroke(CGFloat(plank) * 62, floor + 2, CGFloat(plank) * 92, low, self.paint.ground.withAlphaComponent(0.5), 2) }
            for x in [-190, 190] as [CGFloat] {
                on.stroke(x, top - 2, x, top + 10, metal, 4)
                on.fill(.through(x - 9, top + 9, x + 9, top + 9, x + 15, top + 24, x - 15, top + 24), metal)
            }
            on.box(-work, place - 11, work, place + 11, 11, self.paint.track)
            // Its label, which says nothing of use
            on.at(work + 48, place + 34) {
                on.box(-22, -15, 22, 15, 3, on.shade(0.6))
                for (y, x) in [(-7, 15), (0, 15), (7, 2)] as [(CGFloat, CGFloat)] { on.stroke(-15, y, x, y, self.paint.ground, 2.4) }
            }
        }
        // Some pieces hang further than others, but none behind the wall
        for (depth, back) in [light!, room].enumerated() { back.layer.zPosition = CGFloat(depth) - 9 }
    }

    /// Nobody is to touch the work.
    func rope(_ on: Picture) {
        let posts: [CGFloat] = [-118, 62, 242]
        for (from, to) in zip(posts, posts.dropFirst()) { on.stroke(.from(from, 166) { $0.bend((from + to) / 2, 196, to, 166) }, paint.fill, 5) }
        for post in posts {
            on.stroke(post, 166, post, 205, on.shade(0.6), 5)
            on.circle(post, 162, 6.5, on.shade(0.75))
            on.oval(post - 16, 201, post + 16, 210, on.shade(0.6))
        }
    }

    /// With a beret, and a hand on their chin as long as they see nothing. Their feet are at the origin.
    func visitor(_ on: Picture) {
        let leap = isWon ? abs(CGFloat(sin(life * 11))) * 14 : 0
        on.oval(-30, -5, 30, 6, paint.ground.withAlphaComponent(0.45))
        on.at(0, -leap, turn: lean * 0.45) {
            for side in [-1, 1] as [CGFloat] {
                on.stroke(side * 7, -36, side * 8, -5, on.shade(0.5), 10)
                on.stroke(side * 8, -3, side * 8 + 7, -3, paint.ink, 7)
            }
            on.part(.from(-13, -86) { $0.to(13, -86); $0.curve(20, -66, 23, -44, 22, -27); $0.to(-22, -27); $0.curve(-23, -44, -20, -66, -13, -86); $0.close() }, paint.fill, round: 5)
            // A scarf, and both arms
            on.stroke(-11, -84, 12, -84, paint.ground, 14)
            on.stroke(-11, -84, 12, -84, on.shade(0.8), 8)
            let arms: [UIBezierPath] = isWon ? [.from(-16, -76) { $0.bend(-34, -92, -28, -118) }, .from(16, -76) { $0.bend(34, -92, 28, -118) }]
                : [.from(-17, -74) { $0.bend(-31, -52, -14, -47) }, .from(17, -74) { $0.bend(33, -60, 15 - self.hope * 6, -84 + self.hope * 24) }]
            for arm in arms { on.stroke(arm, paint.ground, 15); on.stroke(arm, paint.fill, 9) }
            on.at(0, -92, turn: lean) {
                on.circle(0, -14, 22, paint.ground)
                on.circle(0, -14, 18, paint.ink)
                let beret = on.shade(0.55)
                on.part(.from(-21, -22) { $0.curve(-22, -42, 16, -46, 23, -26); $0.bend(4, -25, -21, -22); $0.close() }, beret, gap: 2.5)
                on.stroke(1, -39, 2, -44, beret, 4)
                // Round glasses, which look up at it
                for eye in [0, 13] as [CGFloat] {
                    on.circle(eye, -14, 5.6, paint.ground, line: 2.6)
                    on.circle(eye + 1.6, -15.6, 2.2, paint.ground)
                }
                if isWon { on.oval(1, -7, 11, 1, paint.ground) } else { on.stroke(.from(1, -3) { $0.bend(6, -5 + 7 * self.hope, 11, -3) }, paint.ground, 2.8) }
            }
        }
        guard !isWon else { return }
        // A question, which shrinks as they begin to see
        let size = 1 - 0.85 * hope
        on.at(44, -132 + CGFloat(sin(life * 2)) * 3, scale: CGSize(width: size, height: size)) {
            on.stroke(.from(-8, -9) { $0.curve(-8, -23, 12, -22, 9, -8); $0.curve(7, -1, 0, -1, 0, 7) }, paint.ink, 5)
            on.circle(0, 16, 3.2, paint.ink)
        }
    }
}
