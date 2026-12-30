import UIKit

/// Someone knocks from inside the phone: knock back three times, on its back or on the table it lies on.
final class KnockKnock: Level {
    /// What the speaker plays, the phone would feel as a knock.
    override func loudness(of sound: Sounds.Name) -> Float { isWon ? 1 : 0 }

    private static let period = 3.9
    private var knocks: [Double] = []
    private var quiet = 0.0
    private var blow: Blow?
    /// The last time the phone was not still.
    private var stirred = 0.0
    private var smooth = SIMD3<Double>(0, 0.5, 0.87)
    private var nextKnock = 0.8
    private let door = Shape(), handle = Shape(), strokes = Shape()
    /// How much the handle still turns, and the strokes around the screen still call; from 1 to 0.
    private var turn: CGFloat = 0, call: CGFloat = 0
    private var lastTouch = -1.0
    override var usesMotion: Bool { true }

    /// Room for a whole door above the bar, with the number on it.
    override func build() {
        bar.center.y = (H * 0.82).rounded()
        let floor = bar.center.y - 18, top: CGFloat = 32, high = floor - top, half = (high * 0.29).rounded()
        // The frame and the sill stay, the door shakes in them
        let frame = Shape(stroke: paint.line, width: 3), sill = Shape(stroke: paint.ink, width: 3)
        frame.draw { path in
            path.move(to: CGPoint(x: -half - 9, y: floor))
            path.addLine(to: CGPoint(x: -half - 9, y: top - 1))
            path.addQuadCurve(to: CGPoint(x: -half - 1, y: top - 9), controlPoint: CGPoint(x: -half - 9, y: top - 9))
            path.addLine(to: CGPoint(x: half + 1, y: top - 9))
            path.addQuadCurve(to: CGPoint(x: half + 9, y: top - 1), controlPoint: CGPoint(x: half + 9, y: top - 9))
            path.addLine(to: CGPoint(x: half + 9, y: floor))
        }
        sill.draw { path in
            path.move(to: CGPoint(x: -half - 26, y: floor))
            path.addLine(to: CGPoint(x: half + 26, y: floor))
        }
        door.shape.strokeColor = paint.ink.cgColor
        door.shape.fillColor = nil
        door.shape.lineWidth = 3
        door.draw { $0.append(UIBezierPath(roundedRect: CGRect(x: -half, y: top, width: half * 2, height: high - 4), cornerRadius: 4)) }
        let panels = Shape(stroke: paint.ink, width: 2)
        panels.draw { path in
            for (from, to) in [(top + 14, top + high * 0.4), (top + high * 0.55, floor - 18)] {
                path.append(UIBezierPath(roundedRect: CGRect(x: 14 - half, y: from, width: half * 2 - 28, height: to - from), cornerRadius: 4))
            }
        }
        door.addSubview(panels)
        // It turns around its knob
        handle.shape.fillColor = paint.fill.cgColor
        handle.draw { path in
            path.append(UIBezierPath(ovalIn: CGRect(x: -6, y: -6, width: 12, height: 12)))
            path.append(UIBezierPath(roundedRect: CGRect(x: -24, y: -3.5, width: 26, height: 7), cornerRadius: 3.5))
        }
        strokes.shape.strokeColor = paint.ink.cgColor
        strokes.shape.lineWidth = 4
        for view in [frame, sill, door] { add(view, W / 2, 0) }
        add(handle, W / 2 + half - 14, top + high * 0.475)
        add(strokes, 0, 0)
        number.font = Fonts.heavy(60)
        number.fit().at(W / 2, top + 7 + high * 0.2)
        bringSubviewToFront(number)
    }

    private func rattle() { for view in [door, handle, number] as [UIView] { view.shakeSideways(5) } }

    /// Small strokes all around the screen: it comes from behind it.
    private func drawStrokes() {
        strokes.alpha = call
        guard call > 0 else { return }
        let long = 10 + 8 * abs(sin(call * 9)), gap: CGFloat = 8
        strokes.draw { path in
            func line(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
                path.move(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x + dx * long, y: y + dy * long))
            }
            for index in 1...9 {
                let x = self.W * CGFloat(index) / 10
                line(x, gap, 0, 1)
                line(x, self.H - gap, 0, -1)
            }
            for index in 1...4 {
                let y = self.H * CGFloat(index) / 5
                line(gap, y, 1, 0)
                line(self.W - gap, y, -1, 0)
            }
        }
    }

    override func tick(_ dt: Double) {
        turn = max(0, turn - CGFloat(dt) / 0.5)
        handle.transform = .init(rotationAngle: sin(turn * 12) * turn * 0.49)
        call = max(0, call - CGFloat(dt) / 1.2)
        drawStrokes()
        guard time >= nextKnock else { return }
        nextKnock = time + KnockKnock.period
        for index in 0..<3 {
            after(Double(index) * 0.26) { [unowned self] in
                // Its own knocks move the phone for longer than they last
                self.quiet = max(self.quiet, self.time + 0.75)
                self.tap(.rigid)
                Sounds.shared.play(.knock)
                self.rattle()
            }
        }
        quiet = time + 1.3
    }

    /// A knock on the glass moves the handle, and shows where knocking would count.
    override func touched(_ p: CGPoint) {
        lastTouch = time
        turn = 1
        call = 1
    }

    /// A knock comes out of the blue on a phone held still, is over at once, and pushes the phone away from the finger,
    /// through its screen. A hand that moves does none of the three, and starts the count again.
    override func moved(_ motion: Motion, _ dt: Double) {
        let jolt = motion.force - smooth, strength = (jolt * jolt).sum().squareRoot(), isLoud = strength > 0.32
        // What is still follows the hand, but hardly the jolts
        smooth += jolt * min(1, dt * (isLoud ? 1.5 : 12))
        let calm = time - stirred
        if strength > 0.13 { stirred = time }
        guard time > quiet, time - lastTouch > 0.35 else { blow = nil; return }
        if isLoud {
            if blow == nil { blow = Blow(start: time, end: time, wasCalm: calm > 0.12) }
            blow?.end = time
            if strength > blow!.strength { blow?.strength = strength; blow?.push = abs(jolt.z) }
        } else if let one = blow, time - stirred > 0.05 {
            blow = nil
            heard(one)
        } else if let one = blow, time - one.start > 0.3 {
            // Still trembling: it was the hand
            blow = nil
            startOver()
        }
        if let last = knocks.last, time - last > 1.1 { startOver() }
    }

    private func heard(_ blow: Blow) {
        guard blow.wasCalm, blow.end - blow.start < 0.08, blow.push > blow.strength * 0.7 else { startOver(); return }
        knocks.append(blow.start)
        rattle()
        nextKnock = max(nextKnock, time + 1.4)
        filled = Double(knocks.count) * 34
    }

    private func startOver() {
        knocks = []
        filled = 0
    }

    private struct Blow {
        let start: Double
        var end: Double
        let wasCalm: Bool
        /// At its strongest, and how much of it went through the screen.
        var strength = 0.0, push = 0.0
    }
}
