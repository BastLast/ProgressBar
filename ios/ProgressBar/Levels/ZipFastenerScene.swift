import UIKit

/// The suitcase around the zip: its lid, what it is stuffed with, and what hangs out. Its origin is the middle of the zip.
extension ZipFastener {
    private static let deep: CGFloat = 138, lid: CGFloat = 30

    func luggage(_ on: Picture) {
        let end = barWidth / 2 + 4, shell = on.shade(0.3), trim = on.shade(0.45), deep = ZipFastener.deep, lid = ZipFastener.lid
        // It groans when it is forced
        let swell = strain * (3 + CGFloat(sin(time * 50)))
        func lip(_ way: CGFloat, _ build: (UIBezierPath) -> Void) -> UIBezierPath {
            .from(-end, way * 2) {
                var there = -end
                while there < end {
                    there = min(end, there + 14)
                    $0.to(there, way * (2 + self.zip.gap(there)))
                }
                build($0)
                $0.close()
            }
        }
        stuffing(on)
        let right = zip.gap(end)
        on.part(lip(-1) {
            $0.curve(end + 10, -right - lid - 6 - swell, end - 30, -right - lid - 10 - swell, end - 70, -right - lid - 6 - swell)
            $0.curve(0, -right * 0.8 - lid - 16 - swell, -end + 80, -lid - 10, -end + 34, -lid)
            $0.curve(-end + 8, -lid, -end, -22, -end, -2)
        }, shell, round: 4, gap: 3)
        let low = deep + swell, body = lip(1) {
            $0.curve(end + 8, deep * 0.7, end + 2, low, end - 34, low)
            $0.to(-end + 34, low)
            $0.curve(-end - 2, low, -end, deep * 0.7, -end, 2)
        }
        on.part(body, shell, round: 4, gap: 3)
        // Its corners, its handle and the places it has been to
        on.clip(body) { for side in [-end, end] { on.circle(side, low, 48, trim) } }
        let handle = UIBezierPath.from(-58, 66) { $0.curve(-58, 104, 58, 104, 58, 66) }
        on.stroke(handle, paint.ground, 20)
        on.stroke(handle, on.shade(0.6), 11)
        for side in [-58, 58] as [CGFloat] { on.box(side - 12, 54, side + 12, 74, 5, trim) }
        stickers(on)
        for wheel in [96 - end, end - 96] { on.box(wheel - 17, low + 3, wheel + 17, low + 14, 5, trim) }
        for index in threads.indices where index >= freed { hanging(on, index, 0) }
        // What was bitten goes back in with a jump
        if freed > 0 && zip.sprung < 0.45 { hanging(on, freed - 1, zip.sprung / 0.45) }
        if isWon { on.stroke(-end + 12, 0, end - 12, 0, paint.fill, 16) }
    }

    private func stickers(_ on: Picture) {
        let reach = barWidth / 2
        on.at(-reach * 0.62, 84, turn: -12) {
            on.box(-34, -21, 34, 21, 5, on.shade(0.75))
            on.fill(.through(-24, 13, -8, -9, 2, 3, 9, -5, 24, 13), on.shade(0.3))
            on.circle(16, -11, 4.5, paint.fill)
        }
        on.at(reach * 0.46, 84) {
            on.circle(0, 0, 25, paint.fill)
            let star = UIBezierPath()
            for point in 0..<10 {
                let angle = CGFloat(point * 36 - 90) * .pi / 180, away: CGFloat = point % 2 == 0 ? 17 : 7.5, place = CGPoint(x: away * cos(angle), y: away * sin(angle))
                point == 0 ? star.move(to: place) : star.addLine(to: place)
            }
            star.close()
            on.fill(star, paint.ground)
        }
    }

    /// Shirts in a heap, pressed down as the zip goes by.
    private func stuffing(_ on: Picture) {
        let end = barWidth / 2 - 8, x = zip.x
        let inside = UIBezierPath.from(x, 0) {
            var there = x
            while there < end { there = min(end, there + 14); $0.to(there, -self.zip.gap(there)) }
            while there > x { $0.to(there, self.zip.gap(there)); there -= 14 }
            $0.close()
        }
        on.clip(inside) {
            on.box(-end, -60, end + 10, 60, 0, on.shade(0.12))
            for cloth in 0...9 {
                let x = -end + 60 + CGFloat(cloth) * (2 * end - 60) / 9.5, high = 12 + CGFloat(cloth * 7 % 11) * 1.6
                let color = [on.shade(0.75), paint.fill, on.shade(0.5), paint.ink][cloth % 4]
                on.part(.from(x - 52, 50) { $0.curve(x - 56, -high, x - 26, -high - 12, x, -high - 8); $0.curve(x + 30, -high - 12, x + 54, -high + 4, x + 50, 50); $0.close() }, color, gap: 3)
                guard cloth % 2 == 1 else { continue }
                for fold in [0, 13] as [CGFloat] { on.stroke(.from(x - 30, 2 + fold) { $0.bend(x, -8 + fold, x + 32, 4 + fold) }, paint.ground.withAlphaComponent(0.4), 3) }
            }
        }
    }

    /// A sock, a tie, a sleeve or a belt, over the edge; pulled when it is bitten, and jumping once free.
    private func hanging(_ on: Picture, _ index: Int, _ gone: CGFloat) {
        let isBitten = isStuck && index == freed, x = (threads[index] * 2 - 1) * barWidth / 2 + 26, pulled = isBitten ? strain : 0
        let sway = CGFloat(sin(time * 1.9 + Double(index) * 2)) * 3 + CGFloat(sin(time * 55)) * 3 * pulled, size = max(0.05, 1 - gone)
        let faint = paint.ground.withAlphaComponent(0.45)
        on.at(x - 16 * pulled, zip.gap(x) * (1 - pulled * 0.5) - sin(gone * .pi) * 70 - 6, scale: CGSize(width: size, height: size)) {
            on.at(0, 0, turn: sway - 22 * pulled) {
                switch index % 4 {
                case 0:
                    on.part(.from(-9, -4) { $0.to(-9, 34); $0.curve(-9, 46, -2, 52, 8, 52); $0.to(24, 52); $0.curve(34, 52, 34, 37, 24, 36); $0.to(11, 34); $0.to(11, -4); $0.close() }, paint.ink, round: 4)
                    for stripe in [8, 19] as [CGFloat] { on.stroke(-9, stripe, 11, stripe, paint.fill, 5) }
                case 1:
                    on.part(.through(-6, -4, 7, -4, 13, 46, 0, 62, -12, 46), paint.fill)
                    for stripe in [10, 26, 42] as [CGFloat] { on.stroke(-7 - stripe * 0.07, stripe + 4, 7 + stripe * 0.07, stripe - 6, faint, 4) }
                case 2:
                    on.part(.through(-13, -4, 15, -4, 20, 44, -7, 48), on.shade(0.75), round: 4)
                    on.stroke(-6, 40, 19, 36, faint, 4)
                default:
                    on.part(.through(-5, -4, 6, -4, 6, 46, -5, 46), on.shade(0.55))
                    on.stroke(.box(-10, 44, 11, 62, 4), paint.ground, 10)
                    on.stroke(.box(-10, 44, 11, 62, 4), paint.ink, 4.5)
                }
            }
        }
    }
}
