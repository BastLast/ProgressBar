import UIKit

/// The room where `MarbleHerding` is played: what dries behind, a tiled floor, and the machine.
final class Laundry {
    private unowned let level: Level
    /// The machine, and the way into it, on its left; told from the middle of the bar of other levels, as everything drawn.
    private let box: CGRect, gate: ClosedRange<CGFloat>
    private var hung: [UIView] = []
    private(set) var machine: Picture!, water: Picture!
    private var home = 0
    private let count: Int
    private(set) var washing = 0.0
    /// The middle of the drum, in the level.
    var drum: CGPoint { CGPoint(x: level.W / 2 + box.midX, y: level.barY + box.midY + 4) }
    private var radius: CGFloat { box.width / 2 - 10 }

    init(_ level: Level, _ box: CGRect, gate: ClosedRange<CGFloat>, count: Int) {
        (self.level, self.count) = (level, count)
        self.box = box.offsetBy(dx: -level.W / 2, dy: -level.barY)
        self.gate = gate.lowerBound - level.barY...gate.upperBound - level.barY
    }

    func build() {
        let scene = Scenery(level), far = scene.shade(0.16), floor = box.maxY + 2, right = level.W / 2, top = scene.top
        scene.piece(stroke: far, width: 3) { $0.move(to: CGPoint(x: -right, y: top + 4)); $0.bend(-130, top + 52, 170, top + 6) }
        let shirt = "M -14 0 L 14 0 L 30 12 L 22 24 L 15 18 L 15 52 L -15 52 L -15 18 L -22 24 L -30 12 Z"
        for (shape, x, y) in [(shirt, -98, 29), ("M -15 0 L 15 0 L 19 58 L 5 58 L 0 20 L -5 58 L -19 58 Z", -190, 27), ("M -6 0 L 7 0 L 7 24 Q 8 32 16 33 Q 24 36 18 42 L 2 42 Q -6 40 -6 30 Z", -262, 21)] as [(String, CGFloat, CGFloat)] {
            let one = scene.group(x, top + y)
            one.piece(fill: far) { $0.append(.told(shape)) }
            for side in [-9, 9] as [CGFloat] { one.line(side, -5, side, 5, scene.shade(0.3), 4) }
            hung.append(one)
        }
        scene.box(-3000, floor, 3000, 3000, scene.shade(0.1))
        for x in stride(from: -right - 58, to: right + 58, by: 58) { scene.line(x, floor, x * 1.25, scene.low + 60, level.paint.ground, 2.5) }
        machine = Picture(level, box.insetBy(dx: -40, dy: -24)) { [unowned self] in self.draw($0) }
        water = Picture(level, CGRect(x: box.midX - radius, y: box.midY + 4 - radius, width: radius * 2, height: radius * 2)) { [unowned self] in self.pour($0) }
        water.isHidden = true
        machine.redraw()
    }

    func live(_ time: Double) { for (index, one) in hung.enumerated() { one.transform = .init(rotationAngle: CGFloat(sin(time * 1.3 + Double(index))) * 0.07) } }

    func takes(_ home: Int) { self.home = home; machine.redraw() }

    func wash(_ dt: Double, _ time: Double) {
        washing += dt
        machine.transform = .init(translationX: CGFloat(sin(time * 60)) * 2, y: 0)
        machine.redraw()
        water.isHidden = false
        water.superview?.bringSubviewToFront(water)
        water.redraw()
    }

    /// One of its lamps is lit for each sock that is in.
    private func draw(_ art: Picture) {
        let paint = art.paint, x = box.midX, y = box.midY + 4, steel = art.shade(0.62), t = CGFloat(washing)
        art.box(box.minX - 4, box.minY - 4, box.maxX + 4, box.maxY + 4, 16, paint.ground)
        art.box(box.minX, box.minY, box.maxX, box.maxY, 14, art.shade(0.34))
        for side in [box.minX + 22, box.maxX - 22] { art.box(side - 13, box.maxY - 2, side + 13, box.maxY + 9, 4, art.shade(0.22)) }
        // The drum, and the way in
        art.circle(x, y, radius + 8, steel)
        art.circle(x, y, radius, paint.ground)
        if washing == 0 {
            art.box(box.minX - 6, gate.lowerBound, x - radius * 0.5, gate.upperBound, 0, paint.ground)
            for edge in [gate.lowerBound, gate.upperBound] { art.stroke(box.minX, edge, x - radius * 0.7, edge, steel, 8) }
        }
        art.circle(x, y, radius - 2, art.shade(0.1))
        for ring in 1...2 {
            for hole in 0..<ring * 7 {
                let turn = CGFloat(hole) * 2 * .pi / CGFloat(ring * 7) + t * 5.2, far = CGFloat(ring) * radius * 0.4
                art.circle(x + far * cos(turn), y + far * sin(turn), 3, art.shade(0.22))
            }
        }
        if washing > 0 { art.circle(x, y, radius + 4, art.shade(0.8), line: 7) } else {
            // The door, seen almost from its edge
            let high = gate.lowerBound, door = UIBezierPath(ovalIn: CGRect(x: box.minX - 23, y: high - 72, width: 18, height: 74))
            art.oval(box.minX - 26, high - 76, box.minX - 2, high + 6, paint.ground)
            art.fill(door, art.shade(0.25))
            art.stroke(door, art.shade(0.8), 5)
        }
        let dial = CGPoint(x: box.maxX - 24, y: box.minY + 20), turn = (-60 + CGFloat(home) * 50 + t * 200) * .pi / 180
        art.circle(dial.x, dial.y, 11, art.shade(0.8))
        art.stroke(dial.x, dial.y, dial.x + sin(turn) * 8, dial.y - cos(turn) * 8, paint.ground, 3.5)
        for lamp in 0..<count { art.circle(box.minX + 20 + CGFloat(lamp) * 17, box.minY + 20, 5, lamp < home ? paint.fill : art.shade(0.16)) }
    }

    /// Half way up the drum, with foam.
    private func pour(_ art: Picture) {
        let t = CGFloat(washing), high = min(1, t * 4) * radius * 1.15, x = box.midX, y = box.midY + 4, step = radius / 4
        art.clip(UIBezierPath(ovalIn: CGRect(x: x - radius + 2, y: y - radius + 2, width: radius * 2 - 4, height: radius * 2 - 4))) {
            art.at(x, y + self.radius - high) {
                let wave = UIBezierPath.from(-self.radius, 0) { path in
                    for index in 1...8 { path.bend(-self.radius + (CGFloat(index) - 0.5) * step, (index % 2 == 0 ? 9 : -9) * sin(t * 9), -self.radius + CGFloat(index) * step, 0) }
                    path.to(self.radius, high + 9)
                    path.to(-self.radius, high + 9)
                    path.close()
                }
                art.fill(wave, art.paint.fill.withAlphaComponent(0.55))
                for bubble in 0...8 { let one = CGFloat(bubble); art.circle(sin(one * 2.4 + t) * self.radius * 0.8, -4 + sin(one * 1.7 + t * 3) * 12, 4 + CGFloat(bubble % 3) * 2, art.paint.ink.withAlphaComponent(0.8)) }
            }
        }
    }

    /// Two of a kind, one rolled into the other: with stripes, dots or lines, it rolls as it goes.
    static func sock(_ art: Picture, _ colour: UIColor, isDyed: Bool, kind: Int, turn: CGFloat) {
        let mark = isDyed ? art.paint.onFill : art.shade(0.55)
        art.circle(0, 0, 24, art.paint.ground)
        art.circle(0, 0, 20, colour)
        art.at(0, 0, turn: turn * 57.3) {
            switch kind % 3 {
            case 0: for bow in [-11, 11] as [CGFloat] { art.stroke(.from(-16, bow) { $0.bend(0, bow * 1.5, 16, bow) }, mark, 3.5) }
            case 1: for dot in 0...4 { art.circle(14 * cos(CGFloat(dot) * 1.257), 14 * sin(CGFloat(dot) * 1.257), 2.8, mark) }
            default: for bow in [-9, 0, 9] as [CGFloat] { art.stroke(-17, bow, 17, bow, mark, 2.5) }
            }
            // The one that holds the other
            let cuff = UIBezierPath.from(-9, -18) { $0.bend(0, -29, 9, -18) }
            art.stroke(cuff, art.paint.ground, 9)
            art.stroke(cuff, colour, 5)
        }
        // A face that stays the right way up
        art.oval(-14.5, -11, 14.5, 8, colour)
    }
}
