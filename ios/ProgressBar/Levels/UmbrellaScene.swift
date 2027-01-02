import UIKit

/// All that is seen of the level of the umbrella.
extension Umbrella {
    private static let steps = 24, panels = 4, holder: CGFloat = -43, size: CGFloat = 1.28

    func draw() {
        let line = Umbrella.line
        pictures = [
            Picture(self, CGRect(x: -W / 2, y: Umbrella.ground - 6, width: W, height: 20)) { [unowned self] in self.ground($0) },
            Picture(self, CGRect(x: Umbrella.holder - 76, y: 10, width: 152, height: line - 20)) { [unowned self] in self.holder($0) },
            Picture(self, CGRect(x: -Umbrella.half - 30, y: line - 34, width: Umbrella.half * 2 + 60, height: 56)) { [unowned self] in self.trough($0) }
        ]
        if isHard { pictures.append(Picture(self, CGRect(x: reach - 110, y: 36, width: 152, height: 164)) { [unowned self] in self.pennant($0) }) }
        // What leans: its origin is the hand
        canopy.isUserInteractionEnabled = false
        addSubview(canopy)
        let handle = UIBezierPath.from(0, -Umbrella.long - 16) {
            $0.to(0, 24)
            $0.curve(0, 42, 24, 42, 24, 26)
        }
        for (color, width) in [(paint.ground, 13), (paint.ink.over(paint.ground, 0.75), 5)] as [(UIColor, CGFloat)] {
            let shape = Shape(stroke: color, width: width)
            shape.shape.path = handle.cgPath
            canopy.addSubview(shape)
        }
        stream.shape.fillColor = nil
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.lineCap = .round
        canopy.addSubview(stream)
        let area = CGRect(x: -Umbrella.wide - 8, y: -Umbrella.long - 96, width: Umbrella.wide * 2 + 16, height: 184)
        let cloth = Picture(self, area) { [unowned self] in self.cloth($0) }
        canopy.addSubview(cloth)
        cloth.frame = area
        pictures.append(cloth)
        pictures.append(Picture(self, CGRect(x: -60, y: 84, width: 90, height: 80)) { [unowned self] in self.hands($0) })
    }

    private var reach: CGFloat { barWidth / 2 }

    /// Wet on both sides, and dry between.
    private func ground(_ on: Picture) {
        on.stroke(-W / 2 - 9, Umbrella.ground + 3, W / 2 + 9, Umbrella.ground + 3, on.shade(0.3), 5)
        for side in [-1, 1] as [CGFloat] {
            let wave = CGFloat(sin(life * 2 + Double(side))) * 5
            on.oval(side * 262 - 52 - wave, Umbrella.ground - 1, side * 262 + 52 + wave, Umbrella.ground + 9, paint.fill.withAlphaComponent(0.55))
        }
    }

    /// It hangs, then tells of the wind before it is there.
    private func pennant(_ on: Picture) {
        on.at(reach - 34, Umbrella.ground) {
            on.stroke(0, 0, 0, -150, on.shade(0.45), 5)
            on.circle(0, -152, 5, on.shade(0.6))
            // It points where the wind goes
            let out = pennant, flap = CGFloat(sin(life * 17)) * 7 * out, way = -wind
            on.part(.from(0, -146) {
                $0.bend(way * 20 * out, -142 - flap * 0.6, way * (10 + 52 * out), -128 + 44 * (1 - out) + flap)
                $0.bend(way * 16 * out, -118 + flap * 0.5, 0, -114)
                $0.close()
            }, out > 0.5 ? paint.fill : on.shade(0.6))
        }
    }

    /// The bar, whose water is never quite still.
    private func trough(_ on: Picture) {
        let half = Umbrella.half, line = Umbrella.line, thick = Umbrella.thick, outline = UIBezierPath.box(-half, line - thick / 2, half, line + thick / 2, thick / 2)
        on.stroke(outline, paint.ground, 9)
        on.fill(outline, paint.track)
        let edge = -half + 2 * half * min(1, water / 100)
        if water > 0 {
            on.clip(outline) {
                on.fill(.from(-half, line + thick) {
                    $0.to(-half, line - thick)
                    $0.to(edge, line - thick)
                    $0.bend(edge + 5 * CGFloat(sin(life * 7)), line, edge, line + thick)
                    $0.close()
                }, paint.fill)
            }
        }
        guard brimming > 0 else { return }
        let fall = CGFloat(min(1, brimming * 6))
        for side in [-1, 1] as [CGFloat] {
            on.stroke(.from(side * (half - 14), line - thick / 2) { $0.bend(side * (half + 20), line - 26, side * (half + 20), line - 20 + 36 * fall) }, paint.fill, 11)
        }
    }

    /// Down the handle, as much as the bowl lets go.
    func showStream() {
        stream.isHidden = running < 0.05
        guard !stream.isHidden else { return }
        stream.shape.lineWidth = min(9, 3 + running * 2.4)
        stream.draw { path in
            path.move(to: CGPoint(x: 0, y: -Umbrella.long))
            for step in 0...12 {
                let y = CGFloat(step)
                path.to(sin(y * 1.3 - CGFloat(life) * 22) * 1.8, -Umbrella.long + y * (Umbrella.long + Umbrella.line - Umbrella.hand - 10) / 12)
            }
        }
    }

    /// In four panels, and the water in it once it is a bowl; the hand is at the origin.
    private func cloth(_ on: Picture) {
        let wide = Umbrella.wide, left = cloth(-1), right = cloth(1), top = cloth(0)
        func edge(_ along: CGFloat) -> CGFloat { left + (right - left) * (along + 1) / 2 }
        let panels = CGFloat(Umbrella.panels)
        let outline = UIBezierPath.from(-wide, left) {
            for step in 1...Umbrella.steps {
                let along = CGFloat(step * 2) / CGFloat(Umbrella.steps) - 1
                $0.to(along * wide, self.cloth(along))
            }
            for panel in (1...Umbrella.panels).reversed() {
                // Its edge curves up between the ribs, or down once it is turned over
                let to = CGFloat(panel - 1) * 2 / panels - 1, middle = to + 1 / panels
                $0.bend(middle * wide, edge(middle) - (edge(middle) - self.cloth(middle)) * 0.35, to * wide, edge(to))
            }
            $0.close()
        }
        on.stroke(outline, paint.ground, 14)
        on.fill(outline, on.shade(0.4))
        on.clip(outline) {
            for panel in stride(from: 0, to: Umbrella.panels, by: 2) {
                let from = CGFloat(panel) * 2 / panels - 1, to = CGFloat(panel + 1) * 2 / panels - 1
                on.fill(.from(0, top) {
                    $0.bend(from * wide * 0.7, top, from * wide, edge(from))
                    $0.to(to * wide, edge(to))
                    $0.bend(to * wide * 0.7, top, 0, top)
                    $0.close()
                }, on.shade(0.58))
            }
            if isBowl && bowl > 0.1 { pool(on, top) }
        }
        on.stroke(outline, paint.ink, 4.5)
        on.stroke(0, top - 3, 0, top - 15, paint.ink, 5)
    }

    /// Level, however the bowl leans.
    private func pool(_ on: Picture, _ bottom: CGFloat) {
        let high = Umbrella.deep * 0.94 * min(1, (bowl / Umbrella.fullBowl).squareRoot()), wide = Umbrella.wide * 1.4
        on.at(0, bottom - high, turn: -lean) {
            on.fill(.from(-wide, 0) {
                for step in 0...Umbrella.steps {
                    let along = CGFloat(step) * 2.8 / CGFloat(Umbrella.steps) - 1.4
                    $0.to(along * Umbrella.wide, sin(along * 9 + CGFloat(life) * 5) * 2.2)
                }
                $0.to(wide, 200)
                $0.to(-wide, 200)
                $0.close()
            }, paint.fill)
        }
    }

    /// Small, in a raincoat, and in no mood for this.
    private func holder(_ on: Picture) {
        let turn = lean * 0.35 + wind * blow * 4 + CGFloat(sin(life * 2)) * 0.8
        on.at(Umbrella.holder, Umbrella.line - Umbrella.thick / 2 - stretch * 12, turn: turn, scale: CGSize(width: Umbrella.size, height: Umbrella.size)) {
            // On tiptoe, when the umbrella goes up
            for side in [-9, 9] as [CGFloat] { on.stroke(side, -8, side, 6 + stretch * 8, on.shade(0.6), 10) }
            on.part(.through(-13, -48, 13, -48, 22, -2, -22, -2), paint.fill, round: 7)
            for button in 0...1 { on.circle(1, -34 + CGFloat(button) * 15, 2.6, paint.ground) }
            on.circle(0, -66, 25, paint.ground)
            on.circle(0, -66, 21, paint.ink)
            face(on)
            // A hat against the rain, which droops when it is wet
            let droop = soaked * 7
            on.part(.from(-27, -72 + droop) {
                $0.bend(-20, -76, -17, -80)
                $0.curve(-15, -102, 15, -102, 17, -80)
                $0.bend(20, -76, 27, -72 + droop)
                $0.bend(0, -82, -27, -72 + droop)
                $0.close()
            }, paint.fill, gap: 3)
            guard soaked > 0.25 else { return }
            for side in [-1, 1] as [CGFloat] {
                let gone = CGFloat((life * 1.7 + 1 + Double(side) * 0.25).truncatingRemainder(dividingBy: 1))
                on.circle(side * 27, -68 + droop + gone * 40, 2.8 * (1 - gone), paint.fill)
            }
        }
    }

    private func face(_ on: Picture) {
        let isShocked = brimming > 0
        // At the finger that pulls, at the wind to come, or at you
        let look = finger.map { CGPoint(x: (($0.x - Umbrella.holder) / 90).clamped(-1, 1), y: (($0.y - 100) / 90).clamped(-1, 1)) }
            ?? CGPoint(x: pennant > 0.3 ? wind : 0.25, y: isBowl ? -1 : 0)
        let blink = life.truncatingRemainder(dividingBy: 3.7) < 0.12 && !isShocked
        for side in [-1, 1] as [CGFloat] {
            let x = side * 7.5 + look.x * 2.5, y = -64 + look.y * 2
            if blink { on.stroke(x - 3, y, x + 3, y, paint.ground, 2.6) } else { on.circle(x, y, isShocked ? 4.4 : 3.2, paint.ground) }
            // Its brows say it all
            if !isShocked { on.stroke(x - side * 5, y - 2, x + side * 5.5, y - 7.5, paint.ground, 2.8) }
        }
        if isShocked {
            on.oval(-3.5 + look.x * 2, -56, 3.5 + look.x * 2, -48, paint.ground)
        } else {
            on.stroke(.from(-5 + look.x * 2, -51) { $0.bend(look.x * 2, -56 - 2 * soaked, 5 + look.x * 2, -51) }, paint.ground, 2.8)
        }
    }

    /// Both on the handle.
    private func hands(_ on: Picture) {
        let lift = stretch * 12
        for hand in 0...1 {
            let low = CGFloat(hand), place = onStage(0, -2 + low * 13)
            let arm = UIBezierPath.from(Umbrella.holder + 13, Umbrella.line - Umbrella.thick / 2 - 52 + low * 9 - lift) { $0.bend((Umbrella.holder + place.x) / 2 + 6, place.y + 8 - lift, place.x - 3, place.y - lift) }
            on.stroke(arm, paint.ground, 17)
            on.stroke(arm, paint.fill, 10)
            on.circle(place.x, place.y - lift, 7, paint.ink)
        }
    }
}
