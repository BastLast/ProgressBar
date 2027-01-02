import Foundation
#if canImport(ProgressBar)
@testable import ProgressBar
#endif

/// One of the hundred levels, made again in the workshop, with the way to win it: what the workshop can make is told
/// by the files of `Remakes`.
struct Remake: Decodable {
    /// same: played as the real one; close: the idea is there, something is lost; none: it cannot be made.
    enum Verdict: String, Decodable { case same, close, none }

    /// What a hand or the phone does, one key at a time.
    struct Move: Decodable {
        /// Lets time pass, in seconds.
        var wait: Double?
        /// A finger down on a thing, and up.
        var hold: Int?, release: Int?
        /// Both.
        var press: Int?
        /// Any event of `When.Kind` that is not about a thing: shake, knock, swipeLeft, volumeUp, tap…
        var event: String?
        /// A thing taken by the finger to a point, in thousandths of the screen, in a third of a second.
        var drag: Int?, to: [Double]?
        /// A finger sliding over the screen through these points, in thousandths; lifted at the end.
        var slide: [[Double]]?
        /// How the phone is from now on.
        var up: [Double]?
        var heading: Double?, brightness: Double?, still: Double?
        var plugged: Bool?, near: Bool?, dark: Bool?, loudest: Bool?
        /// Degrees turned flat, clockwise; the seconds of the clock; how long the player was away, just before `comeBack`.
        var turned: Double?, seconds: Int?, away: Double?
        /// Done that many times in a row.
        var times: Int?
        var then: [Move]?
        /// Moves go on only while this thing is under this value.
        var until: [Double]?
    }

    let id: Int
    let verdict: Verdict
    /// What the real level has and this one does not.
    let lost: String
    let recipe: Recipe?
    let play: [Move]?
    /// What must not win: the obvious wrong way. Doing nothing for ten seconds never may, unless `idle` says so.
    let wrong: [Move]?
    let idle: Bool?

    /// What is amiss, or nothing.
    func problems() -> [String] {
        guard verdict != .none else { return lost.isEmpty ? ["\(id): says nothing of what is missing"] : [] }
        guard let recipe, let play else { return ["\(id): no recipe or no way to play it"] }
        guard recipe.isSound else { return ["\(id): the recipe is not sound"] }
        var found: [String] = []
        for size in [CGSize(width: 760, height: 428), CGSize(width: 867, height: 400), CGSize(width: 760, height: 570)] {
            let hand = Hand(recipe, size)
            hand.play(play)
            if !hand.covered.isEmpty { found.append("\(id): covered when pressed: \(hand.covered.sorted())") }
            if !hand.machine.isWon { found.append("\(id): not won on \(Int(size.width))x\(Int(size.height)), values \(hand.values)") }
            if idle != true {
                let idler = Hand(recipe, size)
                idler.pass(10)
                if idler.machine.isWon { found.append("\(id): won by doing nothing") }
            }
            if let wrong {
                let other = Hand(recipe, size)
                other.play(wrong)
                if other.machine.isWon { found.append("\(id): won the wrong way") }
            }
        }
        return found
    }
}

/// Plays a made level without a screen.
final class Hand {
    let machine: Machine
    private let recipe: Recipe

    init(_ recipe: Recipe, _ size: CGSize) {
        self.recipe = recipe
        machine = Machine(recipe, canvas: size)
        pass(0.4)
    }

    var values: String { machine.states.sorted { $0.key < $1.key }.map { "\($0.key)=\(($0.value.value * 10).rounded() / 10)\($0.value.isHidden ? "h" : "")" }.joined(separator: " ") }

    func pass(_ seconds: Double) {
        for _ in 0..<max(1, Int((seconds * 60).rounded())) where !machine.isWon {
            machine.world.still += 1 / 60
            machine.tick(1 / 60)
        }
    }

    /// The things a finger could not reach by their middle when it was asked to: something lay on them.
    private(set) var covered: Set<Int> = []

    private func down(_ id: Int) {
        let middle = CGPoint(x: machine.frame(id).midX, y: machine.frame(id).midY)
        let top = recipe.things.last { thing in
            let box = machine.frame(thing.id)
            return machine.states[thing.id]?.isHidden == false && box.insetBy(dx: min(0, (box.width - 44) / 2), dy: min(0, (box.height - 44) / 2)).contains(middle)
        }
        if let top, top.id != id { covered.insert(id) }
        // What cannot be seen cannot be touched
        guard machine.states[id]?.isHidden == false else { return }
        touch()
        machine.post(.tap, id)
        machine.world.held.insert(id)
        machine.world.over.insert(id)
        machine.world.finger = CGPoint(x: machine.frame(id).midX, y: machine.frame(id).midY)
        machine.post(.press, id)
    }

    private func up(_ id: Int) {
        guard machine.world.held.remove(id) != nil else { return }
        machine.world.over = []
        machine.world.finger = nil
        machine.post(.release, id)
    }

    private func touch() { machine.world.still = 0 }

    private func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x / 1000 * machine.canvas.width, y: y / 1000 * machine.canvas.height) }

    private func finger(at p: CGPoint) {
        touch()
        machine.world.finger = p
        machine.world.over = Set(recipe.things.map(\.id).filter { id in
            let box = machine.frame(id)
            return machine.states[id]?.isHidden == false && box.insetBy(dx: min(0, (box.width - 44) / 2), dy: min(0, (box.height - 44) / 2)).contains(p)
        })
        for id in machine.world.over { machine.crossed(id) }
    }

    func play(_ moves: [Remake.Move]) { for move in moves where !machine.isWon { play(move) } }

    private func play(_ move: Remake.Move) {
        if let times = move.times, let then = move.then {
            for _ in 0..<times where !machine.isWon {
                if let until = move.until, let value = machine.states[Int(until[0])]?.value, value >= until[1] { break }
                play(then)
            }
            return
        }
        if let id = move.hold { down(id); pass(1 / 60) }
        if let id = move.release { up(id); pass(1 / 60) }
        if let id = move.press { down(id); pass(0.05); up(id); pass(0.05) }
        if let event = move.event.flatMap(When.Kind.init) {
            if event == .tap || event.rawValue.hasPrefix("swipe") { touch() }
            if [.shake, .knock, .drop, .turnLeft, .turnRight].contains(event) { touch() }
            if event.rawValue.hasPrefix("swipe") { machine.post(.tap) }
            machine.post(event)
            pass(1 / 60)
        }
        if let id = move.drag, let to = move.to, let way = recipe.thing(id)?.loose, way != .no {
            let start = machine.frame(id)
            machine.dropped = []
            down(id)
            for step in 1...20 {
                let share = Double(step) / 20, end = point(to[0], to[1])
                let p = CGPoint(x: way == .upAndDown ? start.midX : start.midX + (end.x - start.midX) * share, y: way == .across ? start.midY : start.midY + (end.y - start.midY) * share)
                // Torn from the finger
                if machine.dropped.contains(id) { break }
                machine.move(id, to: p)
                finger(at: p)
                pass(1 / 60)
            }
            up(id)
            pass(1 / 60)
        }
        if let slide = move.slide, let first = slide.first {
            finger(at: point(first[0], first[1]))
            machine.post(.tap)
            pass(1 / 60)
            for (from, to) in zip(slide, slide.dropFirst()) {
                for step in 1...15 {
                    let share = Double(step) / 15
                    finger(at: point(from[0] + (to[0] - from[0]) * share, from[1] + (to[1] - from[1]) * share))
                    pass(1 / 60)
                }
            }
            machine.world.over = []
            machine.world.finger = nil
            pass(1 / 60)
        }
        if let up = move.up { machine.world.up = SIMD3(up[0], up[1], up[2]); touch() }
        if let heading = move.heading { machine.world.heading = heading; touch() }
        if let brightness = move.brightness { machine.world.brightness = brightness }
        if let plugged = move.plugged { machine.world.isPlugged = plugged }
        if let near = move.near { machine.world.isNear = near }
        if let loudest = move.loudest { machine.world.isLoudest = loudest }
        if let seconds = move.seconds { machine.world.seconds = seconds }
        if let away = move.away { machine.world.away = away }
        if let turned = move.turned { for _ in 0..<30 { touch(); machine.world.turned = turned / 30; pass(1 / 60) } }
        if let dark = move.dark { machine.world.isDark = dark }
        if let wait = move.wait { pass(wait) } else { pass(1 / 60) }
    }
}
