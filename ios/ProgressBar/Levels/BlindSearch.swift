import simd
import UIKit

/// Two treasures lie under the sand, one after the other, and a metal detector follows the finger: the closer it is, the
/// faster it beats. Stay on each, and it is dug up; stay elsewhere, and only rubbish is.
///
/// HARDCORE: there are four, and a mole carries each of them away, slowly, as long as it is looked for.
final class BlindSearch: Level {
    override var isStepFelt: Bool { false }
    override var fuse: Double { 60 }
    private static let fleeing: CGFloat = 22, rubbish = 1.3

    private lazy var stage = Scenery(self)
    private lazy var desert = Desert(stage, paint, hasMoles: isHard)
    private lazy var share = hard(50.0, 25.0)
    /// Where the button hides, which the tests have to know.
    private(set) var spot = CGPoint.zero
    private var finger: CGPoint?, since = 0.0, hold = 0.0, found: CGPoint?, leaving = 0.0
    /// In the HARDCORE mode, where the mole goes, in radians.
    private var way = CGFloat.random(in: 0...6.28)
    /// How long the finger has not moved, and from where.
    private var still = 0.0, stillAt = CGPoint.zero
    private var area: CGRect { CGRect(x: 80, y: barY + 66, width: W - 160, height: H - barY - 126) }

    override func build() {
        hide()
        _ = desert
        lay(0)
        for at in [0.7, 0.95] { after(at) { [unowned self] in self.beat(2.6) } }
    }

    private func hide() {
        let before = spot
        repeat {
            spot = CGPoint(x: .random(in: area.minX...area.maxX), y: .random(in: area.minY...area.maxY))
        } while before != .zero && abs(spot.x - before.x) < 220
        hold = 0
    }

    override func down(_ p: CGPoint) { finger = p; since = 9 }
    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) {
        defer { lay(dt) }
        guard found == nil else { return }
        if isHard { flee(CGFloat(dt)) }
        let far = finger.map { Double($0.distance(to: spot)) } ?? 1000
        if far < 48 { hold += dt } else { hold = max(0, hold - dt * 3) }
        if hold > 0.8 { find(); return }
        since += dt
        guard let finger else { still = 0; return }
        wait(finger, far, dt)
        guard since > (far / 420).clamped(0.07, 0.8) else { return }
        since = 0
        tap()
        beat(2.6)
        desert.wave(stage.toStage(finger), far)
    }

    /// Slowly, and it turns back at the edges.
    private func flee(_ dt: CGFloat) {
        way += .random(in: -1.5...1.5) * dt
        spot = CGPoint(x: spot.x + cos(way) * BlindSearch.fleeing * dt, y: spot.y + sin(way) * BlindSearch.fleeing * dt)
        if spot.x < area.minX || spot.x > area.maxX { way = .pi - way }
        if spot.y < area.minY || spot.y > area.maxY { way = -way }
        spot = CGPoint(x: spot.x.clamped(area.minX, area.maxX), y: spot.y.clamped(area.minY, area.maxY))
    }

    /// Once, for who waits at the wrong place.
    private func wait(_ finger: CGPoint, _ far: Double, _ dt: Double) {
        if finger.distance(to: stillAt) < 9 { still += dt } else { still = 0; stillAt = finger }
        guard still >= BlindSearch.rubbish, still - dt < BlindSearch.rubbish, far > 68, finger.y > barY + 30 else { return }
        desert.rubbish(stage.toStage(finger))
        Sounds.shared.play(.knock, share: 0.5)
    }

    private func beat(_ height: CGFloat) {
        let beat = CAKeyframeAnimation(keyPath: "transform.scale.y")
        beat.values = [1, height, 1]
        beat.duration = 0.16
        bar.layer.add(beat, forKey: "beat")
        desert.beat()
    }

    private func find() {
        found = spot
        leaving = 0
        tap(.heavy)
        after(0.5) { [unowned self] in
            self.filled += self.share
            if !self.isWon {
                self.found = nil
                self.leaving = 0
                self.desert.next()
                self.hide()
            }
        }
    }

    private func lay(_ dt: Double) {
        if found != nil { leaving = min(1, leaving + dt / 0.55) }
        desert.live(CGFloat(dt), CGFloat(time), finger.map(stage.toStage))
        desert.dig(at: stage.toStage(found ?? spot), found != nil ? 1 : CGFloat(hold / 0.8), leaving: CGFloat(leaving), isFound: found != nil)
    }
}
