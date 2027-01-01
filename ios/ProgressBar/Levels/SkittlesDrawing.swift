import UIKit

/// The skittles of RollingBall, who play table tennis in PingPong. Drawn the same on Android, in SkittlesDrawing.kt.
extension Crayon {
    /// One of them, from its feet: it looks at the ball, and opens its eyes wide when it is afraid.
    func skittle(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ turn: CGFloat, _ look: CGFloat, _ fear: CGFloat, _ seen: CGFloat) {
        at(x, y, turn: turn, wide: size, high: size) {
            fill(from(-9, 0) {
                $0.curve(-20, -22, -15, -36, -7, -48)
                $0.curve(-5, -54, -11, -58, -10, -66)
                $0.curve(-8, -78, 8, -78, 10, -66)
                $0.curve(11, -58, 5, -54, 7, -48)
                $0.curve(15, -36, 20, -22, 9, 0)
                $0.close()
            }, ink.faded(seen))
            line(-6, -48, 6, -48, fill.faded(seen), 5)
            for side in [-1, 1] as [CGFloat] {
                disc(side * 4 + look * 2.5, -66, 1.8 + fear, ground.faded(seen))
            }
        }
    }

    /// The lane, which is the bar on its beam, and its arrows, that way.
    func lane(_ reach: CGFloat, _ y: CGFloat, _ way: CGFloat) {
        box(-reach - 10, y + 2, reach + 10, y + 30, 8, shade(0.24))
        for side in [-1, 1] as [CGFloat] { line(side * (reach - 40), y + 30, side * (reach - 30), y + 66, shade(0.24), 8) }
        each(3) { mark in
            let x = (mark - 1) * 26
            trace(through(x - way * 5, y + 14, x + way * 3, y + 19.5, x - way * 5, y + 25, isClosed: false), shade(0.6), 3)
        }
    }

    /// A bowling ball, turned by what it has rolled.
    func bowl(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ turn: CGFloat) {
        at(x, y, turn: turn) {
            disc(0, 0, radius, fill)
            arc(0, 0, radius - 6, 200, 50, ink.faded(0.5), 3)
            disc(-4, -6, 2.8, onFill)
            disc(5, -7, 2.8, onFill)
            disc(1, 2, 2.8, onFill)
        }
    }

    /// What flies from a shock.
    func shock(_ x: CGFloat, _ y: CGFloat, _ age: CGFloat) {
        each(6) { ray in
            let way = ray * CGFloat.pi / 3 + 0.4
            let (near, far) = (14 + age * 90, 24 + age * 150)
            line(x + near * cos(way), y + near * sin(way), x + far * cos(way), y + far * sin(way), ink.faded(1 - age * 4), 3.5)
        }
    }

    /// The table, which is the bar, with its net.
    func tennisTable(_ reach: CGFloat, _ y: CGFloat, _ floor: CGFloat) {
        line(-reach - 90, floor, reach + 90, floor, shade(0.3), 3)
        for side in [-1, 1] as [CGFloat] { line(side * (reach - 46), y + 12, side * (reach - 30), floor - 3, shade(0.3), 8) }
        line(-reach + 40, y + 46, reach - 40, y + 46, shade(0.2), 4)
        box(-reach - 6, y - 2, reach + 6, y + 16, 6, shade(0.3))
        // The net
        each(4) { row in line(-9, y - 12 - row * 7, 9, y - 12 - row * 7, shade(0.45), 1.6) }
        each(3) { column in line(-8 + column * 8, y - 8, -8 + column * 8, y - 34, shade(0.45), 1.6) }
        line(-10, y - 36, 10, y - 36, shade(0.8), 4)
    }

    /// One who plays, on that side of the table: it holds its bat there, and swings it; it jumps for joy at the end.
    func player(_ side: CGFloat, _ x: CGFloat, _ floor: CGFloat, _ batX: CGFloat, _ batY: CGFloat, _ swing: CGFloat, _ look: CGFloat, _ lit: CGFloat, _ glad: CGFloat) {
        let jump = glad * abs(sin(time * 11 + side)) * 16
        skittle(x, floor - 2 - jump, 1.75, side * 3 + sin(time * 2.2 + side) * 1.5 - side * swing * 9, look, 0, 1)
        let (handX, handY) = (batX + side * 12, batY + 14 - jump - glad * 40)
        line(x - side * 12, floor - 66 - jump, handX, handY, ground, 10)
        line(x - side * 12, floor - 66 - jump, handX, handY, shade(0.75), 5.5)
        at(batX, batY - jump - glad * 40, turn: -side * (28 + 62 * swing)) {
            line(0, 12, 0, 26, shade(0.5), 6)
            if lit > 0 { ring(0, 0, 20 + 3 * sin(time * 20), ink.faded(lit), 3) }
            oval(-14, -15, 14, 15, fill)
            line(-9, 12, 9, 12, onFill.faded(0.4), 3)
        }
    }

    /// Where the ball is between two bats: over the net, once on the table, and up again.
    func tennisBall(_ fromX: CGFloat, _ toX: CGFloat, _ high: CGFloat, _ table: CGFloat, _ way: CGFloat) {
        let bounce = 0.66
        let first = min(1, way / bounce)
        let second = max(0, (way - bounce) / (1 - bounce))
        let deep = table - 16 - high
        let falling = high + deep * first - 62 * sin(first * CGFloat.pi)
        let rising = high + deep * (1 - second) - 22 * sin(second * CGFloat.pi)
        let y = either(second > 0, rising, falling)
        let x = fromX + (toX - fromX) * way
        if second > 0 && second < 0.5 { ring(fromX + (toX - fromX) * bounce, table - 9, 6 + 40 * second, ink.faded(0.6 - second), 2) }
        each(4) { trail in disc(x - (toX - fromX) * 0.018 * (trail + 1), y, 7 - trail * 1.3, ink.faded(0.3 - trail * 0.07)) }
        disc(x, y, 8.5, ink)
    }
}
