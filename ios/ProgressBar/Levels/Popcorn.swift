import UIKit

/// The fire roars as long as a finger is down, and only then: the knob turns by itself now and then, and the fire with
/// it, for who would believe that there is nothing to do. Every grain in the pan can be counted, and so can those left to
/// pop. Let go once the last one has popped: neither before, nor long after, when all goes brown, smokes, and burns.
///
/// HARDCORE: the fire is too strong for the pan. A dial tells how hot it is: under its mark nothing pops, over it all goes
/// brown at once, popped or not. The fire has to be fed by small touches, until the last grain. See PopcornHard.
final class Popcorn: Level {
    /// A grain at the bottom of the pan, then a white one on the heap.
    private struct Grain {
        let x: CGFloat, y: CGFloat, lean: CGFloat, seed: UIView, turn = CGFloat.random(in: 0...6.28)
        var puff: Puff?, rest = CGPoint.zero, place = CGPoint.zero, speed = CGPoint.zero, age = 0.0
    }

    private static let grains = 26
    /// Those of them that touch the bottom, and how many white ones in each row of the heap.
    private static let under = 14, rows = [7, 7, 7, 5]
    private static let leap = 0.34, hottest = 1.4, pops = 0.55 // once for all, hard-check: 0.55
    /// In the HARDCORE mode, how hot all starts to go brown.
    private static let tooHot = 1.0
    static let rim: CGFloat = 92, floor: CGFloat = 154, fireplace: CGFloat = 188, lidHigh: CGFloat = 44
    /// The fire nobody asked for.
    private static let pilot: CGFloat = 0.05

    private lazy var stage = Scenery(self)
    private lazy var kitchen = Kitchen(stage, paint)
    private let fireShape = Shape(), core = Shape(), heap = UIView(), seeds = UIView(), lid = UIView(), shower = UIView(), air = UIView(), cloud = UIView()
    private var corns: [Grain] = [], heapPlaces: [CGPoint] = [], ripe = 0, popped = 0, fumes: [(steam: Shape, smoke: Shape)] = []
    private var isHeld = false
    private(set) var heat = 0.0
    private var pause = 0.0
    private lazy var tooHot = hard(9, Popcorn.tooHot)
    private lazy var forgiven = hard(1.7, 1.1)
    private lazy var dial: Dial? = isHard ? Dial(stage, paint, pops: Popcorn.pops / Popcorn.hottest, burns: Popcorn.tooHot / Popcorn.hottest) : nil
    override var fuse: Double { 30 }
    /// How high the fire is, which answers the finger at once, and how far the knob is turned.
    private var fire = Popcorn.pilot, knob: CGFloat = 0
    /// How high the lid is over its place, and how fast it goes.
    private var lidY: CGFloat = 0, lidSpeed: CGFloat = 0
    /// Seconds too long on the fire; then since it was served, since it burnt, and since the pan was last filled.
    private var scorched = 0.0, served: Double?, burnt: Double?, poured = 0.0
    /// Nothing is left to burst.
    var isQuiet: Bool { popped >= Popcorn.grains }

    override func build() {
        _ = kitchen
        _ = dial
        fireShape.shape.fillColor = paint.fill.cgColor
        core.shape.fillColor = paint.ground.withAlphaComponent(0.55).cgColor
        for shape in [fireShape, core] { stage.addSubview(shape) }
        buildPan()
        for _ in 0..<8 { fumes.append((air.disc(0, 0, 10, paint.ink), air.disc(0, 0, 10, stage.shade(0.48)))) }
        stage.addSubview(air)
        buildCloud()
        stage.addSubview(shower)
        pour()
        lay(0)
    }

    private func buildPan() {
        for (colour, width) in [(paint.ground, 20), (stage.shade(0.5), 12)] as [(UIColor, CGFloat)] {
            stage.piece(stroke: colour, width: width) { path in
                path.move(to: CGPoint(x: 154, y: Popcorn.rim + 12))
                path.addCurve(to: CGPoint(x: 268, y: Popcorn.rim - 4), controlPoint1: CGPoint(x: 190, y: Popcorn.rim + 12), controlPoint2: CGPoint(x: 210, y: Popcorn.rim - 2))
            }
        }
        let low = Popcorn.floor, rim = Popcorn.rim
        func outline(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: -150, y: rim))
            path.addLine(to: CGPoint(x: -141, y: low - 16))
            path.addQuadCurve(to: CGPoint(x: -122, y: low), controlPoint: CGPoint(x: -138, y: low))
            path.addLine(to: CGPoint(x: 122, y: low))
            path.addQuadCurve(to: CGPoint(x: 141, y: low - 16), controlPoint: CGPoint(x: 138, y: low))
            path.addLine(to: CGPoint(x: 150, y: rim))
        }
        stage.piece(fill: paint.ground, outline)
        stage.piece(fill: stage.shade(0.12), outline)
        for view in [heap, seeds] { stage.addSubview(view) }
        stage.piece(stroke: stage.shade(0.5), width: 6, outline)
        // Of glass: what it turns around is the middle of its edge
        let glass = stage.shade(0.62), top = -Popcorn.lidHigh
        lid.piece(fill: paint.ink.withAlphaComponent(0.1), stroke: glass, width: 5) { path in
            path.move(to: CGPoint(x: -148, y: -5))
            path.addCurve(to: CGPoint(x: 148, y: -5), controlPoint1: CGPoint(x: -132, y: top - 12), controlPoint2: CGPoint(x: 132, y: top - 12))
            path.close()
        }
        lid.piece(stroke: paint.ink.withAlphaComponent(0.55), width: 4) { path in
            path.move(to: CGPoint(x: -112, y: -24))
            path.addQuadCurve(to: CGPoint(x: -66, y: -39), controlPoint: CGPoint(x: -92, y: -35))
        }
        lid.line(0, top - 4, 0, top - 7, glass, 5)
        lid.line(-9, top - 11, 9, top - 11, glass, 9)
        stage.addSubview(lid)
    }

    /// All that is left of it: a black cloud, and a grain that is sorry.
    private func buildCloud() {
        for (x, y, size) in [(-96, 62, 32), (-52, 44, 42), (0, 36, 50), (54, 46, 42), (98, 64, 32), (-26, 70, 38), (30, 72, 38)] as [(CGFloat, CGFloat, CGFloat)] {
            cloud.disc(x, y, size, stage.shade(0.24))
        }
        let sorry = cloud.group(0, Popcorn.rim - 34)
        for (colour, width) in [(paint.ground, 7.5), (stage.shade(0.6), 0)] as [(UIColor, CGFloat)] { sorry.piece(1.5, fill: colour, stroke: width > 0 ? colour : nil, width: width / 1.5, Puff.outline) }
        sorry.piece(1.5, stroke: paint.ground, width: 2.2) { path in
            for side in [-5, 5] as [CGFloat] { path.line(side - 2, -5, side + 2, -1); path.line(side - 2, -1, side + 2, -5) }
            path.move(to: CGPoint(x: -4, y: 8))
            path.addQuadCurve(to: CGPoint(x: 4, y: 8), controlPoint: CGPoint(x: 0, y: 2))
        }
        cloud.isHidden = true
        stage.addSubview(cloud)
    }

    /// Two rows of hard grains; and the places of the white ones, from the bottom.
    private func pour() {
        for view in [heap, seeds, shower] { view.subviews.forEach { $0.removeFromSuperview() } }
        corns = (0..<Popcorn.grains).map { index in
            let isUnder = index < Popcorn.under, count = isUnder ? Popcorn.under : Popcorn.grains - Popcorn.under
            let x = (CGFloat(isUnder ? index : index - Popcorn.under) - CGFloat(count - 1) / 2) * 19
            return Grain(x: x, y: Popcorn.floor - (isUnder ? 11 : 26), lean: CGFloat(index * 47 % 50 - 25) * .pi / 180, seed: seed())
        }
        heapPlaces = Popcorn.rows.enumerated().flatMap { row, count in
            (0..<count).map { CGPoint(x: (CGFloat($0) - CGFloat(count - 1) / 2) * 37 + CGFloat(row % 2 * 8 - 4), y: Popcorn.floor - 19 - CGFloat(row) * 25 + .random(in: -3...3)) }.shuffled()
        }
        popped = 0
        ripe = .random(in: 0..<Popcorn.grains)
        heat = 0
        pause = 0
        scorched = 0
        poured = 0
        burnt = nil
        cloud.isHidden = true
    }

    private func seed() -> UIView {
        func outline(_ path: UIBezierPath) {
            path.move(to: CGPoint(x: 0, y: -10))
            path.addCurve(to: CGPoint(x: 7, y: 5), controlPoint1: CGPoint(x: 5, y: -7), controlPoint2: CGPoint(x: 9, y: 0))
            path.addQuadCurve(to: CGPoint(x: -7, y: 5), controlPoint: CGPoint(x: 0, y: 10))
            path.addCurve(to: CGPoint(x: 0, y: -10), controlPoint1: CGPoint(x: -9, y: 0), controlPoint2: CGPoint(x: -5, y: -7))
            path.close()
        }
        let seed = seeds.group()
        seed.piece(stroke: paint.ground, width: 4, outline)
        seed.piece(fill: paint.corn, outline)
        seed.piece(fill: paint.ink) { path in
            path.move(to: CGPoint(x: 0, y: -10))
            path.addQuadCurve(to: CGPoint(x: 4.6, y: -4.5), controlPoint: CGPoint(x: 3, y: -8))
            path.addQuadCurve(to: CGPoint(x: -4.6, y: -4.5), controlPoint: CGPoint(x: 0, y: -6.5))
            path.addQuadCurve(to: CGPoint(x: 0, y: -10), controlPoint: CGPoint(x: -3, y: -8))
            path.close()
        }
        return seed
    }

    override func down(_ p: CGPoint) { if burnt == nil && served == nil { isHeld = true } }
    override func up(_ p: CGPoint) { isHeld = false }

    override func tick(_ dt: Double) {
        // It cools down fast: letting go too soon has to be seen, and the pan does not finish by itself
        heat = (heat + (isHeld ? dt * 0.5 : -dt * 1.4)).clamped(0, Popcorn.hottest)
        poured += dt
        if burnt == nil && served == nil {
            let isBurning = isHeld && isQuiet || heat > tooHot
            scorched = isBurning ? scorched + dt : max(0, scorched - dt / 2)
        }
        if let burnt {
            self.burnt = burnt + dt
            if burnt > 1.2 { pour() }
        } else if let served {
            if served > 0.5 { filled = 100 }
        } else if scorched > forgiven {
            blacken()
        } else if !isQuiet {
            if heat > Popcorn.pops {
                pause -= dt
                if pause <= 0 { burst() }
            }
        } else if !isHeld {
            serve()
        }
        lay(dt)
    }

    /// The shower goes on while the bar is won.
    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { lay(dt) }
    }

    /// First one, then all of them, then one here and there.
    private func burst() {
        pause = 0.42 - 0.36 * sin(.pi * min(1, Double(popped) / Double(Popcorn.grains) * 1.05))
        let puff = Puff(paint, brown: stage.shade(0.45), black: stage.shade(0.3))
        heap.addSubview(puff)
        corns[ripe].puff = puff
        corns[ripe].rest = heapPlaces[popped]
        corns[ripe].seed.isHidden = true
        popped += 1
        lidSpeed = -70
        filled = Double(popped) / Double(Popcorn.grains) * 96
        Sounds.shared.play(.click, degree: popped % 4)
        tap(.light)
        ripe = corns.indices.filter { corns[$0].puff == nil }.randomElement() ?? ripe
    }

    /// The fire goes out at the right moment: the lid flies off, and all of it leaps out of the pan.
    private func serve() {
        served = 0
        tap(.medium)
        for index in corns.indices {
            corns[index].speed = CGPoint(x: corns[index].rest.x * 1.6 + .random(in: -90...90), y: .random(in: -560 ... -330))
            if let puff = corns[index].puff { shower.addSubview(puff) }
        }
    }

    private func blacken() {
        burnt = 0
        isHeld = false
        lidSpeed = -160
        corns.forEach { $0.puff?.burn() }
        fail()
    }

    // MARK: What is seen

    private func lay(_ dt: Double) {
        let dt = CGFloat(dt), t = CGFloat(time)
        layFire(dt)
        kitchen.swing(t)
        dial?.show(heat / Popcorn.hottest, t)
        if let served { self.served = served + Double(dt) }
        for index in corns.indices { corns[index].puff == nil ? laySeed(index, t) : fly(index, dt) }
        layLid(dt, t)
        layFumes(t)
        if let burnt {
            let age = CGFloat(burnt), grown = min(1, age * 5)
            cloud.isHidden = false
            cloud.alpha = ((1.2 - age) * 4).clamped(0, 1)
            cloud.transform = .init(translationX: 0, y: (1 - grown) * 60 - age * 16).scaledBy(x: 0.3 + grown * 0.7, y: 0.3 + grown * 0.7)
        }
    }

    /// The knob and the fire follow the finger; left alone, they give a start now and then, to be noticed.
    private func layFire(_ dt: CGFloat) {
        let since = time.truncatingRemainder(dividingBy: 2.2), isCalling = since < 0.5 && poured > 1 && burnt == nil && served == nil
        let call = isCalling ? CGFloat(sin(since / 0.5 * .pi)) : 0
        fire = fire.towards(isHeld ? 1 : Popcorn.pilot + call * 0.35, 13, dt)
        knob = knob.towards(isHeld ? 1 : call * 0.3, 16, dt)
        kitchen.turn(knob)
        let count = 9, half = CGFloat(count - 1) / 2, y = Popcorn.fireplace, t = CGFloat(time)
        for (shape, size) in [(fireShape, 1), (core, 0.45)] as [(Shape, CGFloat)] {
            shape.draw { path in
                for index in 0..<count {
                    let place = CGFloat(index) - half, outer = abs(place) / half, x = place * 27, wide = (6 + 8 * fire) * size
                    let dance = sin(t * 13 + CGFloat(index) * 1.7) * 0.13 + sin(t * 21 + CGFloat(index) * 2.9) * 0.08
                    // Those of the sides go round the pan when it roars
                    let high = (9 + 30 * fire + 26 * outer * outer * fire * fire) * (1 + dance) * size, lean = place * outer * 7 * fire
                    path.move(to: CGPoint(x: x, y: y))
                    path.addCurve(to: CGPoint(x: x + lean * size, y: y - high), controlPoint1: CGPoint(x: x - wide * 1.3, y: y), controlPoint2: CGPoint(x: x - wide + lean * 0.3, y: y - high * 0.5))
                    path.addCurve(to: CGPoint(x: x, y: y), controlPoint1: CGPoint(x: x + wide + lean * 0.3, y: y - high * 0.5), controlPoint2: CGPoint(x: x + wide * 1.3, y: y))
                }
            }
        }
    }

    /// It trembles as it gets hot, the next one to pop more than the others.
    private func laySeed(_ index: Int, _ t: CGFloat) {
        let grain = corns[index], isNext = index == ripe && heat > Popcorn.pops && burnt == nil
        let falling = (CGFloat(poured) * 2.6 - CGFloat(index % Popcorn.under) * 0.07 - CGFloat(index / Popcorn.under) * 0.25).clamped(0, 1)
        let shiver = heat > 0.12 ? sin(t * 60 + CGFloat(index) * 2) * CGFloat(min(1, heat)) * (isNext ? 2.6 : 1.3) : 0
        let isFilledAgain = time > poured + 0.1
        grain.seed.center = CGPoint(x: grain.x + shiver, y: grain.y - (isFilledAgain ? (1 - falling * falling) * 70 : 0))
        grain.seed.transform = CGAffineTransform(rotationAngle: grain.lean).scaledBy(x: isNext ? 1.22 : 1, y: isNext ? 1.22 : 1)
    }

    /// It leaps to its place on the heap; served, it leaps out of the pan.
    private func fly(_ index: Int, _ dt: CGFloat) {
        var grain = corns[index]
        grain.age += Double(dt)
        if served != nil {
            grain.speed.y += 900 * dt
            grain.place = CGPoint(x: grain.place.x + grain.speed.x * dt, y: grain.place.y + grain.speed.y * dt)
        } else {
            let way = CGFloat(min(1, grain.age / Popcorn.leap))
            grain.place = CGPoint(x: grain.x + (grain.rest.x - grain.x) * way, y: grain.y + (grain.rest.y - grain.y) * way - 104 * way * (1 - way))
        }
        let turned = grain.turn + CGFloat(served == nil ? min(grain.age, Popcorn.leap) : grain.age) * 7.3
        // Those of the bottom go brown first
        let deep = ((grain.rest.y - Popcorn.floor + 110) / 90).clamped(0, 1)
        let brown = served != nil ? 0 : (CGFloat(scorched / forgiven) * 1.5 - 0.5 * (1 - deep)).clamped(0, 1)
        grain.puff?.center = grain.place
        grain.puff?.lay(turned: turned, size: min(1, CGFloat(grain.age) * 7 + 0.35) * (burnt == nil ? 1 : 0.84), brown: brown)
        corns[index] = grain
    }

    /// The heap lifts it when it is high enough, and it rings at every pop.
    private func layLid(_ dt: CGFloat, _ t: CGFloat) {
        if let served {
            let away = CGFloat(served)
            lid.center = CGPoint(x: away * 420, y: Popcorn.rim + lidY - away * away * 900 - away * 420)
            lid.transform = CGAffineTransform(rotationAngle: away * 5.8)
            return
        }
        let rest = -14 * (CGFloat(popped - 17) / 9).clamped(0, 1)
        lidSpeed += 520 * dt
        // Never as far as the bar
        lidY = max(lidY + lidSpeed * dt, rest - 9)
        if lidY > rest && lidSpeed > 0 {
            lidY = max(rest, lidY - 90 * dt)
            lidSpeed = 0
        }
        lid.center = CGPoint(x: 0, y: Popcorn.rim + lidY)
        lid.transform = CGAffineTransform(rotationAngle: lidY * sin(t * 9) * 0.0021)
    }

    /// White steam while it pops; then smoke, darker and thicker, well before it burns.
    private func layFumes(_ t: CGFloat) {
        let smoke = CGFloat(scorched / forgiven).clamped(0, 1), steam = (CGFloat(heat - 0.45) * 3).clamped(0, 1) * (1 - smoke)
        air.isHidden = burnt != nil || served != nil || max(steam, smoke) < 0.02
        guard !air.isHidden else { return }
        for (index, one) in fumes.enumerated() {
            let way = (t * 0.6 + CGFloat(index) * 0.381).truncatingRemainder(dividingBy: 1), seen = min(1, way * 5) * (1 - way)
            let place = CGPoint(x: (index % 2 == 0 ? -1 : 1) * (138 + way * 16 + sin(way * 7 + CGFloat(index)) * 7), y: Popcorn.rim - 6 - way * 74)
            let thick = (0.7 + way * 1.5) * (0.5 + smoke * 0.7), thin = 0.4 + way * 0.8
            one.steam.center = place
            one.steam.transform = .init(scaleX: thin, y: thin)
            one.steam.alpha = seen * steam * 0.3
            one.smoke.center = place
            one.smoke.transform = .init(scaleX: thick, y: thick)
            one.smoke.alpha = seen * min(1, smoke * 6)
        }
    }
}

/// A grain once it has popped: white lobes around its skin. Too long on the fire, it goes brown from below.
private final class Puff: UIView {
    private let spun = UIView(), body: Shape, front: Shape, details = UIView(), skin: Shape
    private let brown: UIColor, black: UIColor, paint: Paint
    private var isBurnt = false

    static func outline(_ path: UIBezierPath) {
        for (x, y, radius) in [(-7, -5, 11.5), (8, -7, 8.5), (9, 5, 10), (-3, 9, 8.5), (-13, 5, 6.5)] as [(CGFloat, CGFloat, CGFloat)] {
            path.move(to: CGPoint(x: x + radius, y: y))
            path.addArc(withCenter: CGPoint(x: x, y: y), radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: true)
            path.close()
        }
    }

    init(_ paint: Paint, brown: UIColor, black: UIColor) {
        (self.paint, self.brown, self.black) = (paint, brown, black)
        body = Shape(fill: paint.ink)
        front = Shape(fill: paint.ink)
        skin = Shape(stroke: paint.corn, width: 3)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        spun.piece(fill: paint.ground, stroke: paint.ground, width: 5, Puff.outline)
        body.draw(Puff.outline)
        front.draw(Puff.outline)
        front.isHidden = true
        spun.addSubview(body)
        details.piece(stroke: paint.ground.withAlphaComponent(0.75), width: 2) { path in
            for (x, y, radius, from, over) in [(0, -4, 9, 310, 95), (6, 7, 7, 150, 110), (-8, 2, 6, 60, 100)] as [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] {
                let start = from * .pi / 180
                path.move(to: CGPoint(x: x + cos(start) * radius, y: y + sin(start) * radius))
                path.addArc(withCenter: CGPoint(x: x, y: y), radius: radius, startAngle: start, endAngle: start + over * .pi / 180, clockwise: true)
            }
        }
        skin.draw { $0.addArc(withCenter: CGPoint(x: 0, y: 2), radius: 5, startAngle: .pi / 6, endAngle: .pi * 2 / 3, clockwise: true) }
        details.addSubview(skin)
        for view in [spun, front, details] { addSubview(view) }
    }

    required init?(coder: NSCoder) { nil }

    func lay(turned: CGFloat, size: CGFloat, brown share: CGFloat) {
        transform = .init(scaleX: size, y: size)
        let turn = CGAffineTransform(rotationAngle: turned)
        spun.transform = turn
        details.transform = turn
        guard !isBurnt else { return }
        body.shape.fillColor = (share > 0 ? brown : paint.ink).cgColor
        front.isHidden = share == 0 || share == 1
        front.transform = turn.concatenating(.init(scaleX: 1 - 0.35 * share, y: 1 - 0.35 * share)).concatenating(.init(translationX: 0, y: -7 * share))
    }

    func burn() {
        isBurnt = true
        front.isHidden = true
        body.shape.fillColor = black.cgColor
        skin.shape.strokeColor = paint.ground.cgColor
    }
}
