import UIKit

/// A bar of 5 that holds 3, an empty glass of 5 and a full glass of 3. The bar is poured as the glasses are: into the
/// big one, topped up with the small one, then back. The small one into the bar is one part too many: it overflows, and
/// all is as it was. Drag what is to be poured, or touch it, then what it goes into. The barman hates to spill.
///
/// HARDCORE: glasses of 4 and 3, which hold 1 and 3: two more pours. Overflowing is a fall.
final class PouringGlasses: Level {
    /// A part of water, as wide and as high in the glasses as in the bar.
    private static let wide: CGFloat = 96, part: CGFloat = 30
    /// What a glass has above its last mark, and from the water to the middle of the outline.
    private static let brim: CGFloat = 8, edge: CGFloat = 6.5
    /// From the middle to each glass, and the bottom of their water, from the middle of the bar.
    private static let apart: CGFloat = 262, floor: CGFloat = 195
    /// How high above a glass another one is poured, and how far the bar leans.
    private static let lip: CGFloat = 16, tubeTilt: CGFloat = 10
    private static let lifting: CGFloat = 0.32, falling: CGFloat = 0.13, spillingTime: CGFloat = 1.1, nodding: CGFloat = 0.35
    private static let spills: [CGFloat] = [-184, -138, -94, 77, 123, 167]
    private static let tube = 0, big = 1, small = 2

    /// What holds water: its place is its middle, and a part of water has the same size in all of them.
    private final class Vessel: UIView {
        let size: Int, start: Int, wide: CGFloat, high: CGFloat, home: CGPoint
        let water = Shape(), outline = Shape()
        var place: CGPoint, before: CGPoint, tilt: CGFloat = 0
        /// What it holds, and what is seen of it, a little late.
        var held: Int, shown: CGFloat
        /// Its water, stirred when it moves: how it leans, how fast that changes, and how much it ripples.
        var lean: CGFloat = 0, sway: CGFloat = 0, ripple: CGFloat = 0, speed: CGFloat = 0
        /// From 0 to 1, whether it is taken or aimed at; and the seconds left to nod.
        var taken: CGFloat = 0, nod: CGFloat = 0
        var rim: CGFloat { home.y - high / 2 }

        init(_ size: Int, _ start: Int, wide: CGFloat, high: CGFloat, home: CGPoint) {
            self.size = size
            self.start = start
            self.wide = wide
            self.high = high
            self.home = home
            place = home
            before = home
            held = start
            shown = CGFloat(start)
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { nil }
    }

    private struct Pour {
        let from: Int, to: Int, amount: Int
        var age: CGFloat = 0
        /// To the right, or to the left.
        var way: CGFloat { from == PouringGlasses.big || to == PouringGlasses.small ? 1 : -1 }
        var seconds: CGFloat { 0.25 + 0.11 * CGFloat(amount) }
        /// What has left, and what has fallen where it goes.
        var gone: CGFloat { ((age - PouringGlasses.lifting) / seconds).clamped(0, 1) * CGFloat(amount) }
        var arrived: CGFloat { ((age - PouringGlasses.lifting - PouringGlasses.falling) / seconds).clamped(0, 1) * CGFloat(amount) }
        var isRunning: Bool { age > PouringGlasses.lifting }
        var isOver: Bool { age > PouringGlasses.lifting + seconds + PouringGlasses.falling }
    }

    private struct Drop { var place: CGPoint, speed: CGPoint, size: CGFloat, floor: CGFloat }

    override var fuse: Double { 90 }
    /// What the barman feels: how worried he is, then how glad; the middle of his head, over the number.
    private var worry: CGFloat = 0, glad: CGFloat = 0, look = CGPoint(x: 0, y: 0.2), man: Picture!
    private static let head: CGFloat = 62
    private lazy var vessels = [
        Vessel(5, 3, wide: 5 * PouringGlasses.wide, high: PouringGlasses.part, home: .zero),
        PouringGlasses.glass(hard(5, 4), hard(0, 1), x: -PouringGlasses.apart),
        PouringGlasses.glass(3, 3, x: PouringGlasses.apart)
    ]
    private static func glass(_ size: Int, _ start: Int, x: CGFloat) -> Vessel {
        let high = CGFloat(size) * part + brim
        return Vessel(size, start, wide: wide, high: high, home: CGPoint(x: x, y: floor - high / 2))
    }
    private var tube: Vessel { vessels[PouringGlasses.tube] }
    /// Everything is drawn from the middle of the bar.
    private let stage = UIView(), stream = Shape(), holes = Shape(), spill = Shape(), splashes = Shape()
    private var grips: [Grip] = []
    private var chosen: Int?, dragged: Int?, aimed: Int?, moved = false
    private var from = CGPoint.zero, finger = CGPoint.zero
    private var pour: Pour?, drops: [Drop] = [], nextDrop: CGFloat = 0
    /// From 0 to 1, how far the water of the bar has run to its right end.
    private var slide: CGFloat = 0
    /// Seconds since the bar began to overflow.
    private var spilling: CGFloat = 0
    override var overflow: CGRect {
        let long = tube.wide / 2 + PouringGlasses.edge, thick = PouringGlasses.part / 2 + PouringGlasses.edge
        return CGRect(x: W / 2 - long, y: barY - thick, width: long * 2, height: thick * 2)
    }

    override func build() {
        let edge = PouringGlasses.edge, floor = PouringGlasses.floor
        bar.isHidden = true
        // The number stands between the glasses, and leaves room above the bar to pour into it
        number.center.y = barY + floor + edge - number.font.ascender + number.bounds.height / 2
        let reach = barWidth / 2
        _ = Picture(self, CGRect(x: -reach, y: -150, width: barWidth, height: 92), behind: true) { Crayon(on: $0, time: 0).bottles(-reach + 6, reach - 6, -64) }
        man = Picture(self, CGRect(x: -74, y: 10, width: 148, height: 120)) { [unowned self] in
            Crayon(on: $0, time: CGFloat(self.time + self.cheered)).barman(0, PouringGlasses.head, self.look.x, self.look.y, self.worry * (1 - self.glad), self.glad)
        }
        stage.isUserInteractionEnabled = false
        add(stage, W / 2, barY)
        let shelf = Shape(stroke: paint.ink.over(paint.ground, 0.6), width: 4)
        shelf.draw { path in
            path.move(to: CGPoint(x: -PouringGlasses.apart - 74, y: floor + edge + 4.5))
            path.addLine(to: CGPoint(x: PouringGlasses.apart + 74, y: floor + edge + 4.5))
        }
        stage.addSubview(shelf)
        vessels.forEach(fit)
        holes.shape.fillColor = paint.ground.cgColor
        spill.shape.fillColor = paint.fill.cgColor
        splashes.shape.fillColor = paint.fill.cgColor
        stream.shape.strokeColor = paint.fill.cgColor
        stream.shape.fillColor = nil
        for part in [holes, spill, stream, splashes] {
            part.layer.zPosition = 2
            stage.addSubview(part)
        }
        // What the finger lands on, with room around
        grip(PouringGlasses.tube, "tank", CGRect(x: -tube.wide / 2 - 40, y: -60, width: tube.wide + 80, height: 94))
        for (index, name) in [(PouringGlasses.big, "glass5"), (PouringGlasses.small, "glass3")] {
            grip(index, name, CGRect(x: vessels[index].home.x - 98, y: 34, width: 196, height: H - barY - 34))
        }
        tell()
        lay()
    }

    /// The parts of a vessel that never change.
    private func fit(_ vessel: Vessel) {
        let edge = PouringGlasses.edge, part = PouringGlasses.part, half = vessel.wide / 2, high = vessel.high / 2, isTube = vessel === tube
        let ground = Shape(fill: paint.ground), track = Shape(fill: isTube ? paint.track : nil), marks = Shape(stroke: paint.ink, width: 3.5), gaps = Shape(stroke: paint.ground, width: 9)
        let inside = CAShapeLayer(), inner = UIBezierPath(), outer = UIBezierPath()
        if isTube {
            // By this path, whose ends are true half circles
            inner.append(UIBezierPath(cgPath: CGPath(roundedRect: CGRect(x: -half, y: -high, width: half * 2, height: high * 2), cornerWidth: high, cornerHeight: high, transform: nil)))
            outer.append(UIBezierPath(cgPath: CGPath(roundedRect: CGRect(x: -half - edge, y: -high - edge, width: (half + edge) * 2, height: (high + edge) * 2), cornerWidth: high + edge, cornerHeight: high + edge, transform: nil)))
        } else {
            cup(inner, half, high, 9)
            cup(outer, half + edge, high, 15, under: edge)
        }
        inside.path = inner.cgPath
        track.shape.path = inner.cgPath
        ground.shape.path = outer.cgPath
        vessel.outline.shape.path = outer.cgPath
        vessel.outline.shape.strokeColor = paint.ink.cgColor
        vessel.outline.shape.fillColor = nil
        vessel.water.shape.fillColor = paint.fill.cgColor
        vessel.water.layer.mask = inside
        for shape in [gaps, marks] {
            shape.draw { path in
                for mark in 1...(isTube ? vessel.size - 1 : vessel.size) {
                    if isTube {
                        let x = -half + CGFloat(mark) * PouringGlasses.wide
                        path.move(to: CGPoint(x: x, y: -high - edge))
                        path.addLine(to: CGPoint(x: x, y: -high + 11))
                    } else {
                        let y = high - CGFloat(mark) * part
                        path.move(to: CGPoint(x: -half - edge, y: y))
                        path.addLine(to: CGPoint(x: -half + 20, y: y))
                    }
                }
            }
        }
        for one in [ground, track, vessel.water, gaps, marks, vessel.outline] { vessel.addSubview(one) }
        stage.addSubview(vessel)
    }

    /// The shape of a glass, open at the top.
    private func cup(_ path: UIBezierPath, _ half: CGFloat, _ high: CGFloat, _ round: CGFloat, under: CGFloat = 0) {
        let low = high + under
        path.move(to: CGPoint(x: -half, y: -high))
        path.addLine(to: CGPoint(x: -half, y: low - round))
        path.addQuadCurve(to: CGPoint(x: -half + round, y: low), controlPoint: CGPoint(x: -half, y: low))
        path.addLine(to: CGPoint(x: half - round, y: low))
        path.addQuadCurve(to: CGPoint(x: half, y: low - round), controlPoint: CGPoint(x: half, y: low))
        path.addLine(to: CGPoint(x: half, y: -high))
    }

    /// Fills the real bar, and says what each holds for who cannot see it.
    private func tell() {
        for (grip, vessel) in zip(grips, vessels) { grip.accessibilityValue = "\(vessel.held)/\(vessel.size)" }
        filled = Double(tube.held) * 100 / Double(tube.size)
    }

    // MARK: The finger

    private func grip(_ index: Int, _ name: String, _ area: CGRect) {
        let grip = Grip().sized(area.width, area.height).named(name)
        grip.isAccessibilityElement = true
        if index == PouringGlasses.tube { grip.accessibilityLabel = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String }
        grips.append(grip)
        add(grip, W / 2 + area.midX, barY + area.midY)
        let place = { [unowned self] (finger: CGPoint) in CGPoint(x: finger.x - self.W / 2, y: finger.y - self.barY) }
        grip.onStart = { [unowned self] finger in
            guard self.pour == nil, self.spilling == 0, self.dragged == nil else { return }
            self.dragged = index
            self.moved = false
            self.from = place(finger)
            self.finger = self.from
        }
        grip.onMove = { [unowned self] _, finger in
            guard self.dragged == index else { return }
            self.finger = place(finger)
            if !self.moved && self.finger.distance(to: self.from) > 14 && self.vessels[index].held > 0 {
                self.moved = true
                self.chosen = nil
            }
            self.aimed = self.moved ? self.aim(index) : nil
        }
        grip.onEnd = { [unowned self] _, _, _ in
            guard self.dragged == index else { return }
            let to = self.moved ? self.aim(index) : nil
            self.dragged = nil
            self.aimed = nil
            if let to { self.pour(index, to) } else if !self.moved { self.choose(index) }
        }
    }

    /// What would be filled if the finger let go there.
    private func aim(_ source: Int) -> Int? {
        let isTube = source == PouringGlasses.tube
        let glass = [PouringGlasses.big, PouringGlasses.small].first { $0 != source && abs(finger.x - vessels[$0].home.x) < (finger.y > 34 ? 120 : 62) }
        if let glass, finger.y > (isTube ? 28 : -25) { return glass }
        return !isTube && (finger.y < 40 || vessels[source].place.y - vessels[source].high / 2 < -8) ? PouringGlasses.tube : nil
    }

    private func choose(_ what: Int) {
        let first = chosen
        chosen = nil
        if let first {
            if first != what { pour(first, what) }
        } else if vessels[what].held > 0 {
            chosen = what
        } else {
            vessels[what].nod = PouringGlasses.nodding
        }
    }

    private func pour(_ source: Int, _ to: Int) {
        let amount = to == PouringGlasses.tube ? vessels[source].held : min(vessels[source].held, vessels[to].size - vessels[to].held)
        guard amount > 0 else { vessels[to].nod = PouringGlasses.nodding; return }
        pour = Pour(from: source, to: to, amount: amount)
        Sounds.shared.play(.drop)
    }

    // MARK: Time

    override func tick(_ dt: Double) {
        let seconds = CGFloat(dt)
        if pour != nil { flow(seconds) }
        feel(seconds)
        for (index, vessel) in vessels.enumerated() {
            if pour?.from != index { rest(index, vessel, seconds) }
            stir(index, vessel, seconds)
        }
        if pour?.from != PouringGlasses.tube { slide = near(slide, 0, 9, seconds) }
        if spilling > 0 {
            spilling += seconds
            if spilling > PouringGlasses.spillingTime && pour == nil {
                spilling = 0
                vessels.forEach { $0.held = $0.start }
                tell()
            }
        } else if pour == nil {
            vessels.forEach { $0.shown = near($0.shown, CGFloat($0.held), 9, seconds) }
        }
        for index in drops.indices {
            drops[index].speed.y += 760 * seconds
            drops[index].place.x += drops[index].speed.x * seconds
            drops[index].place.y += drops[index].speed.y * seconds
        }
        drops.removeAll { $0.speed.y > 0 && $0.place.y > $0.floor }
        lay()
        // Once the last drop is seen in the bar
        if pour == nil && spilling == 0 && tube.held == tube.size { tell() }
    }

    /// Seconds since it was won, when the time of the level stands still.
    private var cheered = 0.0

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { cheered += dt; feel(CGFloat(dt)) }
    }

    /// His eyes go with what is carried, and he already fears for it.
    private func feel(_ seconds: CGFloat) {
        let eyed = (pour?.from ?? dragged ?? chosen).map { vessels[$0] }
        look.x = near(look.x, ((eyed?.place.x ?? 0) / 120).clamped(-1, 1), 9, seconds)
        look.y = near(look.y, eyed.map { (($0.place.y - PouringGlasses.head) / 90).clamped(-1, 1) } ?? 0.2, 9, seconds)
        let isNear = pour?.to == PouringGlasses.tube && tube.shown > 4.2
        worry = near(worry, spilling > 0 ? 1 : isNear && !isWon ? 0.5 : 0, 10, seconds)
        glad = near(glad, tube.held == tube.size ? 1 : 0, 12, seconds)
        man.redraw()
    }

    /// Goes towards a goal, faster when it is far.
    private func near(_ value: CGFloat, _ goal: CGFloat, _ speed: CGFloat, _ seconds: CGFloat) -> CGFloat { value + (goal - value) * min(1, speed * seconds) }

    /// Goes back to its place, or follows the finger.
    private func rest(_ index: Int, _ vessel: Vessel, _ seconds: CGFloat) {
        let isTube = index == PouringGlasses.tube, isTaken = chosen == index || dragged == index
        vessel.taken = near(vessel.taken, isTaken || aimed == index ? 1 : 0, 18, seconds)
        vessel.nod = max(0, vessel.nod - seconds)
        var to = CGPoint(x: vessel.home.x, y: vessel.home.y - (isTaken ? 11 : 0)), tilt: CGFloat = 0
        if dragged == index && moved {
            let far = finger - from
            guard isTube else {
                vessel.place = vessel.home + far
                vessel.tilt = near(vessel.tilt, 0, 14, seconds)
                return
            }
            // Too long to be carried about: it comes a little, and leans over the glass it is taken to
            to.x += (far.x * 0.3).clamped(-26, 26)
            to.y += (far.y * 0.3).clamped(-40, 0)
            tilt = aimed.map { vessels[$0].home.x < 0 ? -4 : 4 } ?? (far.x / 90).clamped(-2, 2)
        }
        // From one glass to the other, the bar makes room
        if let pour, isTube, pour.to != index { to.y = min(to.y, vessels[pour.to].rim - PouringGlasses.lip - PouringGlasses.wide - 44) }
        vessel.place = CGPoint(x: near(vessel.place.x, to.x, 13, seconds), y: near(vessel.place.y, to.y, 13, seconds))
        vessel.tilt = near(vessel.tilt, tilt, 13, seconds)
    }

    /// Water lags behind what carries it, then swings until it is still.
    private func stir(_ index: Int, _ vessel: Vessel, _ seconds: CGFloat) {
        guard seconds > 0 else { return }
        let speed = (vessel.place.x - vessel.before.x) / seconds, push = (speed - vessel.speed).clamped(-600, 600), lift = abs(vessel.place.y - vessel.before.y)
        vessel.speed = speed
        vessel.before = vessel.place
        vessel.sway += push * 0.006 - (vessel.lean * 170 + vessel.sway * 4.5) * seconds
        vessel.lean = (vessel.lean + vessel.sway * seconds).clamped(-0.3, 0.3)
        if let pour, pour.to == index, pour.isRunning {
            vessel.ripple = near(vessel.ripple, 3, 12, seconds)
        } else {
            vessel.ripple = min(3.2, vessel.ripple * exp(-2.2 * seconds) + abs(push) * 0.0012 + lift * 0.03)
        }
    }

    private func flow(_ seconds: CGFloat) {
        guard var pour else { return }
        let source = vessels[pour.from], target = vessels[pour.to], way = pour.way, half = tube.wide / 2
        source.taken = near(source.taken, 1, 18, seconds)
        if source === tube {
            // Its low end comes above the glass
            let low = turned(way * half, 0, way * PouringGlasses.tubeTilt)
            source.tilt = near(source.tilt, way * PouringGlasses.tubeTilt, 10, seconds)
            source.place.x = near(source.place.x, target.home.x - way * 14 - low.x, 12, seconds)
            source.place.y = near(source.place.y, min(target.rim - 34, 40) - low.y, 12, seconds)
            slide = near(slide, way > 0 ? 1 : 0, 13, seconds)
        } else {
            // Its lip comes above what it fills, and it leans more and more as it empties
            source.tilt = near(source.tilt, way * max(80, lipAngle(source) + 6), 13, seconds)
            let lip = turned(way * source.wide / 2, -source.high / 2, source.tilt)
            // Along the bar, it follows the end of the water
            let along = target === tube ? (-half + tube.shown * PouringGlasses.wide - 8).clamped(-half + 14, half - 14) : target.home.x
            source.place.x = near(source.place.x, along - way * 12 - lip.x, 18, seconds)
            source.place.y = near(source.place.y, (target === tube ? -54 : target.rim - PouringGlasses.lip) - lip.y, 15, seconds)
        }
        let gone = pour.gone, arrived = pour.arrived
        pour.age += seconds
        source.shown -= pour.gone - gone
        target.shown += pour.arrived - arrived
        self.pour = pour
        if pour.arrived > 0 && pour.arrived < CGFloat(pour.amount) { splash(pour, seconds) }
        if target === tube && spilling == 0 && target.shown > CGFloat(target.size) + 0.02 {
            spilling = 0.001
            if isHard { fall() } else { shake() }
        }
        if pour.isOver {
            source.held -= pour.amount
            target.held += pour.amount
            self.pour = nil
            if spilling == 0 && tube.held < tube.size { tell() }
        }
    }

    /// Where the water falls: in the middle of a glass, or just beyond the lip that is above the bar.
    private func landing(_ pour: Pour) -> CGFloat {
        guard pour.to == PouringGlasses.tube else { return vessels[pour.to].home.x }
        let source = vessels[pour.from], lip = source.place.x + turned(pour.way * source.wide / 2, -source.high / 2, source.tilt).x
        return (lip + pour.way * 12).clamped(-tube.wide / 2 + 14, tube.wide / 2 - 14)
    }

    private func splash(_ pour: Pour, _ seconds: CGFloat) {
        nextDrop -= seconds
        guard nextDrop <= 0 else { return }
        nextDrop = 0.035
        let y = pour.to == PouringGlasses.tube ? -PouringGlasses.part / 2 - 6 : surface(pour.to)
        drops.append(Drop(place: CGPoint(x: landing(pour), y: y - 2), speed: CGPoint(x: .random(in: -75...75), y: .random(in: -160 ... -70)), size: .random(in: 1.8...3.6), floor: y))
    }

    private func surface(_ index: Int) -> CGFloat { PouringGlasses.floor - vessels[index].shown * PouringGlasses.part }

    /// How far a glass leans for its water to reach its lip.
    private func lipAngle(_ glass: Vessel) -> CGFloat {
        let water = max(0.01, glass.shown) * PouringGlasses.part * PouringGlasses.wide, all = glass.wide * glass.high
        return atan(water > all / 2 ? 2 * (all - water) / (glass.wide * glass.wide) : glass.high * glass.high / (2 * water)) * 180 / .pi
    }

    /// From the middle of a leaning glass down to its water, which keeps its volume.
    private func level(_ glass: Vessel) -> CGFloat {
        let angle = glass.tilt * .pi / 180, across = glass.wide * abs(sin(angle)), along = glass.high * abs(cos(angle))
        let water = glass.shown.clamped(0, CGFloat(glass.size)) * PouringGlasses.part * PouringGlasses.wide, all = glass.wide * glass.high
        let corner = min(across, along), width = all / max(across, along), inCorner = corner * width / 2, deep: CGFloat
        if water < inCorner {
            deep = sqrt(2 * water * corner / width)
        } else if water > all - inCorner {
            deep = across + along - sqrt(2 * (all - water) * corner / width)
        } else {
            deep = corner + (water - inCorner) / width
        }
        return (across + along) / 2 - deep
    }

    private func turned(_ x: CGFloat, _ y: CGFloat, _ degrees: CGFloat) -> CGPoint { CGPoint(x: x, y: y).applying(.init(rotationAngle: degrees * .pi / 180)) }

    // MARK: What is seen

    private func lay() {
        let front = pour?.from ?? dragged, now = CGFloat(time)
        for (index, vessel) in vessels.enumerated() {
            let nod = vessel.nod / PouringGlasses.nodding
            let shaken = vessel === tube && spilling > 0 ? sin(spilling * 45) * max(0, 0.6 - spilling) * 14 : 0
            vessel.center = CGPoint(x: vessel.place.x + shaken, y: vessel.place.y - abs(sin(nod * 2 * .pi)) * 9 * nod)
            vessel.transform = .init(rotationAngle: vessel.tilt * .pi / 180)
            vessel.layer.zPosition = index == front ? 1 : 0
            vessel.outline.shape.lineWidth = 5 + 4 * vessel.taken
            vessel.water.isHidden = vessel.shown <= 0.02
            vessel.water.draw { vessel === tube ? water($0, now) : sea($0, vessel, now) }
        }
        let opened = UIBezierPath()
        pourOut(opened, now)
        overflow(opened)
        holes.shape.path = opened.cgPath
        splashes.draw { path in
            for drop in drops { path.append(UIBezierPath(ovalIn: CGRect(x: drop.place.x - drop.size, y: drop.place.y - drop.size, width: drop.size * 2, height: drop.size * 2))) }
        }
    }

    /// Level whatever the glass does, but for its waves.
    private func sea(_ path: UIBezierPath, _ glass: Vessel, _ now: CGFloat) {
        let level = level(glass)
        path.move(to: CGPoint(x: -200, y: 200))
        for x in stride(from: CGFloat(-200), through: 200, by: 8) { path.addLine(to: CGPoint(x: x, y: level + glass.lean * x + glass.ripple * sin(x * 0.09 + now * 11))) }
        path.addLine(to: CGPoint(x: 200, y: 200))
        path.close()
        path.apply(.init(rotationAngle: -glass.tilt * .pi / 180))
    }

    /// That of the bar: its end stands straight at rest, and lies down as the bar leans, for the water to stay level.
    private func water(_ path: UIBezierPath, _ now: CGFloat) {
        let half = tube.wide / 2, amount = min(tube.shown, CGFloat(tube.size)) * PouringGlasses.wide
        let left = -half + slide * (tube.wide - amount), lying = min(abs(tube.tilt) / PouringGlasses.tubeTilt, 1) * 5.6, end = end(amount, lying)
        let heights = (0...6).map { PouringGlasses.part / 2 * (CGFloat($0) / 3 - 1) }
        for y in heights {
            let wave = tube.lean * y + tube.ripple * sin(y * 0.3 + now * 11) * 0.8
            let x = amount > tube.wide - 2 ? half + 1 : max(left - 1, left + wave + (tube.tilt < 0 ? end + lying * y : amount)), p = CGPoint(x: x, y: y)
            if path.isEmpty { path.move(to: p) } else { path.addLine(to: p) }
        }
        for y in heights.reversed() {
            let x = slide > 0.01 && tube.tilt > 0 ? min(half + 1, left + amount - end - lying * y) : left - 1
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.close()
    }

    /// How far the water goes from the low end, half way up the bar: near either end, it only fills a corner.
    private func end(_ amount: CGFloat, _ lying: CGFloat) -> CGFloat {
        let corner = lying * PouringGlasses.part / 2, rest = tube.wide - amount
        if amount < corner { return sqrt(2 * lying * amount * PouringGlasses.part) - corner }
        if rest < corner { return tube.wide - sqrt(2 * lying * rest * PouringGlasses.part) + corner }
        return amount
    }

    /// From the lip of the glass, or out of the end of the bar: it opens the outline where it goes through.
    private func pourOut(_ opened: UIBezierPath, _ now: CGFloat) {
        guard let pour, pour.isRunning else { stream.isHidden = true; return }
        let source = vessels[pour.from], way = pour.way, thick = PouringGlasses.part / 2, edge = PouringGlasses.edge, x = landing(pour)
        let lip = source.place + (source === tube ? turned(way * (tube.wide / 2 - 12), 3, source.tilt) : turned(way * (source.wide / 2 - 5), -source.high / 2 + 2, source.tilt))
        let end = pour.to == PouringGlasses.tube ? 8 : max(surface(pour.to) + 6, lip.y + 20)
        // Its head falls first, and its tail last
        let fallen = ((pour.age - PouringGlasses.lifting) / PouringGlasses.falling).clamped(0, 1), gone = ((pour.age - PouringGlasses.lifting - pour.seconds) / PouringGlasses.falling).clamped(0, 1)
        if source === tube {
            let hole = source.place + turned(way * (tube.wide / 2 + edge), 3, source.tilt)
            opened.append(UIBezierPath(ovalIn: CGRect(x: hole.x - 9, y: hole.y - 9, width: 18, height: 18)))
        } else if pour.to == PouringGlasses.tube && fallen > 0.8 {
            opened.append(UIBezierPath(rect: CGRect(x: x - 9, y: -thick - edge - 5, width: 18, height: edge + 5)))
        }
        stream.isHidden = false
        stream.shape.lineWidth = 9 + sin(now * 34)
        stream.draw { path in
            path.move(to: lip)
            path.addQuadCurve(to: CGPoint(x: x, y: lip.y + 22), controlPoint: CGPoint(x: x, y: lip.y))
            path.addLine(to: CGPoint(x: x, y: end))
        }
        stream.shape.strokeStart = gone * gone
        stream.shape.strokeEnd = fallen * fallen
    }

    /// What is too much runs over the side of the bar, on both sides of the number.
    private func overflow(_ opened: UIBezierPath) {
        spill.draw { path in
            guard spilling > 0 else { return }
            let top = PouringGlasses.part / 2, edge = PouringGlasses.edge, count = PouringGlasses.spills.count
            for drip in 0..<2 * count {
                let x = PouringGlasses.spills[drip % count] + CGFloat(drip / count) * 17
                let age = spilling - (CGFloat(drip) * 0.37).truncatingRemainder(dividingBy: 0.3) - CGFloat(drip / count) * 0.2
                guard age > 0 else { continue }
                let late = max(0, age - 0.11 - CGFloat(drip % 3) * 0.04), head = top + 700 * age * age, tail = top + 700 * late * late, wide = 6 + CGFloat(drip % 3) * 2
                if tail < top + edge { opened.append(UIBezierPath(rect: CGRect(x: x - 9, y: top, width: 18, height: min(head - top, edge + 5)))) }
                if tail < H - barY { path.append(UIBezierPath(roundedRect: CGRect(x: x - wide / 2, y: tail - wide / 2, width: wide, height: head - tail + wide), cornerRadius: wide / 2)) }
            }
        }
    }
}
