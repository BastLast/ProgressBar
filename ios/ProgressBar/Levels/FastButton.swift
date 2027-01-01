import UIKit

/// Press fast: the bar leaks. It is a rubber tube with a hole, and the button is the handle of the pump that blows it up.
///
/// HARDCORE: twice as fast, and a press is worth less.
final class FastButton: Level {
    /// Where the handle is when it is up, how far it goes down, and where the barrel starts.
    private static let handle: CGFloat = 72, stroke: CGFloat = 20, barrel: CGFloat = 132
    private lazy var gain = hard(9.0, 7.0)
    private lazy var leak = hard(12.5, 25.0)
    override var fuse: Double { 20 }
    private lazy var button = key("+", "key") { [unowned self] in self.press() }
    private var tube: Picture!, pump: Picture!
    /// How far down the handle is, and where each stroke of air is in the pipe.
    private var push: CGFloat = 0, strokes = [CGFloat](repeating: -1, count: 6), last = 0
    private var beat: CGFloat = 0, full: CGFloat = 0, age: CGFloat = 0
    private var handle: CGFloat { FastButton.handle + push * FastButton.stroke }

    override func build() {
        let reach = barWidth / 2
        pump = Picture(self, CGRect(x: -reach - 50, y: -6, width: reach + 120, height: 204), behind: true) { [unowned self] in
            let crayon = Crayon(on: $0, time: self.age)
            crayon.pump(reach, FastButton.barrel, self.handle, self.strokes)
            crayon.gasp(FastButton.barrel - 10, self.push)
        }
        tube = Picture(self, CGRect(x: -reach - 26, y: -28, width: barWidth + 110, height: 56), behind: true) { [unowned self] in
            Crayon(on: $0, time: self.age).rubber(reach, self.full, self.beat, self.isWon)
        }
        add(button, W / 2, barY + FastButton.handle)
    }

    private func press() {
        filled += gain
        push = 1
        last = (last + 1) % strokes.count
        strokes[last] = 0
    }

    override func tick(_ dt: Double) {
        filled -= dt * leak
        live(CGFloat(dt))
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        push = push.towards(button.isHighlighted ? 0.8 : 0, button.isHighlighted ? 30 : 11, dt)
        beat = max(0, beat - dt * 6)
        full = full.towards(CGFloat(filled) / 100, 12, dt)
        for one in strokes.indices where strokes[one] >= 0 {
            strokes[one] += dt * 3.2
            if strokes[one] >= 1 { strokes[one] = -1; beat = 1 }
        }
        button.center.y = barY + handle
        tube.redraw()
        pump.redraw()
    }
}
