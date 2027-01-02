import CoreGraphics
import Foundation

/// Makes a recipe live. It knows nothing of the screen nor of the sensors: it is told what happens, and tells what
/// everything has become.
final class Machine {
    struct State: Equatable {
        /// In thousandths of the screen.
        var x: Double, y: Double
        var value: Double
        var words: String
        var tint: Thing.Tint
        var isHidden: Bool
        /// In degrees, and in points of the canvas.
        var turn: Double, w: Double, h: Double
        /// In points per second, for what slides.
        var vx = 0.0, vy = 0.0
        /// How a character feels, and since when.
        var mood = Thing.Mood.calm, moodSince = 0.0
        /// The one it was last sent to, which it looks at.
        var goal: Int?
    }

    /// How the phone is, as long as it is so.
    struct World {
        var held: Set<Int> = []
        /// What a finger on the screen is over, wherever it came down.
        var over: Set<Int> = []
        var finger: CGPoint?
        var up = SIMD3<Double>(0, 0.5, 0.87)
        var heading: Double?
        /// Turned flat since the last tick, clockwise, in degrees.
        var turned = 0.0
        var isPlugged = false, isNear = false, isDark = false, isLoudest = false
        var seconds = 0
        /// How long the player was last away, in seconds.
        var away = 0.0
        var brightness = 0.5
        /// Since the last touch or movement, in seconds.
        var still = 0.0
    }

    enum Effect: Hashable { case fail, sound(Step.Tune), buzz }

    let recipe: Recipe
    let canvas: CGSize
    var world = World()
    private(set) var states: [Int: State] = [:]
    private(set) var time = 0.0
    private(set) var isWon = false
    /// Where the win comes from: what the rule that gave it is about.
    private(set) var winner: Int?
    /// What is to be heard and felt, for who shows the level to take.
    var effects: [Effect] = []
    private var lastEffects: [Effect: Double] = [:]

    private var events: [(kind: When.Kind, thing: Int?)] = []
    private var was: [Bool], clocks: [Double]
    /// Whether the trigger alone was so, for what is to be done otherwise; how many times each rule was due.
    private var wasBare: [Bool], counts: [Int]
    private var later: [(at: Double, steps: [Step])] = []
    /// When the level opened, or was last started over.
    private var began: Double?
    /// Sent elsewhere all at once: no finger holds them any more.
    var dropped: Set<Int> = []
    private var crossing: Set<Int> = []
    private var lastFinger: CGPoint?, pulled = CGVector.zero
    /// How high and how low each count went during this tick and the one before: a bar that is full for an instant
    /// was full, even if another rule empties it at once.
    private var reached: [Int: ClosedRange<Double>] = [:], reaching: [Int: ClosedRange<Double>] = [:]

    init(_ recipe: Recipe, canvas: CGSize) {
        self.recipe = recipe
        self.canvas = canvas
        was = recipe.rules.map { _ in false }
        clocks = recipe.rules.map { _ in 0 }
        wasBare = was
        counts = recipe.rules.map { _ in 0 }
        layOut()
    }

    /// How long after it began a mood no longer changes what it looks like, in seconds.
    static let settled = 10.0

    private func layOut() {
        states = Dictionary(uniqueKeysWithValues: recipe.things.map {
            ($0.id, State(x: Double($0.x), y: Double($0.y), value: Double($0.value), words: $0.words, tint: $0.tint, isHidden: $0.isHidden,
                             turn: Double($0.turn), w: Double($0.w), h: Double($0.h), mood: $0.mood, moodSince: time - Machine.settled))
        })
        for thing in recipe.things where thing.roam == .round { shift(thing.id, 0, -thing.reach(on: (canvas.width, canvas.height))) }
    }

    /// Something happened; the rules hear of it at the next tick.
    func post(_ kind: When.Kind, _ thing: Int? = nil) { if events.count < 50 { events.append((kind, thing)) } }

    /// A finger went over it, perhaps between two ticks.
    func crossed(_ id: Int) { crossing.insert(id) }

    func move(_ id: Int, to point: CGPoint) {
        states[id]?.x = (Double(point.x / canvas.width) * 1000).clamped(0, 1000)
        states[id]?.y = (Double(point.y / canvas.height) * 1000).clamped(0, 1000)
    }

    func frame(_ id: Int) -> CGRect {
        guard let state = states[id] else { return .null }
        return CGRect(x: state.x / 1000 * canvas.width - state.w / 2, y: state.y / 1000 * canvas.height - state.h / 2, width: state.w, height: state.h)
    }

    func tick(_ dt: Double) {
        guard !isWon else { return }
        time += dt
        let heard = events, isStarting = began == nil
        if isStarting { began = time - dt }
        events = []
        let due = later.filter { $0.at <= time }
        later.removeAll { $0.at <= time }
        // How far the finger went since the last tick, as long as it is the same one
        pulled = lastFinger.flatMap { last in world.finger.map { CGVector(dx: $0.x - last.x, dy: $0.y - last.y) } } ?? .zero
        lastFinger = world.finger
        defer { glide(dt); world.turned = 0 }
        for one in due { run(one.steps, 1) }
        for thing in recipe.things where thing.roam != .no && !(thing.loose != .no && world.held.contains(thing.id)) { roam(thing, dt) }
        // What just happened is weighed against how things were: a rule must not open the way to the next one, or a
        // button could never switch something on, then off
        let allowed = recipe.rules.map { $0.when.kind.isState || allows($0) }
        for (index, rule) in recipe.rules.enumerated() where !isWon {
            let when = rule.when
            defer { if isWon && winner == nil { winner = when.other ?? when.thing } }
            if when.kind.isState {
                // Once both the thing and its conditions are so, whichever came last
                let now = rule.goesOn ? holds(when) : (holds(when) || passed(when)) && allows(rule), before = was[index]
                was[index] = now
                if now && rule.goesOn {
                    let steps = allows(rule) ? rule.then : rule.orElse
                    if !steps.isEmpty { clocks[index] += dt; run(steps, dt, isBeat: beats(index)) }
                } else if now && !before {
                    fire(index)
                }
                if !rule.orElse.isEmpty && !rule.goesOn {
                    let bare = holds(when) || passed(when), isNew = bare && !wasBare[index]
                    wasBare[index] = bare
                    if isNew && !now { run(rule.orElse, 1) }
                }
            } else if when.kind == .every {
                clocks[index] += dt
                // Never more than once per tick, however short it is
                if clocks[index] >= max(0.1, Double(when.amount) / 10) { clocks[index] = 0; fire(index, allowed[index]) }
            } else if when.kind == .start {
                if isStarting { fire(index, allowed[index]) }
            } else {
                // Touching elsewhere is touching the screen, but not that thing
                for event in heard where when.kind == .elsewhere ? event.kind == .tap && event.thing != when.thing : event.kind == when.kind && (when.thing == nil || event.thing == when.thing) { fire(index, allowed[index]) }
            }
        }
        crossing = []
        reached = reaching
        reaching = [:]
    }

    private func forget(_ id: Int?) {
        guard let id, let value = states[id]?.value else { return }
        reached[id] = nil
        reaching[id] = value...value
    }

    private func passed(_ when: When) -> Bool {
        guard let id = when.thing else { return false }
        return [reached[id], reaching[id]].compactMap { $0 }.contains { range in
            when.kind == .atLeast ? range.upperBound >= Double(when.amount) - 0.001 : when.kind == .atMost && range.lowerBound <= Double(when.amount) + 0.001
        }
    }

    /// What goes on and on is only heard, or thrown about, from time to time.
    private func beats(_ index: Int) -> Bool {
        guard clocks[index] >= 0.3 else { return false }
        clocks[index] = 0
        return true
    }

    private func fire(_ index: Int, _ isAllowed: Bool = true) {
        let rule = recipe.rules[index]
        guard !isWon else { return }
        guard isAllowed else { run(rule.orElse, 1); return }
        if rule.isLucky {
            guard Int.random(in: 1...rule.nth) == 1 else { return }
        } else {
            counts[index] += 1
            guard counts[index] % rule.nth == 0, !rule.isSingle || counts[index] == rule.nth else { return }
        }
        // One step may wait for the one before
        var at = rule.wait, group: [Step] = []
        func send() {
            guard !group.isEmpty else { return }
            if at > 0 { if later.count < 200 { later.append((time + at, group)) } } else { run(group, 1) }
            group = []
        }
        for step in rule.then {
            if step.after > 0 { send(); at += Double(step.after) / 10 }
            group.append(step)
        }
        send()
    }

    private func allows(_ rule: Rule) -> Bool { rule.ifs.allSatisfy { holds($0.when) != $0.isNot } }

    private func holds(_ when: When) -> Bool {
        let up = world.up, amount = Double(when.amount)
        switch when.kind {
        case .held: return when.thing.map(world.held.contains) ?? false
        case .always: return true
        case .over: return when.thing.map { world.over.contains($0) || crossing.contains($0) } ?? false
        case .finger: return world.finger != nil || !world.held.isEmpty
        case .loudest: return world.isLoudest
        case .more: return value(when.thing).flatMap { one in value(when.other).map { one > $0 + 0.001 } } ?? false
        case .tiltLeft: return up.x > 0.25
        case .tiltRight: return up.x < -0.25
        case .flat: return up.z > 0.97
        case .faceDown: return up.z < -0.85
        case .upright: return up.y > 0.9
        case .onEnd: return abs(up.x) > 0.85
        case .upsideDown: return up.y < -0.7
        case .north: return world.heading.map { min($0, 360 - $0) < 15 } ?? false
        case .plugged: return world.isPlugged
        case .near: return world.isNear
        case .bright: return world.brightness > 0.8
        case .dim: return world.brightness < 0.2
        case .dark: return world.isDark
        case .after: return time - (began ?? 0) >= amount / 10
        case .still: return world.still >= amount / 10
        case .atLeast: return value(when.thing).map { $0 >= amount - 0.001 } ?? false
        case .atMost: return value(when.thing).map { $0 <= amount + 0.001 } ?? false
        case .same: return value(when.thing).flatMap { one in value(when.other).map { abs($0 - one) < 0.5 } } ?? false
        case .visible: return when.thing.flatMap { states[$0] }.map { !$0.isHidden } ?? false
        case .mood: return when.thing.flatMap { states[$0] }.map { $0.mood == when.mood } ?? false
        case .touching:
            guard let one = when.thing, let other = when.other, states[one]?.isHidden == false, states[other]?.isHidden == false else { return false }
            return Machine.meet(outline(one), outline(other))
        default: return false
        }
    }

    /// Its corners as it is turned; those of something round are many.
    private func outline(_ id: Int) -> [CGPoint] {
        guard let state = states[id] else { return [] }
        let box = frame(id), turn = state.turn * .pi / 180
        var corners: [(x: Double, y: Double)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        if recipe.thing(id)?.isSquare == true { corners = (0..<12).map { (cos(Double($0) * .pi / 6), sin(Double($0) * .pi / 6)) } }
        return corners.map { corner in
            let x = corner.x * state.w / 2, y = corner.y * state.h / 2
            return CGPoint(x: Double(box.midX) + x * cos(turn) - y * sin(turn), y: Double(box.midY) + x * sin(turn) + y * cos(turn))
        }
    }

    /// Two outlines without a hollow meet unless a line can be drawn between them, along one of their sides.
    private static func meet(_ a: [CGPoint], _ b: [CGPoint]) -> Bool {
        for shape in [a, b] {
            for (index, p) in shape.enumerated() {
                let next = shape[(index + 1) % shape.count], x = next.y - p.y, y = p.x - next.x
                let one = a.map { $0.x * x + $0.y * y }, other = b.map { $0.x * x + $0.y * y }
                if one.max()! < other.min()! || other.max()! < one.min()! { return false }
            }
        }
        return true
    }

    private func value(_ id: Int?) -> Double? { id.flatMap { states[$0]?.value } }

    /// `share` is how much of the amounts to apply: all of them, or the part of a second that went by.
    private func run(_ steps: [Step], _ share: Double, isBeat: Bool = true) {
        for step in steps where !isWon {
            let amount = Double(step.amount) * share
            switch step.kind {
            case .add: count(step.thing) { $0 + amount }
            case .take: count(step.thing) { $0 - amount }
            // What it was before is forgotten: a count put back to nothing was not "just" full
            case .set: count(step.thing) { _ in Double(step.amount) }; forget(step.thing)
            case .copy: if let other = value(step.other) { count(step.thing) { _ in other }; forget(step.thing) }
            case .measure: measure(step.thing, step.other)
            case .readLight: count(step.thing) { _ in world.brightness * 100 }; forget(step.thing)
            case .readTilt: count(step.thing, upTo: -90...90) { _ in -asin(world.up.x.clamped(-1, 1)) * 180 / .pi }; forget(step.thing)
            case .readNorth: if let heading = world.heading { count(step.thing) { _ in min(heading, 360 - heading) } }; forget(step.thing)
            case .readTurn: count(step.thing) { $0 + world.turned }; forget(step.thing)
            case .readSeconds: count(step.thing) { _ in Double(world.seconds) }; forget(step.thing)
            case .readAway: count(step.thing) { _ in world.away }; forget(step.thing)
            case .random: if isBeat { count(step.thing) { _ in Double(Int.random(in: 1...max(1, step.amount))) } }
            case .left: shift(step.thing, -amount, 0)
            case .right: shift(step.thing, amount, 0)
            case .up: shift(step.thing, 0, -amount)
            case .down: shift(step.thing, 0, amount)
            case .nothing: break
            case .home: if let id = step.thing, let own = recipe.thing(id) { change(id) { $0.x = Double(own.x); $0.y = Double(own.y); $0.vx = 0; $0.vy = 0; $0.goal = nil }; dropped.insert(id) }
            case .goTo: if share == 1, let id = step.thing { dropped.insert(id) }
                if let to = step.other.flatMap({ states[$0] }) { change(step.thing) { $0.x = to.x; $0.y = to.y; $0.vx = 0; $0.vy = 0 } }
            case .stick: stick(step.thing, step.other)
            case .toward: head(step.thing, step.other, amount)
            case .drift: shift(step.thing, pulled.dx * Double(step.amount) / 100, pulled.dy * Double(step.amount) / 100)
            case .lean: lean(step.thing, Double(step.amount))
            // A marble: it gathers speed down the slope, and keeps some at the edges
            case .slide: change(step.thing) { $0.vx -= world.up.x * amount; $0.vy += world.up.y * amount }
            case .turnTo: if let turn = value(step.other) { let own = Double(recipe.thing(step.thing)?.turn ?? 0); change(step.thing) { $0.turn = own + turn } }
            case .toggle: if isBeat { change(step.thing) { $0.isHidden.toggle() } }
            case .follow: if let id = step.thing, let finger = world.finger { move(id, to: finger) }
            // Down the slope, as a marble would
            case .roll: shift(step.thing, -world.up.x * amount, world.up.y * amount)
            case .turn: change(step.thing) { $0.turn = ($0.turn + amount).truncatingRemainder(dividingBy: 360) }
            case .widen: resize(step.thing, amount, 0)
            case .heighten: resize(step.thing, 0, amount)
            case .jump: if isBeat { step.thing.map { _ = dropped.insert($0) }; change(step.thing) { $0.x = .random(in: 120...880); $0.y = .random(in: 150...850) } }
            case .show: change(step.thing) { $0.isHidden = false }
            case .hide: change(step.thing) { $0.isHidden = true }
            case .write: change(step.thing) { $0.words = step.words }
            case .paint: change(step.thing) { $0.tint = step.tint }
            case .mood: if let mood = step.mood { change(step.thing) { if $0.mood != mood { $0.mood = mood; $0.moodSince = time } } }
            case .fail: if isBeat { effect(.fail) }
            case .sound: if isBeat { effect(.sound(step.tune)) }
            case .buzz: if isBeat { effect(.buzz) }
            case .reset: startOver()
            case .win: isWon = true
            }
        }
    }

    /// Asked for by the player, and not by a rule.
    func startAgain() {
        world.held = []
        world.over = []
        world.finger = nil
        events = []
        startOver()
    }

    /// Everything as it was, time included.
    private func startOver() {
        layOut()
        dropped.formUnion(recipe.things.map(\.id))
        later = []
        reached = [:]
        reaching = [:]
        began = nil
        clocks = clocks.map { _ in 0 }
        counts = counts.map { _ in 0 }
        was = recipe.rules.map { !$0.goesOn && holds($0.when) && $0.when.kind != .after }
    }

    /// There and back, or round, every four seconds; what the rules do to it adds up.
    private func roam(_ thing: Thing, _ dt: Double) {
        let along = (time - (began ?? time)) * .pi / 2, step = thing.reach(on: (canvas.width, canvas.height)) * .pi / 2 * dt
        switch thing.roam {
        case .no: break
        case .across: shift(thing.id, cos(along) * step, 0)
        case .upAndDown: shift(thing.id, 0, cos(along) * step)
        // Its place is the middle of the ring: it starts from the top
        case .round: shift(thing.id, cos(along) * step, sin(along) * step)
        }
    }

    private func glide(_ dt: Double) {
        for (id, state) in states where state.vx != 0 || state.vy != 0 {
            shift(id, state.vx * dt, state.vy * dt)
            let box = frame(id)
            change(id) {
                let drag = pow(0.55, dt)
                $0.vx *= drag
                $0.vy *= drag
                if box.minX <= 0 && $0.vx < 0 || box.maxX >= canvas.width && $0.vx > 0 { $0.vx *= -0.45 }
                // Never into the edge, where it would lie half hidden
                if $0.w < canvas.width { $0.x = $0.x.clamped($0.w / 2 / canvas.width * 1000, 1000 - $0.w / 2 / canvas.width * 1000) }
                if $0.h < canvas.height { $0.y = $0.y.clamped($0.h / 2 / canvas.height * 1000, 1000 - $0.h / 2 / canvas.height * 1000) }
                if box.minY <= 0 && $0.vy < 0 || box.maxY >= canvas.height && $0.vy > 0 { $0.vy *= -0.45 }
                if abs($0.vx) + abs($0.vy) < 1 { $0.vx = 0; $0.vy = 0 }
            }
        }
    }

    /// Keeps the gap the two had when the level opened.
    private func stick(_ id: Int?, _ other: Int?) {
        guard let one = recipe.thing(id), let to = recipe.thing(other), let now = states[to.id] else { return }
        change(id) { $0.x = (now.x + Double(one.x - to.x)).clamped(0, 1000); $0.y = (now.y + Double(one.y - to.y)).clamped(0, 1000) }
    }

    /// Straight to another one, or away from it, stopping on it.
    private func head(_ id: Int?, _ other: Int?, _ amount: Double) {
        guard let id, let other, states[id] != nil, states[other] != nil else { return }
        change(id) { $0.goal = other }
        let from = frame(id), to = frame(other), x = Double(to.midX - from.midX), y = Double(to.midY - from.midY), far = hypot(x, y)
        guard far > 0.01 else { return }
        let step = min(amount, far)
        shift(id, x / far * step, y / far * step)
    }

    /// Where it was at first, pushed down the slope by as much as it is steep.
    private func lean(_ id: Int?, _ amount: Double) {
        guard let home = recipe.thing(id) else { return }
        change(id) { $0.x = Double(home.x); $0.y = Double(home.y) }
        shift(id, -world.up.x * amount, (world.up.y - 0.5) * amount)
    }

    private func resize(_ id: Int?, _ w: Double, _ h: Double) {
        guard w < 0 || h < 0 || states.values.reduce(0, { $0 + $1.w * $1.h }) < Double(Recipe.mostRoom) else { return }
        change(id) { $0.w = ($0.w + w).clamped(1, 1000); $0.h = ($0.h + h).clamped(1, 1000) }
    }

    /// Fills a bar up to where something is along it.
    private func measure(_ id: Int?, _ other: Int?) {
        guard let id, let other, let bar = states[id] else { return }
        let from = frame(id), to = frame(other), turn = bar.turn * .pi / 180
        let along = Double(to.midX - from.midX) * cos(turn) + Double(to.midY - from.midY) * sin(turn)
        count(id) { _ in (along / max(1, bar.w) + 0.5) * 100 }
    }

    /// Rules may chase each other: the phone is not to shake at every frame.
    private func effect(_ new: Effect) {
        guard time - (lastEffects[new] ?? -1) > 0.12 else { return }
        lastEffects[new] = time
        effects.append(new)
    }

    private func change(_ id: Int?, _ how: (inout State) -> Void) {
        guard let id, var state = states[id] else { return }
        how(&state)
        states[id] = state
    }

    private func count(_ id: Int?, upTo: ClosedRange<Double> = -9999...9999, _ how: (Double) -> Double) {
        let isBar = recipe.thing(id)?.kind == .bar
        change(id) { $0.value = how($0.value).clamped(isBar ? 0 : upTo.lowerBound, isBar ? 100 : upTo.upperBound) }
        guard let id, let value = states[id]?.value else { return }
        let range = reaching[id] ?? value...value
        reaching[id] = min(range.lowerBound, value)...max(range.upperBound, value)
    }

    /// In points of the canvas.
    private func shift(_ id: Int?, _ x: Double, _ y: Double) {
        change(id) {
            $0.x = ($0.x + x / canvas.width * 1000).clamped(0, 1000)
            $0.y = ($0.y + y / canvas.height * 1000).clamped(0, 1000)
        }
    }
}
