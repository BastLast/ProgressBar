import UIKit

/// It rains, and somebody small and grumpy keeps the bar dry under an umbrella, which the wind nearly turns over. Pulled
/// up, it does turn over: a bowl, which fills with what falls in it, and runs down its handle into the bar.
///
/// HARDCORE: the wind turns it back, unless it is leaned into it; but a bowl that leans too far spills.
final class Umbrella: Level {
    struct Drop {
        var x: CGFloat, y: CGFloat
        let speed: CGFloat
        /// Where it is on the cloth while it runs off, from -1 to 1.
        var along: CGFloat?
        /// Fallen from its edge, as a curtain that the wind leaves alone.
        var hasRunOff = false
    }

    /// What splashes, and the height it falls back to.
    private struct Speck { var x: CGFloat, y: CGFloat, speedX: CGFloat, speedY: CGFloat; let size: CGFloat, floor: CGFloat }

    /// From the place of a bar, down to the one that is kept dry, the ground, and the hand that holds the umbrella.
    static let line: CGFloat = 180, ground: CGFloat = 197, hand: CGFloat = 120, thick: CGFloat = 24
    /// Half of the bar, and of the umbrella: wider, so that nothing falls in between.
    static let half: CGFloat = 165, wide: CGFloat = 200
    /// From the hand to the top of the cloth, and how deep it is.
    static let long: CGFloat = 212, deep: CGFloat = 62
    /// How far to pull, and how far it leans, in degrees, or less when it is to stay dry; what holds against the wind.
    private static let pull: CGFloat = 105, farthest: CGFloat = 28, heldBack: CGFloat = 18, holds: CGFloat = 9
    /// Beyond what the bowl spills.
    private(set) lazy var spills: CGFloat = hard(7, 14)
    static let fullBowl: CGFloat = 21
    /// Drops for each square of the stage.
    private static let density: CGFloat = 0.000235
    private static let blows = 1.1, warning = 1.3

    override func step(_ degree: Int, _ share: Float) { Sounds.shared.play(.drop, degree: degree) }

    var life = 0.0
    private(set) var drops: [Drop] = []
    private var specks: [Speck] = []
    /// How far each side of the cloth is turned over, from 0, a dome, to 1, a bowl; and how fast it goes.
    private(set) var turned: [CGFloat] = [0, 0]
    private var pace: [CGFloat] = [0, 0]
    private(set) var isBowl = false
    /// In degrees, how far it leans, and seconds since it was pulled aside.
    private(set) var lean: CGFloat = 0
    private var aside = 0.0
    /// From 0 to 1, how far the finger stretches the cloth.
    private(set) var stretch: CGFloat = 0
    private var grip: CGPoint?
    private(set) var finger: CGPoint?
    /// The water in the bowl, that on its way down the handle, and that in the bar: every drop goes from one to the next.
    private(set) var bowl: CGFloat = 0, running: CGFloat = 0, water: CGFloat = 0
    /// From which side the wind blows, -1 or 1, how hard, from 0 to 1, and when it changes.
    private(set) var wind: CGFloat = 1, blow: CGFloat = 0
    private var sky = 0.0
    /// Whether the pennant tells of the wind, in the hard version, before it is there.
    private(set) var isWarned = false
    private(set) var pennant: CGFloat = 0
    private var hasHit = false
    /// How wet they are, from 0 to 1, and seconds since the bar brims over.
    private(set) var soaked: CGFloat = 0, brimming = 0.0

    let canopy = UIView(), stream = Shape()
    var pictures: [Picture] = []
    private var falling: [UIView] = []
    private var spray: Spray!

    override func build() {
        number.font = Fonts.heavy(80)
        number.fit().at(cornerLeft + number.bounds.width / 2, 60)
        bar.isHidden = true
        bar.sized(Umbrella.half * 2, Umbrella.thick)
        bar.center.y = barY + Umbrella.line
        let high = Umbrella.ground + barY + 40
        for _ in 0..<Int(W * high * Umbrella.density) {
            let x = CGFloat.random(in: 0...W) - W / 2
            // It has been raining for a while, but not under the umbrella
            let low = abs(x) < Umbrella.wide + 4 ? Umbrella.hand + cloth(0) : Umbrella.ground
            drops.append(Drop(x: x, y: -barY + .random(in: 0...1) * (low + barY), speed: .random(in: 430...560)))
            let view = UIView().sized(3, 14)
            view.backgroundColor = paint.fill.withAlphaComponent(0.75)
            view.layer.cornerRadius = 1.5
            view.isUserInteractionEnabled = false
            insertSubview(view, belowSubview: number)
            falling.append(view)
        }
        draw()
        spray = Spray(self)
        live(0)
    }

    override func down(_ p: CGPoint) {
        let place = CGPoint(x: p.x - W / 2, y: p.y - barY)
        finger = place
        if abs(place.x) < Umbrella.wide + 30 && place.y < Umbrella.line - 20 { grip = place }
    }

    override func move(_ p: CGPoint) { finger = CGPoint(x: p.x - W / 2, y: p.y - barY) }
    override func up(_ p: CGPoint) { grip = nil; finger = nil }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    /// The surface of the cloth, seen from the hand that holds it: from -1 to 1 across.
    func cloth(_ along: CGFloat) -> CGFloat { -Umbrella.long - stretch * 12 + Umbrella.deep * (1 - 2 * turned[along < 0 ? 0 : 1]) * along * along }

    /// A point of the umbrella on the stage, as it leans.
    func onStage(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let turn = lean * .pi / 180
        return CGPoint(x: x * cos(turn) - y * sin(turn), y: Umbrella.hand + x * sin(turn) + y * cos(turn))
    }

    private func live(_ dt: Double) {
        life += dt
        gusts(dt)
        pull(dt)
        let seconds = CGFloat(dt)
        for side in 0...1 {
            let windward = (side == 1) == (wind > 0) ? blow : blow * 0.25
            let goal = isBowl ? 1 - 0.5 * stretch - 0.3 * windward : 0.5 * stretch + windward * (0.4 + 0.05 * CGFloat(sin(life * 31)))
            pace[side] += ((goal - turned[side]) * 300 - pace[side] * 17) * seconds
            turned[side] += pace[side] * seconds
        }
        rain(seconds)
        flow(seconds)
        for index in specks.indices {
            specks[index].speedY += 900 * seconds
            specks[index].x += specks[index].speedX * seconds
            specks[index].y += specks[index].speedY * seconds
        }
        specks.removeAll { $0.y > $0.floor && $0.speedY > 0 }
        soaked = max(0, soaked - 0.12 * seconds)
        show()
    }

    /// By the finger: upwards it stretches, then turns over at once; sideways it leans, and they want it back.
    private func pull(_ dt: Double) {
        guard let from = grip, let to = finger else {
            stretch = stretch.towards(0, 14, dt)
            lean = lean.towards(0, 8, dt)
            aside = 0
            return
        }
        let up = (from.y - to.y) * (isBowl ? -1 : 1)
        stretch = stretch.towards((up / Umbrella.pull).clamped(0, 1.5), 12, dt)
        let most = isBowl ? Umbrella.farthest : Umbrella.heldBack, goal = ((to.x - from.x) * 0.2).clamped(-most, most)
        lean = lean.towards(goal, 9, dt)
        aside = !isBowl && abs(goal) > 6 ? aside + dt : 0
        if aside > 0.8 {
            grip = nil
            Sounds.shared.play(.press, share: 0.6)
            tap()
        } else if stretch >= 1 {
            turnOver()
            grip = nil
        }
    }

    private func turnOver() {
        isBowl.toggle()
        Sounds.shared.play(.net)
        tap(.medium)
        pace = isBowl ? [9, 9] : [-9, -9]
        stretch = 0
        hasHit = false
        sky = 0
        if !isBowl { spill(bowl, 0) }
        // What was on the cloth flies off
        for drop in 0..<14 { splash((CGFloat(drop) - 6.5) * 28, Umbrella.hand - Umbrella.long - 10, 1, 190, floor: Umbrella.ground) }
    }

    /// In the game, now and then, it nearly turns over by itself. In the hard version, it is turned back.
    private func gusts(_ dt: Double) {
        sky += dt
        let isHunted = isHard && isBowl, every = isHunted ? 3.2 : 4.6, start = isHunted ? 2 : 1.4, now = sky - start
        isWarned = isHunted && now > -Umbrella.warning && now < 0
        let isThere = now >= 0 && now <= Umbrella.blows
        pennant = pennant.towards(isWarned || isThere ? 1 : 0, 7, dt)
        blow = blow.towards(isThere && (isHard || !isBowl) ? 1 : 0, 9, dt)
        if isHunted && now >= 0 && !hasHit {
            hasHit = true
            // Leaned into the wind, it holds
            if lean * wind < Umbrella.holds { turnOver() }
        }
        if now > Umbrella.blows + 0.5 {
            sky = start - every + Umbrella.blows + 0.5
            wind = isHard ? (Bool.random() ? 1 : -1) : -wind
            hasHit = false
        }
    }

    private func splash(_ x: CGFloat, _ y: CGFloat, _ count: Int, _ strength: CGFloat = 120, floor: CGFloat? = nil) {
        for _ in 0..<count {
            specks.append(Speck(x: x, y: y, speedX: .random(in: -0.7...0.7) * strength, speedY: -strength * .random(in: 0.5...1.2), size: .random(in: 2...3.6), floor: floor ?? y + 2))
        }
    }

    private func rain(_ seconds: CGFloat) {
        let turn = -lean * .pi / 180
        for index in drops.indices {
            var drop = drops[index]
            defer { drops[index] = drop }
            if let along = drop.along {
                // Down the cloth, which is not the same way once it leans
                let slope = along * 2 * Umbrella.deep / Umbrella.wide - turn
                let next = along + (slope < 0 ? -1 : 1) * seconds * (0.5 + abs(along)) * 1.5
                drop.along = abs(next) < 1 ? next : nil
                drop.hasRunOff = drop.along == nil
                let place = onStage(next * Umbrella.wide, cloth(next.clamped(-1, 1)))
                (drop.x, drop.y) = (place.x, place.y)
                continue
            }
            let before = drop.y
            drop.y += drop.speed * seconds
            if !drop.hasRunOff { drop.x -= wind * blow * 62 * seconds }
            // As the umbrella sees it
            let x = drop.x * cos(turn) - (drop.y - Umbrella.hand) * sin(turn), y = drop.x * sin(turn) + (drop.y - Umbrella.hand) * cos(turn)
            let at = x / Umbrella.wide
            if abs(at) < 1, y >= cloth(at), y - (drop.y - before + 6) < cloth(at) {
                if isBowl {
                    bowl += hard(0.5, 0.3)
                    if Int.random(in: 0..<3) == 0 { splash(drop.x, drop.y - 4, 1, 90) }
                    renew(&drop)
                } else {
                    splash(drop.x, drop.y - 3, 1, 90)
                    drop.along = at
                }
            } else if drop.y > Umbrella.ground || drop.y > Umbrella.line - Umbrella.thick / 2 && abs(drop.x) < Umbrella.half {
                if abs(drop.x) < Umbrella.half {
                    // A few drops, when it is pulled aside
                    water += 0.5
                    soaked = min(1, soaked + 0.12)
                    splash(drop.x, Umbrella.line - Umbrella.thick / 2, 2)
                } else if Bool.random() {
                    splash(drop.x, Umbrella.ground - 2, 1, 90)
                }
                renew(&drop)
            }
        }
    }

    private func renew(_ drop: inout Drop) {
        drop.x = .random(in: -W / 2...W / 2) + wind * blow * 40
        drop.y = -barY - .random(in: 0...40)
        drop.along = nil
        drop.hasRunOff = false
    }

    /// Over the lower edge, for nobody.
    private func spill(_ amount: CGFloat, _ side: CGFloat) {
        bowl = max(0, bowl - amount)
        if side == 0 { soaked = min(1, soaked + amount / Umbrella.fullBowl) }
        let place = onStage(side * Umbrella.wide, cloth(side)), isAll = amount > 0.5
        if isAll || .random(in: 0...1) < amount * 4 { splash(place.x, place.y + 6, isAll ? 12 : 1, 70, floor: Umbrella.ground) }
    }

    private func flow(_ seconds: CGFloat) {
        if isBowl && abs(lean) > spills { spill(bowl * (abs(lean) - spills) * 0.06 * seconds, lean < 0 ? -1 : 1) }
        let down = isBowl ? min(bowl, bowl * 1.4 * seconds) : 0
        bowl -= down
        running += down
        let into = running * min(1, 5 * seconds)
        running -= into
        water += into
        filled = Double(water)
        guard isWon else { return }
        if brimming == 0 {
            soaked = 1
            for end in [-Umbrella.half, 0, Umbrella.half] { splash(end, Umbrella.line - Umbrella.thick / 2, 12, 260, floor: Umbrella.ground) }
        }
        brimming += Double(seconds)
    }

    private func show() {
        let slant = CGAffineTransform(rotationAngle: wind * blow * 0.13)
        var wet: [(x: CGFloat, y: CGFloat, size: CGFloat)] = []
        for (drop, view) in zip(drops, falling) {
            view.isHidden = drop.along != nil
            if drop.along != nil { wet.append((drop.x, drop.y - 4, 3)); continue }
            view.center = CGPoint(x: W / 2 + drop.x, y: barY + drop.y - 8)
            view.transform = drop.hasRunOff ? .identity : slant
        }
        spray.show(wet + specks.map { ($0.x, $0.y, $0.size) })
        canopy.transform = CGAffineTransform(rotationAngle: lean * .pi / 180)
        canopy.center = CGPoint(x: W / 2, y: barY + Umbrella.hand - stretch * 12)
        pictures.forEach { $0.redraw() }
        showStream()
    }
}
