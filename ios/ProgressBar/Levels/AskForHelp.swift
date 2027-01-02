import simd
import UIKit

/// A castaway too proud to ask for help: the "?" of the game, there from the start, does it for them. Each of its five
/// presses fires a flare, which bursts into a "?", and brings a ship closer: the bar is the horizon it comes along, and
/// its way is the bar. Everything else can be touched for a joke, and for nothing.
///
/// HARDCORE: the ship looks this way, its lamp lit, then away, in turn. A flare that nobody can see is a fall.
final class AskForHelp: Level {
    override var isClueHelp: Bool { false }
    override var fuse: Double { 30 }
    /// In the HARDCORE mode: how long the ship takes to look around, for how long it looks this way, and its lamp.
    private static let round = 3.2, looking = 1.6
    private let lamp = UIView()
    /// It still sees, for an instant, what was fired as its lamp went out.
    private static let forgiven = 0.25
    private var canSee: Bool { isLooking || clock.truncatingRemainder(dividingBy: AskForHelp.round) < AskForHelp.forgiven }
    var isLooking: Bool { !isHard || clock.truncatingRemainder(dividingBy: AskForHelp.round) > AskForHelp.round - AskForHelp.looking }

    private static let presses = 5, longAgo = 99.0, flight = 0.5, burst = 1.9, bonk = 0.4, coconut = 1.0, swim = 2.4
    /// Where the feet of the castaway are, and the top of the palm tree from there.
    private static let ground: CGFloat = 46, topX: CGFloat = 66, topY: CGFloat = -102
    /// Where each flare bursts, left of the number: across in half bars, then up.
    private static let bursts: [(CGFloat, CGFloat)] = [(-0.62, -96), (-0.4, -112), (-0.78, -104), (-0.3, -90), (-0.58, -116)]
    /// A "?", in sparks.
    private static let sparks: [(CGFloat, CGFloat)] = {
        let curl: [(CGFloat, CGFloat)] = (0...8).map { spark in
            let angle = CGFloat(190 + spark * 30) * .pi / 180
            return (cos(angle) * 11, -9 + sin(angle) * 11)
        }
        return curl + [(0, 5), (0, 11), (0, 21)]
    }()

    private lazy var scene = Scenery(self, over: true)
    private lazy var person = Castaway(paint)
    private let ship = UIView(), smoke = UIView(), fin = UIView(), blade = Shape(), nuts = [UIView(), UIView()]
    private var leaves: [UIView] = [], waves: [UIView] = []
    private var flares: [(view: UIView, to: CGPoint, age: Double)] = []
    private var puffs: [(view: UIView, from: CGPoint, size: CGFloat, age: Double)] = []
    /// How many times help was asked for, and how many of its flares have burst.
    private var asked = 0, seen = 0
    /// From 0, far away, to 1, along the island; the side its bow looks at; how far it has gone once the level is won.
    private(set) var near: CGFloat = 0
    private var bow: CGFloat = -1, gone: CGFloat = 0
    private var clock = 0.0, quiet = 0.0, fallen = longAgo, swum = longAgo, nextPuff = 0.0
    private var swimmer = CGPoint.zero
    /// Who asked for less motion has still water, and flares that burst at once.
    private let isCalm = UIAccessibility.isReduceMotionEnabled

    private var island: CGFloat { scene.reach - 84 }
    private var size: CGFloat { 0.4 + 0.6 * near }
    private var shipAt: CGPoint {
        let far = -scene.reach + 44
        return CGPoint(x: far + near * (island - 148 - far) - gone, y: -7 + near * 62 + (isCalm ? 0 : CGFloat(sin(clock * 1.9)) * 2 * size))
    }

    // MARK: The drawing

    override func build() {
        scene.box(-scene.right, 8, scene.right, scene.low, scene.shade(0.1))
        for (row, y) in stride(from: CGFloat(34), to: scene.low + 10, by: 36).enumerated() {
            let wave = scene.group(0, y)
            wave.piece(stroke: scene.shade(0.24), width: 3) { [scene] path in
                for x in stride(from: -scene.right - 60 + CGFloat(row % 2) * 70, to: scene.right + 20, by: 140) {
                    path.move(to: CGPoint(x: x, y: 1))
                    path.addQuadCurve(to: CGPoint(x: x + 24, y: 1), controlPoint: CGPoint(x: x + 12, y: 8))
                }
            }
            waves.append(wave)
        }
        scene.addSubview(smoke)
        buildShip()
        scene.addSubview(fin)
        fin.addSubview(blade)
        blade.shape.fillColor = scene.shade(0.62).cgColor
        for x in [-34, 28] as [CGFloat] { fin.line(x - 8, 2, x + 8, 2, scene.shade(0.4), 3) }
        buildIsland()
        scene.addSubview(person)
        live(0)
        offerHelp()
        guard let helpSign else { return }
        // Nobody wants to touch it: it only insists after a while, sooner once it was pressed
        idle(helpSign) { [unowned self] _ in
            let since = self.quiet - (self.asked == 0 ? 12 : 4)
            guard since > 0, self.asked < AskForHelp.presses else { return .identity }
            let size = 1 + CGFloat(max(0, sin(since * 2 * .pi / 1.1))) * 0.16
            return .init(scaleX: size, y: size)
        }
    }

    /// It looks to the right, and its keel is at 0.
    private func buildShip() {
        scene.addSubview(ship)
        // Cut out from the bar, which has the same colours
        ship.box(-17, -67, 5, -40, round: 6, paint.ground)
        ship.box(-41, -45, 29, -20, round: 8, paint.ground)
        ship.box(-14, -64, 2, -40, round: 3, paint.fill)
        ship.box(-14, -58, 2, -52, paint.ground)
        ship.box(-38, -42, 26, -20, round: 5, scene.shade(0.7))
        for window in 0..<4 { ship.disc(-28 + CGFloat(window) * 15, -31, 4, paint.ground) }
        for (fill, stroke) in [(nil, paint.ground), (paint.ink, nil)] as [(UIColor?, UIColor?)] {
            ship.piece(fill: fill, stroke: stroke, width: 6) { path in
                path.line(-60, -25, 70, -25)
                path.addQuadCurve(to: CGPoint(x: 48, y: 4), controlPoint: CGPoint(x: 62, y: -6))
                path.addLine(to: CGPoint(x: -50, y: 4))
                path.close()
            }
        }
        ship.line(-55, -13, 58, -13, paint.fill, 5)
        if isHard {
            // What it looks with
            ship.line(40, -25, 40, -50, scene.shade(0.7), 5)
            ship.addSubview(lamp)
            lamp.facet(paint.fill.withAlphaComponent(0.35), (44, -56), (190, -96), (190, -8))
            ship.disc(42, -56, 8, paint.ground)
            ship.disc(42, -56, 6, scene.shade(0.7))
            lamp.disc(42, -56, 9, paint.fill)
            ship.bringSubviewToFront(lamp)
        }
        for wave in [-40, 0, 40] as [CGFloat] { ship.group(wave, 8).arc(14, from: 205, over: 130, scene.shade(0.3), 4) }
    }

    private func buildIsland() {
        let land = scene.group(island, AskForHelp.ground), top = CGPoint(x: AskForHelp.topX, y: AskForHelp.topY)
        for (wide, colour) in [(8, 0.24), (0, 0.66)] as [(CGFloat, CGFloat)] {
            land.piece(fill: scene.shade(colour)) { path in
                path.move(to: CGPoint(x: -92 - wide, y: 22 + wide * 0.6))
                path.bend(-50, -8 - wide, -10, -6 - wide, 30, -6 - wide)
                path.bend(70, -6 - wide, 96, 4, 128 + wide, 22 + wide * 0.6)
                path.close()
            }
        }
        land.piece(stroke: scene.shade(0.42), width: 12) { $0.move(to: CGPoint(x: 64, y: 2)); $0.addQuadCurve(to: top, controlPoint: CGPoint(x: 54, y: -50)) }
        for ring in 1...4 { land.line(56, -CGFloat(ring) * 17, 65, -CGFloat(ring) * 17 - 2, paint.ground.withAlphaComponent(0.5), 2) }
        for index in 0..<6 {
            let leaf = land.group(top.x, top.y), colour = scene.shade(index % 2 == 0 ? 0.5 : 0.36)
            leaf.piece(fill: colour, stroke: colour, width: 4) { path in
                path.move(to: .zero)
                path.addQuadCurve(to: CGPoint(x: 50, y: 9), controlPoint: CGPoint(x: 26, y: -17))
                path.addQuadCurve(to: .zero, controlPoint: CGPoint(x: 24, y: -2))
                path.close()
            }
            leaves.append(leaf)
        }
        for (nut, x) in zip(nuts, [9, -7] as [CGFloat]) {
            nut.disc(0, 0, 7, scene.shade(0.75))
            scene.addSubview(nut.at(island + top.x + x, AskForHelp.ground + top.y + 8))
        }
    }

    // MARK: Asking

    override func help() {
        guard asked < AskForHelp.presses else { return }
        if !canSee { fall(); return }
        asked += 1
        quiet = 0
        // Both clues are read here, then they stay on screen: beside the "?", which stays in its corner to be pressed again
        if asked <= 2 && !isHard {
            super.help()
            clues?.center.x -= 66
        }
        tap(.medium)
        helpSign?.isHidden = false
        helpSign?.beat(1.25, 0.3)
        person.fired = 0
        fire()
        // The last fifth comes with the ship
        filled = min(99, Double(asked) * 20)
    }

    /// It goes up to where the ship can see it, then bursts into the sign that was pressed.
    private func fire() {
        let flare = scene.group(), to = AskForHelp.bursts[asked - 1]
        for _ in AskForHelp.sparks { flare.disc(0, 0, 5.5, paint.fill) }
        flare.isHidden = true
        flares.append((flare, CGPoint(x: to.0 * scene.reach, y: to.1), isCalm ? AskForHelp.flight - 0.01 : 0))
    }

    /// Everything here invites a finger, and answers with a joke.
    override func down(_ p: CGPoint) {
        let p = scene.toStage(p), ship = shipAt
        guard person.leap == 0 else { return }
        if abs(p.x - island) < 32 && (-40...52).contains(p.y) { person.refused = 0 }
        else if p.x > island + 20 && (-100...52).contains(p.y) { if fallen > AskForHelp.coconut { fallen = 0 } }
        // Too far to see anything
        else if abs(p.x - ship.x) < 50 + 40 * size && abs(p.y - ship.y + 24 * size) < 40 + 24 * size { puff(isBig: true) }
        // It was the button of another level: not this time
        else if abs(p.x) < 80 && p.y < -24 { number.shakeSideways(8) }
        else if p.y > 8 && swum > AskForHelp.swim {
            swum = 0
            swimmer = CGPoint(x: p.x.clamped(120 - scene.reach, scene.reach - 120), y: p.y.clamped(76, scene.low - 12))
        }
    }

    private func puff(isBig: Bool) {
        for ring in 0..<(isBig ? 3 : 1) {
            let one = smoke.group(), far = CGFloat(ring), from = shipAt
            one.disc(0, 0, 18, paint.ink)
            one.alpha = 0
            puffs.append((one, CGPoint(x: from.x - bow * 8 * size - far * 7 * size, y: from.y - 66 * size - far * 6 * size), (isBig ? 9 : 4) * size, 0))
        }
    }

    // MARK: Its life

    override func tick(_ dt: Double) { live(dt) }
    /// The ship leaves once the level is won.
    override func advance(_ dt: Double) { super.advance(dt); if isWon { live(dt) } }

    private func live(_ dt: Double) {
        clock += dt
        quiet += dt
        fallen += dt
        swum += dt
        fly(dt)
        near = near.towards(CGFloat(seen) / CGFloat(AskForHelp.presses), 4.5, dt)
        bow = bow.towards(isHard ? (isLooking || isWon ? 1 : -1) : seen > 0 && !isWon ? 1 : -1, 9, dt)
        lamp.isHidden = !isLooking
        if seen == AskForHelp.presses && near > 0.985 {
            person.leap = min(1, person.leap + CGFloat(dt / 0.4))
            if person.leap == 1 && !isWon { filled = 100 }
        }
        if isWon { gone += CGFloat(dt) * 260 }
        nextPuff -= dt
        if nextPuff < 0 { nextPuff = 0.7; puff(isBig: false) }
        lay(dt)
    }

    private func fly(_ dt: Double) {
        for index in flares.indices {
            let before = flares[index].age, flight = AskForHelp.flight
            flares[index].age += dt
            let (view, to, age) = flares[index]
            if before < flight && age >= flight { seen += 1 }
            view.isHidden = false
            let from = CGPoint(x: island + 17, y: AskForHelp.ground - 78)
            let since = (age - flight) / AskForHelp.burst, open = CGFloat(1 - pow(1 - (since * 5).clamped(0, 1), 3)), left = CGFloat((1 - since) * 2.2).clamped(0, 1)
            for (rank, spark) in view.subviews.enumerated() {
                let far = CGFloat(rank)
                if age < flight {
                    let way = CGFloat(max(0, age / flight - Double(rank) * 0.035))
                    spark.isHidden = rank > 5
                    spark.alpha = 1 - far * 0.16
                    spark.center = CGPoint(x: from.x + (to.x - from.x) * way, y: from.y + (to.y - from.y) * way - sin(way * .pi) * 26)
                    spark.transform = .init(scaleX: max(0.1, 1 - far * 0.13), y: max(0.1, 1 - far * 0.13))
                } else {
                    let place = AskForHelp.sparks[rank], twinkle = 0.7 * (0.8 + 0.2 * CGFloat(sin(clock * 16 + Double(rank) * 2)))
                    spark.isHidden = false
                    spark.alpha = left
                    spark.center = CGPoint(x: to.x + place.0 * open * 1.5, y: to.y + place.1 * open * 1.5 + CGFloat(since * since) * 14)
                    spark.transform = .init(scaleX: twinkle, y: twinkle)
                }
            }
        }
        let end = AskForHelp.flight + AskForHelp.burst
        for one in flares where one.age > end { one.view.removeFromSuperview() }
        flares.removeAll { $0.age > end }
        for index in puffs.indices {
            puffs[index].age += dt / 1.1
            let (view, from, size, age) = puffs[index], old = CGFloat(age)
            view.center = CGPoint(x: from.x - bow * old * 16, y: from.y - old * 16)
            view.transform = .init(scaleX: size * (1 + old) / 18, y: size * (1 + old) / 18)
            view.alpha = 0.45 * max(0, 1 - old)
        }
        for one in puffs where one.age > 1 { one.view.removeFromSuperview() }
        puffs.removeAll { $0.age > 1 }
    }

    private func lay(_ dt: Double) {
        let time = isCalm ? 0 : clock, at = shipAt
        for (row, wave) in waves.enumerated() { wave.transform = .init(translationX: CGFloat(sin(time * 0.8 + Double(row) * 1.7)) * 14, y: 0) }
        ship.center = at
        ship.transform = .init(scaleX: size * (abs(bow) < 0.12 ? 0.12 : bow), y: size)
        let rustle = fallen < 0.4 ? CGFloat(sin(fallen * 40)) * 5 : 0, wind = CGFloat(sin(time * 1.4)) * 2
        for (leaf, turn) in zip(leaves, [-158, -196, -120, 16, -24, -62] as [CGFloat]) { leaf.transform = .init(rotationAngle: (turn + wind + rustle) * .pi / 180) }
        let way = CGFloat(swum / AskForHelp.swim), high = 34 * sin(min(1, way) * .pi)
        fin.isHidden = way >= 1
        fin.center = CGPoint(x: swimmer.x - 110 + 220 * way, y: swimmer.y)
        blade.draw { path in
            path.move(to: CGPoint(x: -20, y: 0))
            path.addQuadCurve(to: CGPoint(x: 12, y: -high), controlPoint: CGPoint(x: -4, y: -high * 0.5))
            path.addQuadCurve(to: CGPoint(x: 18, y: 0), controlPoint: CGPoint(x: 8, y: -high * 0.3))
            path.close()
        }
        drop()
        person.bonked = fallen - AskForHelp.bonk
        person.isProud = asked == 0
        person.live(dt, isCalm)
        let leap = person.leap, land = AskForHelp.ground
        person.center = CGPoint(x: island + (at.x - 12 * bow - island) * leap, y: land + (at.y - 25 - land) * leap - sin(leap * .pi) * 44)
    }

    /// The coconut falls on the head of who is under it, then into the water.
    private func drop() {
        let nut = nuts[1], home = CGPoint(x: AskForHelp.topX - 7, y: AskForHelp.topY + 8), head = Castaway.head - 20
        var place = home, left: CGFloat = 1
        if fallen < AskForHelp.bonk {
            let down = CGFloat(fallen / AskForHelp.bonk)
            place = CGPoint(x: home.x + (4 - home.x) * down, y: home.y + (head - home.y) * down * down - sin(down * .pi) * 12)
        } else if fallen < AskForHelp.coconut {
            let off = CGFloat((fallen - AskForHelp.bonk) / (AskForHelp.coconut - AskForHelp.bonk))
            place = CGPoint(x: 4 - off * 112, y: head + off * off * 104 - sin(off * .pi) * 22)
            left = CGFloat((AskForHelp.coconut - fallen) / 0.12).clamped(0.01, 1)
        }
        nut.center = CGPoint(x: island + place.x, y: AskForHelp.ground + place.y)
        nut.transform = .init(scaleX: left, y: left)
    }
}
