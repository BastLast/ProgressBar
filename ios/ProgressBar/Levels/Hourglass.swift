import UIKit

/// The bar is half full: the other half is sand, down below, where somebody is at the beach. Turn the phone upside down,
/// and wait.
///
/// HARDCORE: that somebody gets stuck in the neck, twice. The sand pushes, the glass cracks: the phone is to be put
/// upright again for an instant, for them to fall out. See Plug.
final class Hourglass: Level {
    private var sand = 0.0, flow = false, isUpright = true, isTurned = false
    /// Where a finger turned the glass to, and how much of that is still there once let go.
    private var angle: CGFloat = 0, settle = 0.0
    /// Which end of the screen the sand lies towards: 0 for the bottom, 1 for the top.
    private var side: CGFloat = 0
    private let glass = Grip()
    private var picture: Picture!
    private lazy var desert = Desert(self)
    private(set) lazy var plug = Plug()
    override var usesMotion: Bool { true }

    override func build() {
        filled = 50
        desert.build()
        glass.sized(190, 200).named("glass")
        picture = Picture(self, CGRect(x: -112, y: -112, width: 224, height: 224)) { [unowned self] in self.draw($0) }
        picture.center = CGPoint(x: 95, y: 100)
        glass.addSubview(picture)
        add(glass, W / 2, (barY + 8 + H) / 2)
        // Turned with a finger, it comes back upright: this is not how it is done
        glass.onMove = { [unowned self] _, finger in
            self.angle = ((finger.x - self.W / 2) / 90).clamped(-2.4, 2.4)
            self.settle = 0
        }
        glass.onEnd = { [unowned self] _, _, _ in
            self.settle = 1
        }
    }

    override func moved(_ motion: Motion, _ dt: Double) {
        flow = motion.held.y < -0.5
        isUpright = motion.held.y > 0.3
        // Where the window turned with the tablet, the hourglass has to be turned over by hand
        isTurned = flow && motion.up.y > 0
    }

    private var isStuck: Bool { isHard && plug.isStuck }

    override func tick(_ dt: Double) {
        if isHard { watch(dt) }
        if isFallen { return }
        if flow && !isStuck { sand = min(1, sand + dt / 4) } else if isHard && isUpright { sand = max(0, sand - dt / 10) }
        side = (side + CGFloat(flow ? dt : -dt) * 4).clamped(0, 1)
        settle = max(0, settle - dt * 2)
        picture.transform = .init(rotationAngle: turn + (isTurned ? .pi : 0))
        desert.live(time)
        picture.redraw()
        filled = 50 + sand * 50
    }

    private var turn: CGFloat { glass.isHeld ? angle : angle * CGFloat(settle * settle * cos((1 - settle) * 9)) }

    private func watch(_ dt: Double) {
        let before = plug.isStuck
        plug.step(dt, gone: sand, isOver: flow, isUpright: isUpright)
        if before != plug.isStuck { tap(.heavy); Sounds.shared.play(.click) } else if plug.isBroken { fall() }
    }

    // MARK: How it is drawn

    private static let tall: CGFloat = 84, wide: CGFloat = 74, fullest: CGFloat = 0.42
    private static let shape = UIBezierPath.told("M -72 -84 L 72 -84 C 72 -34 6 -28 6 0 C 6 28 72 34 72 84 L -72 84 C -72 34 -6 28 -6 0 C -6 -28 -72 -34 -72 -84 Z")
    private static let shine = UIBezierPath.told("M -58 -70 C -57 -56 -50 -46 -40 -38 M -55 68 C -54 58 -50 52 -46 47")

    private func draw(_ art: Picture) {
        let tall = Hourglass.tall, gone = CGFloat(sand)
        frame(art)
        art.fill(Hourglass.shape, paint.ground)
        art.clip(Hourglass.shape) {
            self.heap(art, 1, (1 - gone) * Hourglass.fullest, self.side)
            self.heap(art, -1, gone * Hourglass.fullest, 1 - self.side)
            if self.flow && !self.isStuck && gone < 1 { art.stroke(0, 6, 0, -tall, self.paint.fill, 4) }
            self.bather(art)
        }
        if isHard { plug.cracks(art) }
        art.stroke(Hourglass.shape, paint.ink, 4.5)
        art.stroke(Hourglass.shine, paint.ink.withAlphaComponent(0.5), 4)
    }

    /// Two boards and two posts of turned wood.
    private func frame(_ art: Picture) {
        let wood = art.shade(0.42)
        for side in [-1, 1] as [CGFloat] {
            art.stroke(side * 84, -80, side * 84, 80, wood, 7)
            for knob in [-52, 0, 52] as [CGFloat] { art.circle(side * 84, knob, 7, wood) }
            art.box(-100, side * 91 - 8, 100, side * 91 + 8, 7, paint.ground)
            art.box(-98, side * 91 - 6, 98, side * 91 + 6, 6, art.shade(0.55))
        }
    }

    /// The sand of one bulb lies against its far end, or against the neck once upside down.
    private func heap(_ art: Picture, _ way: CGFloat, _ amount: CGFloat, _ onTheNeck: CGFloat) {
        guard amount > 0.005 else { return }
        let from = (1 - amount).squareRoot() * (1 - onTheNeck), to = 1 + (amount.squareRoot() - 1) * onTheNeck
        let a = way * Hourglass.tall * from, b = way * Hourglass.tall * to
        art.box(-Hourglass.wide, min(a, b), Hourglass.wide, max(a, b), 0, paint.fill)
    }

    /// The one at the beach keeps to the top of the sand, whichever way that is.
    private func bather(_ art: Picture) {
        let left = (1 - CGFloat(sand)) * Hourglass.fullest, rest = (1 - left).squareRoot() * Hourglass.tall, over = left.squareRoot() * Hourglass.tall, t = CGFloat(time)
        if isStuck { art.at(0, 8, turn: 180) { Bather.stuck(art, t) }; return }
        if side < 0.5 {
            art.at(0, rest + (Hourglass.tall * 0.2 - rest) * side, turn: -turn * 90 / .pi, scale: CGSize(width: 1.25, height: 1.25)) { Bather.resting(art, t, upset: min(1, abs(turn) * 1.4)) }
        } else {
            art.at(sin(t * 3) * 4, over * (side * 2 - 1) + 4, turn: 180 + sin(t * 3) * 6) { Bather.floating(art, t) }
        }
    }
}
