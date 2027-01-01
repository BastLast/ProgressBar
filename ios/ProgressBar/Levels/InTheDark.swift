import UIKit

/// Put the phone in the dark. No iPhone game may read its light sensor, but the phone has a dark mode; who is
/// already in the dark goes out into the light.
///
/// The bar is the branch of a tree; the owl that lives there sleeps until then, and the moon is the sign the phone
/// itself gives to its dark mode.
///
/// HARDCORE: the owl goes out at night, and comes home with the day: the phone has to come back to its own mode.
final class InTheDark: Level {
    override var whenLeft: WhenLeft { .burns }
    override var fuse: Double { 90 }
    /// Whether the owl has gone out, in the HARDCORE mode.
    private var isOut = false
    private struct Leaf { var x: CGFloat, y: CGFloat, age = 0.0 }

    /// From the place of a bar, down to the branch, the middle of the hole, and the moon above it.
    private static let branch: CGFloat = 140, hole: CGFloat = 44, moonY: CGFloat = -84, leafSeconds = 1.6
    /// Twigs: where along half of the bar, upwards or not, and how long.
    private static let twigs: [(place: CGFloat, side: CGFloat, long: CGFloat)] = [(-0.93, -1, 44), (-0.7, 1, 34), (-0.4, -1, 32), (-0.08, 1, 40), (0.14, -1, 42), (0.88, -1, 38)]
    /// Lines of the bark: where, from and to.
    private static let bark: [(x: CGFloat, from: CGFloat, to: CGFloat)] = [(-22, -160, -70), (18, -130, -40), (-44, 120, 190), (0, 122, 176), (36, 128, 210)]

    private var before: UIUserInterfaceStyle?
    private var change = 0.0

    private var sky: Picture!, moon: Picture!, owl: Picture!, leafage: Picture!
    private var life = 0.0, frames = 0
    /// How dark it is, from 0 to 1, as it is drawn.
    private var dark: CGFloat = 0
    /// Seconds the owl sulks, once woken up too early, and since it flew away.
    private var sulking = 0.0, flown: CGFloat = 0
    private var shiver: CGFloat = 0, nudge: CGFloat = 0
    private var leaves: [Leaf] = []

    private var reach: CGFloat { barWidth / 2 }
    private var trunk: CGFloat { reach * 0.56 }
    private var moonX: CGFloat { -reach * 0.62 }

    override func build() {
        bar.center.y = barY + InTheDark.branch
        sky = Picture(self, CGRect(x: -reach - 10, y: -barY, width: barWidth + 20, height: barY + 130), behind: true) { [unowned self] in self.sky($0) }
        moon = Picture(self, CGRect(x: moonX - 60, y: InTheDark.moonY - 60, width: 120, height: 120), behind: true) { [unowned self] in self.moon($0) }
        _ = Picture(self, CGRect(x: trunk - 116, y: -barY - 2, width: 330, height: H + 4), behind: true) { [unowned self] in self.tree($0) }
        // In the HARDCORE mode it is seen flying all the way out
        let sight = hard(CGRect(x: trunk - 240, y: -110, width: 430, height: 240), CGRect(x: -W / 2, y: -barY, width: W / 2 + trunk + 190, height: barY + 130))
        owl = Picture(self, sight, behind: true) { [unowned self] in self.owl($0) }
        leafage = Picture(self, CGRect(x: -reach - 30, y: 0, width: barWidth + 60, height: H - barY), behind: true) { [unowned self] in self.leafage($0) }
    }

    override func tick(_ dt: Double) {
        live(dt)
        guard let window, window.traitCollection.userInterfaceStyle != .unspecified else { return }
        let now = window.traitCollection.userInterfaceStyle
        before = before ?? now
        // Going to the background, the phone tries both modes to take its pictures: only a lasting change counts
        change = (now == before) != isOut ? 0 : change + dt
        guard change > 0.15 else { return }
        if isHard && !isOut {
            filled = min(50, filled + dt * 125)
            if filled == 50 { isOut = true; change = 0 }
        } else {
            filled += dt * 250
        }
    }

    override func slept() { change = 0 }

    override func down(_ p: CGPoint) {
        let x = p.x - W / 2, y = p.y - barY
        if hypot(x - moonX, y - InTheDark.moonY) < 62 {
            nudge = 1
        } else if abs(x - trunk) < 76 {
            sulking = 1.3
            shiver = 1
        } else if abs(y - InTheDark.branch) < 60 {
            shiver = 1
            for leaf in 0..<3 { leaves.append(Leaf(x: x + CGFloat(leaf) * 26 - 26, y: InTheDark.branch - 20 + CGFloat(leaf % 2) * 12)) }
        } else {
            return
        }
        Sounds.shared.play(.press, share: 0.5)
        tap()
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        dark = dark.towards(isHard ? (isOut && !isWon ? 1 : CGFloat(filled) / 50).clamped(0, isWon ? 0 : 1) : CGFloat(filled) / 100, 9, dt)
        sulking = max(0, sulking - dt)
        shiver = shiver.towards(0, 4, dt)
        nudge = nudge.towards(0, 2.4, dt)
        // Gone when the night has come, and home again with the day
        flown = (isHard ? isOut && !isWon : isWon) ? flown + CGFloat(dt) : 0
        for index in leaves.indices {
            leaves[index].age += dt
            leaves[index].y += 46 * CGFloat(dt)
            leaves[index].x += CGFloat(sin(leaves[index].age * 5)) * 60 * CGFloat(dt)
        }
        leaves.removeAll { $0.age > InTheDark.leafSeconds }
        moon.transform = CGAffineTransform(rotationAngle: CGFloat(sin(life * .pi / 2)) * 0.18 + 0.45 * nudge * CGFloat(sin(life * 16)))
        owl.redraw()
        leafage.redraw()
        // The stars are in no hurry
        frames += 1
        if frames % 4 == 0 { sky.redraw() }
    }

    private func sky(_ on: Picture) {
        for star in 0..<32 {
            let x = -reach + CGFloat(star * 137 % 100) / 50 * reach, y = -156 + CGFloat(star * 61 % 100) / 100 * 230
            if abs(x) < 110 && y < -30 || hypot(x - moonX, y - InTheDark.moonY) < 54 { continue }
            on.star(star, x, y, (0.14 + 0.7 * dark) * (0.7 + 0.3 * CGFloat(sin(life * 1.7 + Double(star) * 2))))
        }
    }

    private func moon(_ on: Picture) {
        on.at(moonX, InTheDark.moonY) {
            on.circle(0, 0, 38, paint.fill, line: 7)
            on.fill(.from(0, -38) {
                $0.addArc(withCenter: .zero, radius: 38, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
                $0.close()
            }, paint.fill)
        }
    }

    private func tree(_ on: Picture) {
        on.at(trunk, 0) {
            let top = -barY - 6, low = H - barY + 6, branch = InTheDark.branch, hole = InTheDark.hole, bark = on.shade(0.22)
            // Another branch, out of reach
            on.stroke(.from(44, -66) { $0.bend(110, -84, 190, -130) }, bark, 15)
            on.stroke(.from(112, -88) { $0.bend(134, -116, 138, -150) }, bark, 8)
            on.fill(.from(-46, top) {
                $0.curve(-58, -60, -74, 20, -66, branch - 40)
                $0.bend(-62, branch + 30, -112, low)
                $0.to(112, low)
                $0.bend(66, branch + 20, 64, branch - 40)
                $0.curve(70, 20, 54, -60, 48, top)
                $0.close()
            }, bark)
            for line in InTheDark.bark { on.stroke(.from(line.x, line.from) { $0.bend(line.x + 7, (line.from + line.to) / 2, line.x - 2, line.to) }, on.shade(0.38), 3.5) }
            on.oval(-54, hole - 60, 54, hole + 60, on.shade(0.38))
            on.oval(-46, hole - 52, 46, hole + 52, paint.ground)
        }
    }

    /// At the bottom of its hole by day, then at its window, and away.
    private func owl(_ on: Picture) {
        let x = trunk + CGFloat(sin(Double(shiver) * 30)) * 3 * shiver, hole = InTheDark.hole
        if flown > 0 {
            let far = flown / 0.5, size = 1 + 0.7 * far
            on.at(x - 150 * far * far, hole + 6 - 60 * far, scale: CGSize(width: size, height: size)) { bird(on, 1, min(1, flown * 7)) }
            return
        }
        on.clip(UIBezierPath(ovalIn: CGRect(x: trunk - 46, y: hole - 52, width: 92, height: 104))) {
            let breath = CGFloat(sin(life * 2)) * 1.5 * (1 - dark)
            on.at(x, hole + 6 + 20 * (1 - dark) + breath + (sulking > 0 ? 5 : 0)) { bird(on, sulking > 0 ? 0 : dark, 0) }
        }
    }

    /// With its eyes and its wings more or less open.
    private func bird(_ on: Picture, _ awake: CGFloat, _ wings: CGFloat) {
        if wings > 0 {
            let flap = CGFloat(sin(life * 34)) * 16
            for side in [-1, 1] as [CGFloat] {
                let far = side * wings
                on.part(.from(side * 20, -6) {
                    $0.bend(far * 60, -54 + flap, far * 112, -30 + flap)
                    $0.bend(far * 104, -6 + flap, far * 88, -4 + flap)
                    $0.bend(far * 82, 14 + flap, far * 62, 10)
                    $0.bend(far * 50, 30, side * 22, 26)
                    $0.close()
                }, on.shade(0.45))
            }
        }
        on.part(.from(-37, -44) {
            $0.bend(-20, -32, 0, -32)
            $0.bend(20, -32, 37, -44)
            $0.curve(38, -20, 42, 20, 30, 46)
            $0.bend(0, 64, -30, 46)
            $0.curve(-42, 20, -38, -20, -37, -44)
            $0.close()
        }, on.shade(0.6))
        on.oval(-22, 8, 22, 60, on.shade(0.85))
        for feather in 0..<5 {
            let x = CGFloat(feather % 3 - 1) * 12 + (feather > 2 ? 6 : 0), y = 24 + CGFloat(feather / 3) * 11
            on.stroke(.from(x - 4, y) { $0.bend(x, y + 6, x + 4, y) }, on.shade(0.45), 2.6)
        }
        // By day it opens one eye now and then, hardly
        let peek: CGFloat = sulking <= 0 && life.truncatingRemainder(dividingBy: 5.2) > 4.4 ? 0.22 : 0
        eye(on, -16, max(awake, peek))
        eye(on, 16, awake)
        on.part(.through(-5, 2, 5, 2, 0, 13), paint.fill, gap: 2)
    }

    private func eye(_ on: Picture, _ x: CGFloat, _ open: CGFloat) {
        on.at(x, -10) {
            on.circle(0, 0, 18, paint.ground)
            on.circle(0, 0, 15.5, open > 0.1 ? paint.ink : on.shade(0.75))
            guard open > 0.1 else {
                on.stroke(.from(-9, 2) { $0.bend(0, 9, 9, 2) }, paint.ground, 3.2)
                return
            }
            let lid = -15.5 + 31 * (1 - open)
            on.clip(.box(-16, lid, 16, 16, 0)) {
                on.circle(0, 0, 12.5, paint.fill)
                on.circle(0, 0, 5 + 4 * dark, paint.ground)
                on.circle(3.5, -3.5, 2.6, paint.ink)
            }
            if open < 0.97 {
                on.clip(.box(-16, -16, 16, lid, 0)) { on.circle(0, 0, 15.5, on.shade(0.75)) }
                on.stroke(-14, lid, 14, lid, paint.ground, 3)
            }
        }
    }

    private func leafage(_ on: Picture) {
        // Twigs that grow from the bar
        for (index, twig) in InTheDark.twigs.enumerated() {
            let turn = CGFloat(sin(life * 1.3 + Double(index) * 1.7)) * 3 + CGFloat(sin(life * 40)) * 7 * shiver
            on.at(twig.place * reach, InTheDark.branch + twig.side * 5, turn: turn) {
                let long = twig.side * twig.long
                on.stroke(.from(0, 0) { $0.bend(4, long * 0.5, 14, long) }, paint.track, 6)
                for (along, lean) in [(0.5, 60), (0.75, -70), (1, 8)] as [(CGFloat, CGFloat)] {
                    on.at(14 * along * along, long * along, turn: lean + (twig.side > 0 ? 180 : 0)) { leaf(on, 1) }
                }
            }
        }
        for one in leaves { on.at(one.x, one.y, turn: CGFloat(sin(one.age * 5)) * 50) { leaf(on, CGFloat(min(1, (InTheDark.leafSeconds - one.age) * 2))) } }
        // And fireflies, one more each time it gets darker
        for fly in 0..<7 {
            let lit = ((dark - CGFloat(fly) * 0.1) * 5).clamped(0, 1) * (0.6 + 0.4 * CGFloat(sin(life * 3 + Double(fly) * 2)))
            guard lit > 0.02 else { continue }
            let x = (-0.85 + CGFloat(fly) * 0.19) * reach + CGFloat(sin(life * 0.7 + Double(fly) * 2.3)) * 34
            let y = 24 + CGFloat(fly * 53 % 70) + CGFloat(sin(life * 1.1 + Double(fly) * 1.3)) * 20
            on.circle(x, y, 12, paint.fill.withAlphaComponent(0.22 * lit))
            on.circle(x, y, 4, paint.fill.withAlphaComponent(lit))
        }
    }

    private func leaf(_ on: Picture, _ seen: CGFloat) {
        on.fill(.from(0, 0) {
            $0.bend(-11, -12, 0, -26)
            $0.bend(11, -12, 0, 0)
        }, on.shade(0.38).withAlphaComponent(seen))
    }
}
