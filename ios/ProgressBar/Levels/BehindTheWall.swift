import UIKit

/// Somebody unrolls a carpet, which is the bar, and goes on behind a house: open its door when they get there. They never
/// slow down, and light a lamp at each of the four beats before the house; the four behind it are for the player to
/// count. Opened in time, the door is all that is left standing around them.
///
/// HARDCORE: they never walk twice at the same pace. Opened at the wrong time, the door is a fall.
final class BehindTheWall: Level {
    private enum State { case running, seen, won }

    /// How low the bar is.
    private static let street: CGFloat = 112, beats = 4
    private var picture: Picture!
    private var state = State.running
    /// How much each lamp has just been lit.
    private var lit = [CGFloat](repeating: 0, count: BehindTheWall.beats)
    private var seen: CGFloat = 0, clear: CGFloat = 0, open: CGFloat = 0, age: CGFloat = 0
    private var tolerance = 8.0
    /// In the hard version, in seconds, before or after: as fair at any pace.
    private static let window = 0.25
    /// In hundredths of the bar, each second.
    private lazy var pace = hard(25, Double.random(in: 18...32))
    override var fuse: Double { 30 }
    /// Where the bar has got to; past 100, it is late.
    private(set) var reached = 0.0

    override func build() {
        bar.center.y = barY + BehindTheWall.street
        let street = BehindTheWall.street
        picture = Picture(self, CGRect(x: -W / 2, y: street - 156, width: W, height: H - barY - street + 156)) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        // The instant that counts is when the finger lands, not when it leaves: what is left to the key is VoiceOver
        let door = key("+", "key") { [unowned self] in self.press() }
        door.removeTarget(nil, action: nil, for: .touchUpInside)
        door.addTarget(self, action: #selector(press), for: .touchDown)
        add(door, W / 2, barY + street + 78)
    }

    override func tick(_ dt: Double) {
        if state == .running { run(dt) }
        if !isEnded { live(CGFloat(dt)) }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func run(_ dt: Double) {
        let steps = Double(BehindTheWall.beats * 2), before = Int(reached * steps / 100)
        reached += dt * pace
        bar.set(min(100, reached))
        let beat = Int(reached * steps / 100)
        if beat > before && beat <= BehindTheWall.beats {
            lit[beat - 1] = 1
            tap()
            Sounds.shared.play(.step, share: 0.4)
        }
        if reached >= 125 { miss() }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        seen += dt
        for lamp in lit.indices { lit[lamp] = max(0, lit[lamp] - dt * 1.6) }
        clear = clear.towards(state == .seen ? 1 : 0, 14, dt)
        open = open.towards(state == .running ? 0 : 1, 20, dt)
        picture.redraw()
    }

    @objc private func press() {
        guard state == .running else { return }
        if abs(reached - 100) <= hard(tolerance, pace * BehindTheWall.window) { tumble() } else if isHard { state = .seen; fall() } else { miss() }
    }

    /// The house falls around the door.
    private func tumble() {
        state = .won
        seen = 0
        reached = 100
        bar.set(100)
        tap(.medium)
        after(0.25) { [unowned self] in self.tap(.heavy) }
        after(0.7) { [unowned self] in self.filled = 100 }
    }

    /// Nobody there yet, or somebody who has run into the end of the house, which is seen through.
    private func miss() {
        tolerance = 12
        state = .seen
        seen = 0
        shake()
        after(1.4) { [unowned self] in
            self.state = .running
            self.reached = 0
            self.bar.set(0)
        }
    }

    private func paint(_ crayon: Crayon) {
        let reach = barWidth / 2, floor = BehindTheWall.street - 8, way = CGFloat(reached / 100), beats = CGFloat(BehindTheWall.beats)
        for (lamp, light) in lit.enumerated() {
            let place = CGFloat(lamp + 1)
            crayon.streetLamp(-reach + reach * place / beats - (place == beats ? 14 : 0), floor, light, way * 2 * beats >= place)
        }
        let isOut = state == .won
        func man() { crayon.carpetMan(-reach + 2 * reach * min(way, 1), floor, 1 - min(way, 1), way * 110, state == .seen && way > 1.1 ? 1 : 0, isOut ? min(1, seen * 5) : 0) }
        man()
        crayon.facade(reach + 14, floor, clear, open, isOut ? seen - 0.18 : 0, way > 0.5 && state == .running ? 1.3 : 0, lit.count, reach / beats, reach / beats)
        // In the doorway, and then in the middle of nothing
        if isOut { man() }
    }
}
