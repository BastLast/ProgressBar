import UIKit

/// Tilt the phone until it stands up, on either end. A whole scene lies on its side: a rocket on its launch pad, held by
/// a tower that is the bar. Everything in it sags, until the sky is where it should be.
///
/// In the hard version it is held still until it leaves, then a second one wants the other end of the phone.
final class StandUp: Level {
    private struct Puff { let x: CGFloat, y: CGFloat, drift: CGFloat, size: CGFloat; var age = 0.0 }

    /// From the place of a bar, down to the middle of the rocket, and to the bar.
    private static let axis: CGFloat = 64, towerY: CGFloat = 158, long: CGFloat = 262, puffSeconds = 0.8
    private static let trees: [(y: CGFloat, size: CGFloat)] = [(-132, 0.8), (-94, 1.15), (-48, 0.9)]

    override var usesMotion: Bool { true }
    private var standing: Standing?

    /// What turns round when the phone is raised on its other end, and what is in it.
    private let stage = UIView()
    private var pictures: [Picture] = [], rocket: Picture!
    private var life = 0.0
    /// 1 when the sky is on the left, -1 when it is on the right, and where it is going.
    private var side: CGFloat = 1, goal: CGFloat = 1
    /// How far it stands, from 0 to 1, as it is drawn.
    private var stood: CGFloat = 0
    /// From 0 to 1, how hard its engine coughs, by itself from time to time or when it is touched.
    private var cough: CGFloat = 0, nextCough = 1.6, gone: CGFloat = 0
    private var puffs: [Puff] = [], nextPuff: CGFloat = 0, frames = 0

    /// In the hard version: how many rockets have left, for how long the phone has stood, and whether one is leaving.
    private(set) var left = 0
    private var held = 0.0, leaves = false
    private static let hold = 1.5
    private var reach: CGFloat { barWidth / 2 }
    /// The ground is where the bottom of the phone will be.
    private var floor: CGFloat { reach - 6 }
    private var tail: CGFloat { floor - 52 }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + StandUp.towerY
        stage.frame = bounds
        stage.isUserInteractionEnabled = false
        addSubview(stage)
        let down = H - barY
        pictures = [
            Picture(self, CGRect(x: -reach - 30, y: -barY, width: barWidth, height: barY + 110)) { [unowned self] in self.sky($0) },
            Picture(self, CGRect(x: floor - 86, y: -barY - 4, width: W / 2 - floor + 90, height: H + 8)) { [unowned self] in self.ground($0) },
            Picture(self, CGRect(x: -reach - 4, y: 100, width: floor + reach + 4, height: min(110, down - 100))) { [unowned self] in self.tower($0) },
            Picture(self, CGRect(x: floor - 60, y: -100, width: 80, height: 330)) { [unowned self] in self.smoke($0) }
        ]
        rocket = Picture(self, CGRect(x: tail - StandUp.long - 24, y: StandUp.axis - 110, width: StandUp.long + 220, height: 190)) { [unowned self] in self.rocket($0) }
        pictures.append(rocket)
        pictures.forEach(stage.addSubview)
        number.superview?.bringSubviewToFront(number)
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        let standing = standing ?? Standing(motion)
        self.standing = standing
        if isHard { stand(standing.way(motion), dt); return }
        if abs(motion.held.x) > 0.25 { goal = motion.held.x > 0 ? -1 : 1 }
        filled = standing.share(motion) / 0.95 * 100
    }

    /// Standing, it counts; no more, once it counts, it falls. The second one only knows the other end.
    private func stand(_ way: Double, _ dt: Double) {
        guard !leaves else { return }
        if left == 0 && held == 0 && abs(way) > 0.25 { goal = way > 0 ? -1 : 1 }
        let share = (-way * Double(goal) / 0.95).clamped(0, 1)
        lift = CGFloat(share)
        if share > 0.97 { held += dt } else if held > 0.35 && share < 0.85 { fall(); return } else if share < 0.85 { held = 0 }
        filled = min(Double(left) * 50 + held / StandUp.hold * 50, 99)
        guard held >= StandUp.hold else { return }
        held = 0
        left += 1
        if left == 2 { filled = 100 } else { leaves = true }
    }

    /// How far the phone stands, in the hard version, where the bar counts.
    private var lift: CGFloat = 0

    override func down(_ p: CGPoint) {
        let x = (p.x - W / 2) * goal, y = p.y - barY
        guard x > tail - StandUp.long - 60, abs(y - StandUp.axis) < 76 else { return }
        cough = 1
        Sounds.shared.play(.press, share: 0.7)
        tap()
    }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        side = side.towards(goal, 12, dt)
        stage.transform = CGAffineTransform(scaleX: abs(side) < 0.05 ? 0.05 : side, y: 1)
        stood = stood.towards(isHard ? isWon || leaves ? 1 : lift : CGFloat(filled) / 100, 10, dt)
        nextCough -= dt
        if nextCough <= 0 {
            nextCough = 3.4
            cough = max(cough, 0.75)
        }
        cough = cough.towards(0, 3.2, dt)
        if leaves && gone > 0.55 {
            // The next one is ready, head down
            leaves = false
            gone = 0
            goal = -goal
            stood = 0
            rocket.transform = .identity
        }
        if isWon || leaves {
            gone += CGFloat(dt)
            rocket.transform = CGAffineTransform(translationX: -5_500 * gone * gone, y: 0)
        }
        nextPuff -= CGFloat(dt) * (power * 1.4 + (isWon || leaves ? 3 : 0))
        if nextPuff <= 0 && power > 0.12 {
            nextPuff = 0.06
            let way: CGFloat = Bool.random() ? 1 : -1
            puffs.append(Puff(x: floor - 8, y: StandUp.axis + way * .random(in: 0...16), drift: way * (50 + 120 * power * .random(in: 0...1)), size: 6 + 9 * power * .random(in: 0...1)))
        }
        for index in puffs.indices { puffs[index].age += dt }
        puffs.removeAll { $0.age > StandUp.puffSeconds }
        // The stars are in no hurry
        frames += 1
        for (index, picture) in pictures.enumerated() where index > 0 || frames % 4 == 0 { picture.redraw() }
    }

    /// What comes out of the engine, from 0 to 1.
    private var power: CGFloat { max(cough * 0.5, (stood - 0.25) / 0.75).clamped(0, 1) }
    /// How far what should be upright falls towards the bottom of the screen.
    private var sag: CGFloat { (1 - stood) * (1 - cough * 0.8) }

    private func sky(_ on: Picture) {
        for star in 0..<26 {
            let x = -reach - 20 + CGFloat(star * 137 % 100) / 100 * (reach * 1.25), y = -140 + CGFloat(star * 61 % 100) / 100 * 250
            if abs(x) < 90 && y < -30 { continue }
            on.star(star, x, y, 0.35 + 0.3 * CGFloat(sin(life * 1.7 + Double(star) * 2)))
        }
    }

    /// With three trees, as lost as the rocket.
    private func ground(_ on: Picture) {
        on.box(floor, -barY - 4, W / 2 + 4, H - barY + 4, 0, on.shade(0.3))
        let green = on.shade(0.45)
        for tree in StandUp.trees {
            let turn = -sag * (13 + 2 * CGFloat(sin(life * 2 + Double(tree.y))))
            on.at(floor, tree.y, turn: turn, scale: CGSize(width: tree.size, height: tree.size)) {
                on.stroke(2, 0, -24, 0, green, 6)
                on.part(.through(-14, -19, -42, 0, -14, 19), green, round: 5, gap: 0)
                on.part(.through(-34, -15, -60, 0, -34, 15), green, round: 5, gap: 2)
            }
        }
        // What the rocket stands on
        on.box(floor - 12, StandUp.axis - 46, floor + 6, StandUp.axis + 46, 5, on.shade(0.6))
    }

    /// The bar, a rail beside it, and what holds both; its arms let the rocket go as it stands.
    private func tower(_ on: Picture) {
        on.at(0, StandUp.towerY) {
            let end = floor - 2, iron = on.shade(0.3), parts = Int((end + reach - 20) / 34), wide = (end + reach - 20) / CGFloat(parts)
            on.stroke(14 - reach, 30, end, 30, iron, 4)
            for part in 0..<parts {
                let x = 20 - reach + CGFloat(part) * wide
                on.stroke(x, part % 2 == 0 ? 8 : 30, x + wide, part % 2 == 0 ? 30 : 8, iron, 4)
            }
            for arm in 0...1 {
                on.at(tail - 74 - CGFloat(arm) * 110, -6, turn: -75 * min(1, gone * 9) - 8 * cough) { on.stroke(0, 0, 0, -36, on.shade(0.45), 7) }
            }
            let outline = UIBezierPath.box(-reach, -8, end, 8, 8)
            on.fill(outline, paint.track)
            // From the left, as every bar, even when the stage is turned round
            let long = (end + reach) * CGFloat(filled) / 100
            if filled > 0 { on.clip(outline) { on.box(goal > 0 ? -reach : end - long, -8, goal > 0 ? long - reach : end, 8, 0, paint.fill) } }
        }
    }

    private func smoke(_ on: Picture) {
        for puff in puffs {
            let age = CGFloat(puff.age / StandUp.puffSeconds)
            on.circle(puff.x - age * 12, puff.y + puff.drift * age, puff.size * (0.6 + age), paint.ink.withAlphaComponent(0.45 * (1 - age)))
        }
    }

    /// Its nose to the left, from the end of its tail.
    private func rocket(_ on: Picture) {
        on.at(tail, StandUp.axis, turn: -sag * 5.5 + CGFloat(sin(life * 70)) * power * 0.5) {
            if power > 0.05 {
                let flicker = 1 + 0.18 * CGFloat(sin(life * 61)) + 0.1 * CGFloat(sin(life * 97))
                let long = (16 + 34 * power + (gone > 0 ? 90 : 0)) * flicker
                on.fill(flame(long, 17), paint.fill)
                on.fill(flame(long * 0.55, 9), paint.ink)
            }
            on.part(.through(-4, -19, 12, -25, 12, 25, -4, 19), on.shade(0.45))
            for side in [-1, 1] as [CGFloat] {
                on.part(.from(-78, side * 30) {
                    $0.bend(-40, side * 40, -10, side * 66)
                    $0.to(4, side * 66)
                    $0.to(-8, side * 24)
                    $0.close()
                }, paint.fill)
            }
            on.part(.from(0, -24) {
                $0.curve(-60, -46, -150, -44, -196, -28)
                $0.to(-196, 28)
                $0.curve(-150, 44, -60, 46, 0, 24)
                $0.close()
            }, paint.ink)
            let nose = -StandUp.long
            on.part(.from(-202, -26) {
                $0.bend(nose + 14, -14, nose, 0)
                $0.bend(nose + 14, 14, -202, 26)
                $0.close()
            }, paint.fill)
            on.stroke(-52, 0, -14, 0, paint.ground, 11)
            on.stroke(-52, 0, -14, 0, paint.fill, 5)
            passenger(on)
        }
    }

    private func flame(_ long: CGFloat, _ wide: CGFloat) -> UIBezierPath {
        .from(12, -wide) {
            $0.bend(12 + long * 0.5, -wide * 1.1, 12 + long, 0)
            $0.bend(12 + long * 0.5, wide * 1.1, 12, wide)
            $0.close()
        }
    }

    /// Behind its window, somebody keeps their head up whichever way the rocket lies.
    private func passenger(_ on: Picture) {
        on.at(-132, 0) {
            on.circle(0, 0, 26, on.shade(0.45))
            on.circle(0, 0, 20, paint.ground)
            on.at(0, 0, turn: -asin(stood.clamped(0, 1)) * 180 / .pi) {
                on.clip(UIBezierPath(ovalIn: CGRect(x: -19, y: -19, width: 38, height: 38))) {
                    on.circle(0, 21, 14, paint.fill)
                    on.circle(0, 1, 11, paint.ink)
                    let blink = life.truncatingRemainder(dividingBy: 2.9) < 0.12
                    for side in [-4, 4] as [CGFloat] { on.oval(side - 1.8, blink ? 0 : -2, side + 1.8, blink ? 1 : 3, paint.ground) }
                    on.stroke(.from(-3.5, 7) { $0.bend(0, 7 + 6 * (stood - 0.5), 3.5, 7) }, paint.ground, 1.8)
                }
            }
        }
    }
}
