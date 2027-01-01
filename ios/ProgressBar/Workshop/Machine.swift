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
    }

    /// How the phone is, as long as it is so.
    struct World {
        var held: Set<Int> = []
        var up = SIMD3<Double>(0, 0.5, 0.87)
        var heading: Double?
        var isPlugged = false, isNear = false, isDark = false
        var brightness = 0.5
        /// Since the last touch or movement, in seconds.
        var still = 0.0
    }

    enum Effect: Equatable { case fail, sound, buzz }

    let recipe: Recipe
    let canvas: CGSize
    var world = World()
    private(set) var states: [Int: State] = [:]
    private(set) var time = 0.0
    private(set) var isWon = false
    /// What is to be heard and felt, for who shows the level to take.
    var effects: [Effect] = []

    private var events: [(kind: When.Kind, thing: Int?)] = []
    private var was: [Bool], clocks: [Double]
    private var later: [(at: Double, steps: [Step])] = []
    private var hasStarted = false
    /// How high and how low each count went during this tick and the one before: a bar that is full for an instant
    /// was full, even if another rule empties it at once.
    private var reached: [Int: ClosedRange<Double>] = [:], reaching: [Int: ClosedRange<Double>] = [:]
    private let sizes: [Int: CGSize]

    init(_ recipe: Recipe, canvas: CGSize) {
        self.recipe = recipe
        self.canvas = canvas
        was = recipe.rules.map { _ in false }
        clocks = recipe.rules.map { _ in 0 }
        sizes = Dictionary(uniqueKeysWithValues: recipe.things.map { ($0.id, CGSize(width: $0.w, height: $0.h)) })
        layOut()
    }

    private func layOut() {
        states = Dictionary(uniqueKeysWithValues: recipe.things.map {
            ($0.id, State(x: Double($0.x), y: Double($0.y), value: Double($0.value), words: $0.words, tint: $0.tint, isHidden: $0.isHidden))
        })
    }

    /// Something happened; the rules hear of it at the next tick.
    func post(_ kind: When.Kind, _ thing: Int? = nil) { if events.count < 50 { events.append((kind, thing)) } }

    func move(_ id: Int, to point: CGPoint) {
        states[id]?.x = (Double(point.x / canvas.width) * 1000).clamped(0, 1000)
        states[id]?.y = (Double(point.y / canvas.height) * 1000).clamped(0, 1000)
    }

    func frame(_ id: Int) -> CGRect {
        guard let state = states[id], let size = sizes[id] else { return .null }
        return CGRect(x: state.x / 1000 * canvas.width - size.width / 2, y: state.y / 1000 * canvas.height - size.height / 2, width: size.width, height: size.height)
    }

    func tick(_ dt: Double) {
        guard !isWon else { return }
        time += dt
        let heard = events
        events = []
        let due = later.filter { $0.at <= time }
        later.removeAll { $0.at <= time }
        for one in due { run(one.steps, 1) }
        for (index, rule) in recipe.rules.enumerated() where !isWon {
            let when = rule.when
            if when.kind.isState {
                let now = rule.goesOn ? holds(when) : holds(when) || passed(when), before = was[index]
                was[index] = now
                if now && rule.goesOn {
                    if allows(rule) { clocks[index] += dt; run(rule.then, dt, isBeat: beats(index)) }
                } else if now && !before {
                    fire(rule)
                }
            } else if when.kind == .every {
                clocks[index] += dt
                // Never more than once per tick, however short it is
                if clocks[index] >= max(0.1, Double(when.amount) / 10) { clocks[index] = 0; fire(rule) }
            } else if when.kind == .start {
                if !hasStarted { fire(rule) }
            } else {
                for event in heard where event.kind == when.kind && (when.thing == nil || event.thing == when.thing) { fire(rule) }
            }
        }
        hasStarted = true
        reached = reaching
        reaching = [:]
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

    private func fire(_ rule: Rule) {
        guard !isWon, allows(rule) else { return }
        if rule.wait > 0 {
            if later.count < 200 { later.append((time + rule.wait, rule.then)) }
        } else {
            run(rule.then, 1)
        }
    }

    private func allows(_ rule: Rule) -> Bool { rule.ifs.allSatisfy { holds($0.when) != $0.isNot } }

    private func holds(_ when: When) -> Bool {
        let up = world.up, amount = Double(when.amount)
        switch when.kind {
        case .held: return when.thing.map(world.held.contains) ?? false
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
        case .after: return time >= amount / 10
        case .still: return world.still >= amount / 10
        case .atLeast: return value(when.thing).map { $0 >= amount - 0.001 } ?? false
        case .atMost: return value(when.thing).map { $0 <= amount + 0.001 } ?? false
        case .visible: return when.thing.flatMap { states[$0] }.map { !$0.isHidden } ?? false
        case .touching:
            guard let one = when.thing, let other = when.other, states[one]?.isHidden == false, states[other]?.isHidden == false else { return false }
            return frame(one).intersects(frame(other))
        default: return false
        }
    }

    private func value(_ id: Int?) -> Double? { id.flatMap { states[$0]?.value } }

    /// `share` is how much of the amounts to apply: all of them, or the part of a second that went by.
    private func run(_ steps: [Step], _ share: Double, isBeat: Bool = true) {
        for step in steps where !isWon {
            let amount = Double(step.amount) * share
            switch step.kind {
            case .add: count(step.thing) { $0 + amount }
            case .take: count(step.thing) { $0 - amount }
            case .set: count(step.thing) { _ in Double(step.amount) }
            case .left: shift(step.thing, -amount, 0)
            case .right: shift(step.thing, amount, 0)
            case .up: shift(step.thing, 0, -amount)
            case .down: shift(step.thing, 0, amount)
            case .goTo: if let to = step.other.flatMap({ states[$0] }) { change(step.thing) { $0.x = to.x; $0.y = to.y } }
            case .jump: if isBeat { change(step.thing) { $0.x = .random(in: 120...880); $0.y = .random(in: 150...850) } }
            case .show: change(step.thing) { $0.isHidden = false }
            case .hide: change(step.thing) { $0.isHidden = true }
            case .write: change(step.thing) { $0.words = step.words }
            case .paint: change(step.thing) { $0.tint = step.tint }
            case .fail: if isBeat { effects.append(.fail) }
            case .sound: if isBeat { effects.append(.sound) }
            case .buzz: if isBeat { effects.append(.buzz) }
            case .reset: layOut(); later = []
            case .win: isWon = true
            }
        }
    }

    private func change(_ id: Int?, _ how: (inout State) -> Void) {
        guard let id, var state = states[id] else { return }
        how(&state)
        states[id] = state
    }

    private func count(_ id: Int?, _ how: (Double) -> Double) {
        let isBar = recipe.thing(id)?.kind == .bar
        change(id) { $0.value = how($0.value).clamped(isBar ? 0 : -9999, isBar ? 100 : 9999) }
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
