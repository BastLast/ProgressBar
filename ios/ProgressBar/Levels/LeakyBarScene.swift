import UIKit

/// All that is seen of the level of the pipe.
extension LeakyBar {
    func draw() {
        let pipe = LeakyBar.pipe
        pictures = [
            Picture(self, CGRect(x: reach - 62, y: -96, width: 72, height: 80)) { [unowned self] in self.gauge($0) },
            Picture(self, CGRect(x: 4 - reach, y: -82, width: 56, height: 70)) { [unowned self] in self.tap($0) },
            Picture(self, CGRect(x: -W / 2, y: -pipe - 16, width: W, height: pipe * 2 + 32)) { [unowned self] in self.pipe($0) }
        ]
        for hole in holes {
            let middle = x(hole), left = hole.way < 0 ? middle - 176 : middle - 24
            jets.append(Picture(self, CGRect(x: left, y: -106, width: 200, height: 320)) { [unowned self] in self.jet($0, hole) })
        }
        swimmer = Picture(self, CGRect(x: -62, y: -64, width: 124, height: 94)) { [unowned self] in self.duck($0) }
        water.shape.fillColor = paint.fill.cgColor
        water.shape.strokeColor = paint.ground.cgColor
        water.shape.lineWidth = 3
        water.frame = CGRect(x: W / 2, y: barY, width: 0, height: 0)
        addSubview(water)
        for hole in holes {
            clamps.append(Picture(self, CGRect(x: x(hole) - 70, y: -84, width: 140, height: 168)) { [unowned self] in self.front($0, hole) })
        }
        (jets + clamps).forEach { $0.isHidden = true }
    }

    /// Only what moves is drawn again.
    func show() {
        pictures.forEach { $0.redraw() }
        swimmer.center = CGPoint(x: W / 2 + duck, y: barY + surface + CGFloat(sin(life * 2.6)) * 2.5 - hop + 4 - 17)
        swimmer.redraw()
        for (index, hole) in holes.enumerated() {
            let isSpurting = hole.isOpen && !isHeld(hole)
            jets[index].isHidden = !isSpurting
            if isSpurting { jets[index].redraw() }
            let isSeen = hole.isShut || hole.isOpen && (isHeld(hole) || hole.held > 0.03)
            if isSeen && (clamps[index].isHidden || hole.held > 0 || hole.loose > 0 || hole.mended < 0.8) { clamps[index].redraw() }
            clamps[index].isHidden = !isSeen
        }
        water.draw { path in
            path.move(to: CGPoint(x: -W / 2 - 4, y: H - barY + 4))
            for x in stride(from: -W / 2 - 4, through: W / 2 + 16, by: 9) {
                path.to(x, surface + CGFloat(sin(Double(x) * 0.035 + life * 2.4) * 2.4 + sin(Double(x) * 0.09 - life * 3) * 1.2))
            }
            path.to(W / 2 + 16, H - barY + 4)
            path.close()
        }
    }

    /// What the glass of the pipe looks like, swollen where it is about to burst.
    private func outline() -> UIBezierPath {
        let steps = 90, path = UIBezierPath()
        for up in [-1, 1] as [CGFloat] {
            for step in 0...steps {
                // Over it from the left, and back under it
                let x = -up * (-reach + 2 * reach * CGFloat(step) / CGFloat(steps))
                var wide = LeakyBar.pipe
                for hole in holes where hole.strain > 0 {
                    let near = (x - self.x(hole)) / 26
                    wide += exp(-near * near) * hole.strain * (9 + 1.6 * CGFloat(sin(life * 55)))
                }
                if step == 0 && up == -1 { path.move(to: CGPoint(x: x, y: up * wide)) } else { path.to(x, up * wide) }
            }
        }
        path.close()
        return path
    }

    private func pipe(_ on: Picture) {
        let pipe = LeakyBar.pipe, glass = outline()
        on.box(-W / 2 - 4, 2 - pipe, -reach, pipe - 2, 0, on.shade(0.45))
        on.stroke(glass, paint.ground, 8)
        on.fill(glass, paint.track)
        on.clip(glass) {
            let edge = -reach + 2 * reach * CGFloat(level) / 100
            if level > 0 {
                // It comes as a wave does, lower in front
                on.fill(.from(-reach, 40) {
                    $0.to(-reach, -40)
                    $0.to(edge - 12, -40)
                    $0.bend(edge - 8 + 5 * CGFloat(sin(life * 9)), 0, edge, 40)
                    $0.close()
                }, paint.fill)
                for index in 0..<12 {
                    let x = -reach + CGFloat((Double(index) * 97 + life * 62).truncatingRemainder(dividingBy: Double(2 * reach)))
                    if x < edge - 22 { on.circle(x, 7 * CGFloat(sin(Double(index) * 2.3 + life * 2)), 2.5 + CGFloat(index % 3), paint.ground.withAlphaComponent(0.4), line: 2.4) }
                }
            }
            on.stroke(12 - reach, 7 - pipe, reach - 12, 7 - pipe, paint.ink.withAlphaComponent(0.22), 3.5)
        }
        // Its joints, where it will not burst
        for joint in [0, 0.09, 0.48, 0.78, 1] as [CGFloat] {
            on.at(-reach + 2 * reach * joint, 0) {
                on.box(-10, -pipe - 10, 10, pipe + 10, 5, paint.ground)
                on.box(-6, -pipe - 7, 6, pipe + 7, 4, on.shade(0.55))
                for side in [-1, 1] as [CGFloat] { on.circle(0, side * (pipe + 1), 2.2, paint.ground) }
            }
        }
        for hole in holes where !hole.isShut { on.at(x(hole), 0) { crack(on, hole) } }
    }

    /// Hardly seen at first, then it opens.
    private func crack(_ on: Picture, _ hole: Hole) {
        let wide = hole.isOpen ? 1 : hole.strain * 0.7
        if wide > 0 {
            for ray in 0..<6 {
                let at = CGFloat(ray) * 1.05 + 0.4, far = (11 + CGFloat(ray % 3) * 4) * wide
                on.stroke(.through(5 * cos(at) * wide, 5 * sin(at) * wide, far * 0.6 * cos(at + 0.25), far * 0.6 * sin(at + 0.25), far * cos(at), far * sin(at), isClosed: false), paint.ground, 2.6)
            }
        }
        if hole.isOpen { on.fill(.through(-7, -3, -2, -8, 4, -6, 8, 1, 3, 7, -5, 6), paint.ground) }
    }

    /// Where the water comes from: a wheel that somebody has left open.
    private func tap(_ on: Picture) {
        let metal = on.shade(0.45), x = 32 - reach
        on.stroke(x, -LeakyBar.pipe, x, -48, metal, 9)
        on.at(x, -54) {
            on.circle(0, 0, 24, paint.ground)
            for spoke in 0...2 { on.at(0, 0, turn: wheel + CGFloat(spoke) * 60) { on.stroke(0, -18, 0, 18, paint.fill, 4.5) } }
            on.circle(0, 0, 19, paint.fill, line: 6)
            on.circle(0, 0, 5, paint.ink)
        }
    }

    /// Its needle goes up with the bar, and trembles when it is about to burst.
    private func gauge(_ on: Picture) {
        let x = reach - 26
        on.stroke(x, -LeakyBar.pipe, x, -40, on.shade(0.45), 9)
        on.at(x, -62) {
            on.circle(0, 0, 30, on.shade(0.45))
            on.circle(0, 0, 25, paint.ground)
            for mark in 0...8 {
                let at = CGFloat(150 + mark * 30) * .pi / 180
                on.stroke(20 * cos(at), 20 * sin(at), 16 * cos(at), 16 * sin(at), mark > 5 ? paint.fill : on.shade(0.6), 3)
            }
            let strain = holes.map { max($0.strain, $0.loose) }.max() ?? 0
            on.at(0, 0, turn: 150 + 2.4 * CGFloat(level) + strain * 7 * CGFloat(sin(life * 60))) { on.stroke(-4, 0, 17, 0, paint.ink, 3.6) }
            on.circle(0, 0, 4, paint.ink)
        }
    }

    /// An arch that grows with the pressure.
    private func jet(_ on: Picture, _ hole: Hole) {
        let falls = falls(hole), from = x(hole)
        func strand(_ share: CGFloat) -> UIBezierPath {
            .from(from, 0) {
                for step in 0...18 {
                    let place = self.jet(hole, falls * CGFloat(step) / 18)
                    $0.to(from + (place.x - from) * share + CGFloat(sin(Double(step) * 1.1 - self.life * 30)) * 1.4, min(place.y, self.surface))
                }
            }
        }
        let main = strand(1)
        // In front of the pipe, which is full of the same water
        on.stroke(main, paint.ground, 20)
        on.stroke(main, paint.fill, 10)
        for share in [0.91, 1.09] as [CGFloat] { on.stroke(strand(share), paint.fill, 4) }
    }

    private func front(_ on: Picture, _ hole: Hole) {
        on.at(x(hole), 0) {
            if hole.isOpen && isHeld(hole) { squirts(on, hole) }
            if hole.isShut || hole.held > 0.03 { clamp(on, hole, hole.isShut ? 1 : CGFloat(min(1, hole.held / patch))) }
        }
    }

    /// What the finger flattens comes out all around it.
    private func squirts(_ on: Picture, _ hole: Hole) {
        let left = 1 - CGFloat(min(1, hole.held / patch))
        guard left > 0.1 else { return }
        for ray in 0..<10 {
            on.at(0, 0, turn: (ray < 5 ? 0 : 180) - 52 + CGFloat(ray % 5) * 26) {
                on.fill(.through(24, -3.5, 27 + (22 + 14 * CGFloat(sin(life * 50 + Double(ray) * 2))) * left, 0, 24, 3.5), paint.fill)
            }
        }
    }

    /// It comes by stages: its two halves, then a bolt on each side; and holds.
    private func clamp(_ on: Picture, _ hole: Hole, _ done: CGFloat) {
        let far = 1 - min(1, done / CGFloat(LeakyBar.bolts[0])), apart = far * far * 40, pipe = LeakyBar.pipe
        let beat = 1 + (hole.isShut ? 0.22 * CGFloat(exp(-hole.mended * 9)) : 0)
        on.at(0, 0, turn: hole.loose * 9 * CGFloat(sin(life * 48)), scale: CGSize(width: beat, height: beat)) {
            for side in [-1, 1] as [CGFloat] {
                on.at(0, side * (apart + hole.loose * 5)) {
                    on.box(-22, side < 0 ? -pipe - 9 : -1, 22, side < 0 ? 1 : pipe + 9, 7, paint.ground)
                    on.box(-18, side < 0 ? -pipe - 5 : 1, 18, side < 0 ? -1 : pipe + 5, 5, on.shade(0.6))
                    let bolt = ((done - CGFloat(LeakyBar.bolts[side < 0 ? 0 : 1])) / 0.2).clamped(0, 1)
                    guard bolt > 0 else { return }
                    on.at(0, side * (pipe + 9 + (1 - bolt) * 22 + hole.loose * 9), turn: bolt * 180 + hole.loose * 500) {
                        on.box(-9, -7, 9, 7, 3, paint.ground)
                        on.box(-6.5, -4.5, 6.5, 4.5, 2, paint.ink)
                    }
                }
            }
        }
    }

    /// Half under water; it jumps when it is touched, and when the work is done.
    private func duck(_ on: Picture) {
        let size: CGFloat = 1.2, face = abs(facing) < 0.25 ? (facing < 0 ? -0.25 : 0.25) : facing
        on.at(0, 0, scale: CGSize(width: face * size, height: size)) {
            on.at(0, 0, turn: CGFloat(sin(life * 2.6 + 1)) * 3 - min(16, hop * 0.4)) {
                on.part(.from(-31, -19) {
                    $0.curve(-22, -12, -12, -16, -2, -15)
                    $0.to(22, -15)
                    $0.curve(26, 2, 14, 12, -4, 12)
                    $0.curve(-22, 12, -30, 0, -31, -19)
                    $0.close()
                }, paint.ink)
                on.circle(14, -27, 17, paint.ground)
                on.circle(14, -27, 13.5, paint.ink)
                on.stroke(14, -16, 12, -8, paint.ink, 15)
                // It quacks as long as it is in the air
                let open: CGFloat = hop > 0 ? 6 : 0
                on.part(.through(27, -29 - open * 0.3, 39, -27 - open, 27, -25), paint.fill, gap: 2)
                if open > 0 { on.part(.through(27, -25, 37, -20, 27, -22), paint.fill, gap: 0) }
                // Up at what leaks
                on.circle(18, trouble == nil ? -30 : -32, 2.8, paint.ground)
                on.at(-4, -7, turn: hop > 0 ? 32 + 26 * CGFloat(sin(life * 38)) : 4 * CGFloat(sin(life * 2.6))) {
                    on.fill(.from(6, -5) { $0.curve(2, 9, -14, 9, -20, -4); $0.bend(-8, -2, 6, -5); $0.close() }, on.shade(0.7))
                }
            }
        }
    }
}
