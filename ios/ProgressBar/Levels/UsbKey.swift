import UIKit

/// A USB plug never goes in the first time, nor the second: turn it once more, and it does. The bar is the battery of a
/// robot, which sleeps until the key is in its side.
///
/// HARDCORE: it is refused four times, a lamp for each, and never twice by the same side: the robot would not forgive it.
final class UsbKey: Level {
    /// The key is a body 160 long, then its metal; it is held by the middle of both.
    private let plug = Grip(), turner = UIView(), key = UIView(), socket = UIView(), inner = UIView()
    private var turns = 0, failed: [Int: Int] = [:]
    private var home: CGFloat = 0, stop: CGFloat = 0
    private var robot: Robot!
    /// How many times it was refused, by which side the last time, and how long ago.
    private var refused = 0, last: Int?, bump = 0.0
    private lazy var enough = hard(2, 4)
    private var isIn = false
    override var overflow: CGRect { socket.frame }
    override var fuse: Double { 25 }

    override func build() {
        bar.isHidden = true
        let y = barY + 46, left = W * 0.52
        robot = Robot(self, from: left - W / 2, to: barWidth / 2, low: 46, lamps: isHard ? enough : 0)
        plug.sized(226, 84).named("plug")
        key.frame = plug.bounds
        key.isUserInteractionEnabled = false
        // What turns is the picture: the finger still finds the key meanwhile
        turner.frame = plug.bounds
        turner.isUserInteractionEnabled = false
        turner.addSubview(key)
        plug.addSubview(turner)
        let metal = UIView(frame: CGRect(x: 154, y: 19, width: 72, height: 46)), body = UIView(frame: CGRect(x: 0, y: 6, width: 160, height: 72))
        metal.backgroundColor = paint.pale
        metal.layer.cornerRadius = 4
        for hole in [13, 35] as [CGFloat] {
            let view = UIView().sized(11, 10).at(35, hole - 1)
            view.backgroundColor = paint.ground
            metal.addSubview(view)
        }
        body.backgroundColor = paint.fill
        body.layer.cornerRadius = 16
        let ring = Shape(fill: paint.ground)
        ring.draw { $0.append(UIBezierPath(ovalIn: CGRect(x: 12, y: 30, width: 12, height: 12))) }
        body.addSubview(ring)
        // Told apart by its sign on one side, by the seam of its metal and its ridges on the other
        let sign = trident(), seam = UIView(frame: CGRect(x: 6, y: 22, width: 64, height: 2)), ridges = Shape(stroke: paint.onFill, width: 4)
        seam.backgroundColor = paint.ground
        ridges.draw { path in
            for ridge in 0...3 {
                path.move(to: CGPoint(x: 4 + ridge * 13, y: -16))
                path.addLine(to: CGPoint(x: 4 + ridge * 13, y: 16))
            }
        }
        metal.addSubview(seam)
        for mark in [sign, ridges] { body.addSubview(mark); mark.at(80, 36) }
        for part in [seam, ridges] { part.isHidden = true }
        key.addSubview(metal)
        key.addSubview(body)
        home = barLeft + 113
        stop = left - 113
        add(plug, home, y)
        // Over the key, which slides into it
        drawSocket(CGRect(x: left + 14, y: y - 46, width: barLeft + barWidth - left - 14, height: 92))
        plug.isAccessibilityElement = true
        plug.accessibilityLabel = text("plug")
        plug.onMove = { [unowned self] centre, _ in
            self.plug.center.x = centre.x.clamped(self.home - 20, self.stop)
        }
        plug.onEnd = { [unowned self] centre, _, moved in
            if moved { self.push(centre.x) } else { self.turn([sign], [seam, ridges]) }
        }
        // After two failures the key fidgets, as if to ask for one more try
        idle(key) { [unowned self] t in
            let isBegging = self.failed.count == 2 && self.refused >= self.enough && self.turns == self.failed.values.max() && !self.plug.isHeld && self.plug.isUserInteractionEnabled
            return .init(rotationAngle: isBegging ? CGFloat(max(0, sin(t * 2.4) - 0.6) * sin(t * 42)) * 0.157 : 0)
        }
    }

    /// The sign of USB, around the middle of the body.
    private func trident() -> Shape {
        let branches = Shape(stroke: paint.onFill, width: 4), ends = Shape(fill: paint.onFill)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        branches.shape.fillColor = nil
        branches.draw { path in
            for line in [[p(-26, 0), p(48, 0)], [p(-10, 0), p(4, -14), p(20, -14)], [p(4, 0), p(18, 14), p(30, 14)]] {
                path.move(to: line[0])
                line.dropFirst().forEach(path.addLine)
            }
        }
        ends.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -35, y: -7, width: 14, height: 14)))
            path.append(UIBezierPath(ovalIn: CGRect(x: 17, y: -19, width: 10, height: 10)))
            path.append(UIBezierPath(rect: CGRect(x: 28, y: 9, width: 10, height: 10)))
            path.move(to: p(46, -8))
            path.addLine(to: p(60, 0))
            path.addLine(to: p(46, 8))
            path.close()
        }
        branches.addSubview(ends)
        return branches
    }

    /// Round at its far end, with a mouth where the key goes in.
    private func drawSocket(_ frame: CGRect) {
        socket.frame = frame
        socket.isUserInteractionEnabled = false
        let wide = frame.width, high = frame.height, outline = UIBezierPath()
        outline.move(to: CGPoint(x: 10, y: 0))
        outline.addArc(withCenter: CGPoint(x: wide - 24, y: 24), radius: 24, startAngle: -.pi / 2, endAngle: 0, clockwise: true)
        outline.addArc(withCenter: CGPoint(x: wide - 24, y: high - 24), radius: 24, startAngle: 0, endAngle: .pi / 2, clockwise: true)
        outline.addArc(withCenter: CGPoint(x: 10, y: high - 10), radius: 10, startAngle: .pi / 2, endAngle: .pi, clockwise: true)
        outline.addArc(withCenter: CGPoint(x: 10, y: 10), radius: 10, startAngle: .pi, endAngle: .pi * 1.5, clockwise: true)
        outline.close()
        let inside = UIView(frame: socket.bounds), mask = CAShapeLayer(), edge = Shape(stroke: paint.mid, width: 4)
        mask.path = outline.cgPath
        inside.layer.mask = mask
        inside.backgroundColor = paint.track
        inner.backgroundColor = paint.fill
        inner.frame = CGRect(x: 0, y: 0, width: 0, height: high)
        inside.addSubview(inner)
        edge.shape.fillColor = nil
        edge.draw { $0.append(outline) }
        let mouth = UIView(frame: CGRect(x: -18, y: 10, width: 20, height: 72)), slit = UIView(frame: CGRect(x: 0, y: 11, width: 8, height: 50))
        mouth.backgroundColor = paint.mid
        mouth.layer.cornerRadius = 6
        slit.backgroundColor = paint.ground
        slit.layer.cornerRadius = 3
        mouth.addSubview(slit)
        for part in [inside, edge, mouth] { socket.addSubview(part) }
        addSubview(socket)
    }

    private func turn(_ front: [UIView], _ back: [UIView]) {
        turns += 1
        tap()
        UIView.animate(withDuration: 0.15, delay: 0, options: .curveEaseIn, animations: {
            self.turner.transform = .init(scaleX: 1, y: 0.05)
        }, completion: { _ in
            front.forEach { $0.isHidden = self.turns % 2 == 1 }
            back.forEach { $0.isHidden = self.turns % 2 == 0 }
            UIView.animate(withDuration: 0.15) { self.turner.transform = .identity }
        })
    }

    private func push(_ x: CGFloat) {
        guard x > stop - 24 else { back(); return }
        // Both sides have to fail, then one more turn does it
        guard failed.count == 2, refused >= enough, turns > failed.values.max()! else {
            if isHard && last == turns % 2 { fall(); return }
            last = turns % 2
            refused += 1
            bump = 1
            failed[turns % 2] = turns
            shake(plug)
            shake(socket)
            after(0.3) { [unowned self] in self.back() }
            return
        }
        plug.isUserInteractionEnabled = false
        tap(.heavy)
        UIView.animate(withDuration: 0.35) {
            self.plug.center.x = self.stop + 66
            self.inner.frame.size.width = self.socket.bounds.width
        }
        after(0.4) { [unowned self] in self.isIn = true; self.filled = 100 }
    }

    override func tick(_ dt: Double) { live(dt) }

    /// Until the robot has stretched.
    override func advance(_ dt: Double) {
        if isWon && robot.awakeFor < 0.9 { live(dt); return }
        super.advance(dt)
    }

    private func live(_ dt: Double) {
        bump = max(0, bump - dt * 2.4)
        robot.live(dt, bump: bump, isAwake: isIn, isCross: isHard && last == turns % 2 && plug.isHeld && plug.center.x > home + (stop - home) * 0.35, lit: refused)
    }

    private func back() { UIView.animate(withDuration: 0.2, delay: 0, options: .allowUserInteraction) { self.plug.center.x = self.home } }
}
