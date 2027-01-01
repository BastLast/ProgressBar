import UIKit

/// Let the phone weigh nothing, as its floating number suggests: lowered all at once, without ever leaving the
/// hand. The falls add up, so a few short ones are enough. Never ask for a throw: the App Store would refuse it,
/// and rightly so.
///
/// On the bar, an astronaut who would like to float only manages to hop: higher and more slowly after each fall.
final class Weightless: Level {
    private struct Dust { let x: CGFloat, way: CGFloat; var age = 0.0 }

    /// From the place of a bar, down to the one that is the ground, and to what stands on it.
    private static let ground: CGFloat = 158, feet: CGFloat = 149, dustSeconds = 0.5

    private var falling = 0.0, fallen = 0.0
    override var usesMotion: Bool { true }
    /// Nothing harder in the HARDCORE mode, on purpose: that would be bigger falls of the phone.
    override var fuse: Double { 45 }

    private var sky: Picture!, still: Picture!, actors: Picture!
    private var life = 0.0, frames = 0
    /// Whether the phone is falling now.
    private var isFalling = false
    /// Where the astronaut is from where they stand, upwards, and how fast they go there.
    private var spot = CGPoint.zero, speed = CGPoint.zero
    private var lean: CGFloat = 0, resting = 0.6
    /// From 0 to 1, how much they are squashed by their landing, and how free their limbs are.
    private var squash: CGFloat = 0, free: CGFloat = 0
    private var dust: [Dust] = []

    private var reach: CGFloat { barWidth / 2 }
    private var home: CGFloat { -reach * 0.4 }
    private var lander: CGFloat { reach * 0.6 }
    private var share: CGFloat { CGFloat(filled) / 100 }

    override func build() {
        idle(number) { .init(rotationAngle: CGFloat(sin($0 * 2 * .pi / 2.8)) * 0.14) }
        bar.center.y = barY + Weightless.ground
        sky = Picture(self, CGRect(x: -reach - 10, y: -160, width: barWidth + 20, height: 280), behind: true) { [unowned self] in self.sky($0) }
        actors = Picture(self, CGRect(x: -reach, y: -barY, width: reach + lander, height: barY + 156)) { [unowned self] in self.act($0) }
        still = Picture(self, CGRect(x: lander - 76, y: -14, width: 152, height: 166)) { [unowned self] in self.lander($0) }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        isFalling = (motion.force * motion.force).sum() < 0.5 * 0.5
        guard isFalling else { falling = 0; return }
        falling += dt
        // Shaking crosses this too, but never for long
        guard falling > 0.03 else { return }
        fallen += dt
        filled = fallen / 0.3 * 100
    }

    override func down(_ p: CGPoint) {
        let x = home + spot.x - (p.x - W / 2), y = p.y - barY - (Weightless.feet - spot.y - 50)
        guard hypot(x, y) < 80 else { return }
        // Pushed away from the finger, and heavy as they are
        speed.x += (x < 0 ? -1 : 1) * (90 + 120 * share)
        speed.y += 130
        resting = 0.5
        Sounds.shared.play(.press, share: 0.5)
        tap()
    }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        let seconds = CGFloat(dt)
        if isWon && speed.y < 500 { speed.y = 1_000 }
        let isOnGround = spot.y <= 0
        free = free.towards(isOnGround ? 0 : min(1, 0.25 + share), 6, dt)
        squash = squash.towards(0, 9, dt)
        if isOnGround && speed.y <= 0 {
            resting -= dt
            speed.x = speed.x.towards(0, 14, dt)
            lean = lean.towards(0, 12, dt)
            if resting <= 0 || isFalling { speed.y = isFalling ? 120 : 150 }
        } else {
            let weight = isFalling || isWon ? -60 : 1_000 * (1 - share) * (1 - share) + 30
            speed.y -= weight * seconds
            // Held back by the rope
            if !isWon { speed.y -= max(0, spot.y - 62) * 9 * seconds }
            lean += (speed.x * 0.4 + 26 * share * CGFloat(sin(life * 0.9))) * seconds
        }
        speed.x -= spot.x * 3 * seconds
        spot.x += speed.x * seconds
        spot.y += speed.y * seconds
        if spot.y < 0 {
            squash = min(1, -speed.y / 190)
            for side in [-1, 1] as [CGFloat] { for grain in 1...3 { dust.append(Dust(x: home + spot.x + side * 14, way: side * CGFloat(grain) * 14)) } }
            spot.y = 0
            speed.y = 0
            resting = 0.9
        }
        for index in dust.indices { dust[index].age += dt }
        dust.removeAll { $0.age > Weightless.dustSeconds }
        actors.redraw()
        // What is far is in no hurry
        frames += 1
        if frames % 4 == 0 { sky.redraw(); still.redraw() }
    }

    private func sky(_ on: Picture) {
        for star in 0..<28 {
            let x = -reach + CGFloat(star * 137 % 100) / 50 * reach, y = -150 + CGFloat(star * 61 % 100) / 100 * 260
            if abs(x) < 110 && y < -30 { continue }
            on.star(star, x, y, 0.35 + 0.3 * CGFloat(sin(life * 1.7 + Double(star) * 2)))
        }
        // A planet, and its ring that goes behind it
        on.at(-reach * 0.74, -78, turn: -18) {
            let ring = on.shade(0.6)
            func half(_ from: CGFloat) -> UIBezierPath {
                let arc = UIBezierPath(arcCenter: .zero, radius: 52, startAngle: from, endAngle: from + .pi, clockwise: true)
                arc.apply(.init(scaleX: 1, y: 0.25))
                return arc
            }
            on.stroke(half(.pi), ring, 5)
            on.circle(0, 0, 29, on.shade(0.3))
            on.stroke(half(0), paint.ground, 11)
            on.stroke(half(0), ring, 5)
        }
    }

    private func act(_ on: Picture) {
        rope(on)
        flag(on)
        for grain in dust {
            let gone = CGFloat(grain.age / Weightless.dustSeconds)
            on.circle(grain.x + grain.way * gone * 1.6, Weightless.feet - 3 - 9 * sin(gone * .pi), 3.5 * (1 - gone * 0.5), paint.ink.withAlphaComponent(0.5 * (1 - gone)))
        }
        on.at(home + spot.x, Weightless.feet - spot.y, scale: CGSize(width: 1 + 0.12 * squash, height: 1 - 0.16 * squash)) {
            on.at(0, -52, turn: lean) { on.at(0, 52) { astronaut(on) } }
        }
    }

    /// It drags on the ground, as long as anything weighs something.
    private func rope(_ on: Picture) {
        let x = home + spot.x + 16, y = Weightless.feet - spot.y - 52, end = lander - 34
        if isWon {
            // Let go of at last
            on.stroke(.from(x, y) { $0.curve(x + 50, y + 40, x - 6, y + 90, x + 34, y + 140) }, paint.fill, 4)
            return
        }
        let low = min(Weightless.feet - 2, (y + 84) / 2 + 150 * (1 - share) + 20), wave = CGFloat(sin(life * 2.1)) * (4 + 22 * share)
        on.stroke(.from(x, y) { $0.curve(x + (end - x) * 0.3, low + wave, x + (end - x) * 0.66, low - wave, end, 84) }, paint.fill, 4)
    }

    private func lander(_ on: Picture) {
        on.at(lander, Weightless.feet) {
            let leg = on.shade(0.45)
            for side in [-1, 1] as [CGFloat] {
                on.stroke(side * 30, -44, side * 58, -5, leg, 6)
                on.stroke(side * 14, -36, side * 50, -16, leg, 4)
                on.stroke(side * 48, -3, side * 68, -3, leg, 6)
            }
            on.part(.through(-11, -34, 11, -34, 18, -16, -18, -16), on.shade(0.3))
            on.part(.through(-42, -72, 42, -72, 42, -40, 30, -32, -30, -32, -42, -40), paint.fill)
            on.part(.through(-24, -124, 20, -124, 38, -104, 34, -78, -34, -78, -38, -104), paint.ink)
            on.circle(-10, -101, 11, paint.ground)
            on.stroke(-16, -106, -9, -109, on.shade(0.6), 3)
            on.stroke(14, -106, 22, -94, on.shade(0.45), 5)
            on.stroke(8, -126, 8, -146, on.shade(0.6), 3.5)
            on.circle(8, -149, 4.5, life.truncatingRemainder(dividingBy: 1.6) < 0.8 ? paint.fill : on.shade(0.3))
        }
    }

    /// Nothing blows here: a bar holds it up, and it only trembles.
    private func flag(_ on: Picture) {
        on.at(-reach * 0.86, Weightless.feet) {
            on.stroke(0, -2, 0, -84, on.shade(0.6), 4)
            let wave = CGFloat(sin(life * 1.3)) * 3
            on.part(.from(4, -82) {
                $0.to(52, -82)
                $0.bend(56 + wave, -66, 52, -50)
                $0.bend(28, -55 - wave, 4, -50)
                $0.close()
            }, paint.fill, round: 2, gap: 2)
        }
    }

    /// From their feet up.
    private func astronaut(_ on: Picture) {
        let spread = free * 22, swing = CGFloat(sin(life * 2.6)) * 8 * free
        on.part(.box(-24, -66, 24, -28, 9), on.shade(0.45))
        for side in [-1, 1] as [CGFloat] {
            limb(on, .from(side * 10, -28) { $0.bend(side * (11 + spread * 0.4), -15, side * (12 + spread * 0.5) + swing, -7 + free * 4) }, 15)
            limb(on, .from(side * 17, -56) { $0.bend(side * (27 + spread * 0.3), -46 - spread * 0.5, side * (28 + spread * 0.6), -34 - spread * 1.6 + swing * side) }, 12)
        }
        on.part(.box(-18, -64, 18, -24, 11), paint.ink)
        on.box(-9, -46, 9, -35, 3, paint.fill)
        on.circle(0, -80, 29, paint.ground)
        on.circle(0, -80, 25, paint.ink)
        let visor = UIBezierPath.box(-18, -94, 20, -66, 14)
        on.fill(visor, paint.ground)
        on.clip(visor) { on.stroke(-10, -84, 0, -96, on.shade(0.45), 5) }
        // Two eyes that look up, where they would like to be
        let blink = life.truncatingRemainder(dividingBy: 3.3) < 0.12
        for eye in [-4, 8] as [CGFloat] { on.oval(eye - 2.4, blink ? -80 : -84, eye + 2.4, blink ? -79 : -77, paint.ink) }
    }

    private func limb(_ on: Picture, _ path: UIBezierPath, _ width: CGFloat) {
        on.stroke(path, paint.ground, width + 8)
        on.stroke(path, paint.ink, width)
    }
}
