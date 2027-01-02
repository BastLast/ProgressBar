import UIKit

/// The bar is a pipe that fills by itself, and bursts under the pressure: keep a finger on each hole until a clamp holds
/// on it. What gets out makes a puddle, and a duck's day.
///
/// HARDCORE: what was mended works loose behind one's back. It trembles first: a finger tightens it in time.
final class LeakyBar: Level {
    final class Hole {
        let at: Double
        /// To which side it spurts, -1 or 1.
        let way: CGFloat
        var isShut = false, isOpen = false
        /// How long a finger has been on it, and how long it has been leaking, in seconds.
        var held = 0.0, age = 0.0
        /// From 0 to 1, how much the pipe swells there before it bursts, and how loose its clamp is.
        var strain: CGFloat = 0, loose: CGFloat = 0
        /// Seconds since its clamp was closed.
        var mended = 9.0
        init(_ at: Double, way: CGFloat) { self.at = at; self.way = way }
    }

    private struct Drop { var x: CGFloat, y: CGFloat, speedX: CGFloat, speedY: CGFloat; let size: CGFloat }

    /// Half of the pipe, and the floor under it.
    static let pipe: CGFloat = 18, floor: CGFloat = 214
    private static let within: CGFloat = 46, gravity: CGFloat = 900, rise: CGFloat = 350
    /// Seconds the tap takes to open, and when the bolts of a clamp come, in share of the time it takes to hold.
    private static let opening = 0.45
    static let bolts: [Double] = [0.45, 0.72]
    /// Seconds a clamp trembles before it gives, and those it takes to tighten it.
    private static let loosens: CGFloat = 2, tightens: CGFloat = 0.4

    override var fuse: Double { 35 }
    var patch: Double { hard(0.9, 1.1) }

    var life = 0.0
    private(set) var holes: [Hole] = []
    private var drops: [Drop] = []
    private(set) var level = 0.0
    private(set) var finger: CGPoint?
    /// How high the puddle is, from 0 to 1.
    private(set) var puddle: CGFloat = 0.12
    /// The duck: where it is, which way it looks, and how high it jumps.
    private(set) var duck: CGFloat = 0, facing: CGFloat = 1, hop: CGFloat = 0
    private var hopping: CGFloat = 0, looksRight = true
    /// How far the wheel of the tap is turned, in degrees.
    private(set) var wheel: CGFloat = 0
    /// Before another clamp works loose, in the hard version.
    private var untilLoose = -1.0
    private var hasEnded = false

    let water = Shape()
    var pictures: [Picture] = [], swimmer: Picture!, jets: [Picture] = [], clamps: [Picture] = []
    private var spray: Spray!

    /// What asks for a finger now.
    var trouble: Hole? { holes.first { $0.loose > 0 } ?? holes.first { $0.isOpen } }

    override func build() {
        bar.isHidden = true
        bar.sized(barWidth, LeakyBar.pipe * 2)
        // They spurt away from the number, and the last one from the gauge
        holes = hard([35.0, 62, 86], [18, 35, 58, 71, 88]).map { Hole($0, way: (50...75).contains($0) ? 1 : -1) }
        draw()
        spray = Spray(self)
        live(0)
    }

    override func down(_ p: CGPoint) {
        let place = CGPoint(x: p.x - W / 2, y: p.y - barY)
        finger = place
        if hypot(place.x - duck, place.y - (surface - 18)) < 46 {
            if hop == 0 { hopping = 230 }
            Sounds.shared.play(.press, share: 0.6)
        } else if place.y > surface {
            for drop in 0..<8 { drops.append(Drop(x: place.x, y: surface, speedX: (CGFloat(drop) - 3.5) * 34, speedY: -.random(in: 90...220), size: 3)) }
        }
    }

    override func move(_ p: CGPoint) { finger = CGPoint(x: p.x - W / 2, y: p.y - barY) }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    var reach: CGFloat { barWidth / 2 }
    func x(_ hole: Hole) -> CGFloat { (CGFloat(hole.at) / 50 - 1) * reach }
    /// Where the puddle ends and the air begins.
    var surface: CGFloat { LeakyBar.floor - 92 * puddle }
    func isHeld(_ hole: Hole) -> Bool { finger.map { abs($0.x - x(hole)) < LeakyBar.within && abs($0.y) < LeakyBar.within } ?? false }
    /// How strong what gets out is, from 0 to 1.
    private func force(_ hole: Hole) -> CGFloat { CGFloat(min(1, 0.45 + hole.age * 0.5) * (0.97 + 0.03 * sin(life * 40))) }

    /// Where a jet is after so many seconds, from the pipe; and how long it takes to fall into the puddle.
    func jet(_ hole: Hole, _ time: CGFloat) -> CGPoint {
        let force = force(hole)
        return CGPoint(x: x(hole) + hole.way * 128 * force * time, y: -LeakyBar.pipe - LeakyBar.rise * force.squareRoot() * time + LeakyBar.gravity * time * time / 2)
    }

    func falls(_ hole: Hole) -> CGFloat {
        let up = LeakyBar.rise * force(hole).squareRoot()
        return (up + (up * up + 2 * LeakyBar.gravity * (surface + LeakyBar.pipe)).squareRoot()) / LeakyBar.gravity
    }

    private func live(_ dt: Double) {
        life += dt
        let seconds = CGFloat(dt)
        if !isWon { fillUp(dt) }
        for hole in holes {
            hole.mended += dt
            hole.strain = hole.isShut || hole.isOpen ? 0 : CGFloat(((level - hole.at + 14) / 14).clamped(0, 1))
            if !hole.isShut && !hole.isOpen && level >= hole.at { burst(hole) }
            if hole.isOpen { leak(hole, dt) }
        }
        if isHard && !isWon { loosen(dt) }
        let isLeaking = holes.contains { $0.isOpen && !isHeld($0) }
        puddle = (puddle + seconds * (isLeaking ? 0.13 : -0.012)).clamped(0.12, 1)
        swim(dt)
        for index in drops.indices {
            drops[index].speedY += LeakyBar.gravity * seconds
            drops[index].x += drops[index].speedX * seconds
            drops[index].y += drops[index].speedY * seconds
        }
        drops.removeAll { $0.y > surface && $0.speedY > 0 }
        filled = level
        if isWon {
            if !hasEnded { hasEnded = true; hopping = 420 }
            wheel -= 1_100 * seconds
        } else if life < LeakyBar.opening {
            wheel += 500 * seconds
        }
        show()
        spray.show(drops.map { ($0.x, $0.y, $0.size) })
    }

    /// Up to where it bursts next; and down again, to a hole that is open lower.
    private func fillUp(_ dt: Double) {
        if let leak = holes.first(where: \.isOpen) {
            if level > leak.at && !isHeld(leak) { level = max(leak.at, level - 12 * dt) }
        } else if life > LeakyBar.opening {
            level = min(level + 26 * dt, holes.first { !$0.isShut }?.at ?? 100)
        }
    }

    private func burst(_ hole: Hole) {
        hole.isOpen = true
        hole.age = 0
        hole.held = 0
        Sounds.shared.play(.knock, share: 0.5)
        tap(.medium)
        for _ in 0..<12 { drops.append(Drop(x: x(hole), y: -LeakyBar.pipe, speedX: .random(in: -160...160), speedY: -.random(in: 120...340), size: 3.5)) }
    }

    private func leak(_ hole: Hole, _ dt: Double) {
        guard isHeld(hole) else {
            hole.age += dt
            // Let go too soon, the clamp falls off
            hole.held = max(0, hole.held - 6 * dt)
            if .random(in: 0...1) < dt * 26 {
                drops.append(Drop(x: jet(hole, falls(hole)).x + .random(in: -6...6), y: surface - 2, speedX: .random(in: -70...70), speedY: -.random(in: 60...170), size: 3))
            }
            return
        }
        let before = hole.held / patch
        hole.held += dt
        let now = hole.held / patch
        // Flattened by the finger, it squirts on both sides, less and less
        if .random(in: 0...1) < dt * 70 * (1.1 - now) {
            let side: CGFloat = Bool.random() ? 1 : -1
            drops.append(Drop(x: x(hole) + side * 24, y: .random(in: -9...9), speedX: side * .random(in: 190...420) * CGFloat(1.1 - now * 0.7), speedY: -.random(in: 0...150), size: 3.2))
        }
        for stage in LeakyBar.bolts where before < stage && now >= stage { Sounds.shared.play(.click, share: 0.7); tap() }
        guard now >= 1 else { return }
        hole.isOpen = false
        hole.isShut = true
        hole.held = 0
        hole.mended = 0
        Sounds.shared.play(.knock, share: 0.5)
        tap(.heavy)
        if isHard && holes.filter(\.isShut).count > 1 { untilLoose = 0.8 }
    }

    /// One of those that were mended, but the last one.
    private func loosen(_ dt: Double) {
        if untilLoose > 0 {
            untilLoose -= dt
            if untilLoose <= 0 { holes.filter { $0.isShut && $0.mended > 1 }.randomElement()?.loose = 0.01 }
        }
        for hole in holes where hole.loose > 0 {
            hole.loose += isHeld(hole) ? -CGFloat(dt) / LeakyBar.tightens : CGFloat(dt) / LeakyBar.loosens
            if hole.loose >= 1 {
                hole.loose = 0
                hole.isShut = false
                burst(hole)
            } else if hole.loose <= 0 {
                hole.loose = 0
                hole.mended = 0
                Sounds.shared.play(.click, share: 0.8)
                tap()
            }
        }
    }

    /// Away from what falls on its head, but never far: it wants to see.
    private func swim(_ dt: Double) {
        let leak = holes.first(where: \.isOpen)
        var goal = duck + 26 * CGFloat(sin(life * 0.5))
        if let leak { goal = isHeld(leak) ? x(leak) : jet(leak, falls(leak)).x - leak.way * 92 }
        goal = goal.clamped(30 - reach, reach - 30)
        let speed = ((goal - duck) * 2.4).clamped(-170, 170)
        duck += speed * CGFloat(dt)
        // Once there, it looks at the leak
        if abs(speed) > 30 { looksRight = speed > 0 } else if let leak, abs(x(leak) - duck) > 20 { looksRight = x(leak) > duck }
        facing = facing.towards(looksRight ? 1 : -1, 9, dt)
        hop = max(0, hop + hopping * CGFloat(dt))
        hopping = hop > 0 ? hopping - 800 * CGFloat(dt) : 0
    }
}
