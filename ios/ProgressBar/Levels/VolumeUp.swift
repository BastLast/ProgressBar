import AVFoundation
import UIKit

/// Turn the volume up, with the buttons on the side of the phone. At its highest the phone no longer says that
/// they are pressed: getting there is enough. The bar is the dial of an old radio, whose knob turns by itself but not
/// under the finger; a note would like to get out of it.
///
/// In the hard version an arrow comes up where the cassette is: up or down, and not in a while.
final class VolumeUp: Level {
    /// The volume is on its way to its highest: only the end is heard, and not that loud.
    override func loudness(of sound: Sounds.Name) -> Float { sound == .win ? 0.25 : 0 }

    private struct Speaker { let x: CGFloat, cone: UIView, cap: UIView; var pushed: CGFloat = 0 }

    private static let cone: CGFloat = 62, knobUp: CGFloat = 54
    private var scene: Scenery!, knob: UIView!
    private var speakers: [Speaker] = [], rings: [(view: Shape, x: CGFloat, turn: CGFloat)] = [], notes: [Shape] = [], marks: [Shape] = [], reels: [UIView] = []
    /// From 0 to 1, how loud it plays; and where the music is.
    private var loud: CGFloat = 0, beat: CGFloat = 0, spread: CGFloat = 0, reel: CGFloat = 0, age: CGFloat = 0, forced: CGFloat = 0
    override var fuse: Double { 30 }
    /// In the hard version: whether the arrow goes up, how many were followed, and for how long this one has waited.
    private(set) var isUp = true
    private var followed = 0, waited = 0.0, level = Double(AVAudioSession.sharedInstance().outputVolume)
    private static let moves = 7, patience = 2.5
    private var arrow: UIView!
    /// When the volume last moved: a button held down repeats, and only counts once.
    private var stepped = -1.0
    private var low: CGFloat { scene.low - 14 }
    private var middle: CGFloat { (low + 18) / 2 }
    private var apart: CGFloat { scene.reach * 0.62 }

    override func build() {
        scene = Scenery(self)
        for side in [-1, 1] as [CGFloat] {
            // Behind the radio, farther and farther as it is turned up
            for ring in 0..<4 { rings.append((scene.disc(0, 0, 100, stroke: paint.ink, width: 3), side * apart, CGFloat(ring) / 4)) }
        }
        for _ in 0..<6 { notes.append(drawNote()) }
        drawBody()
        for side in [-1, 1] as [CGFloat] { speakers.append(drawSpeaker(side * apart)) }
        drawCassette()
        drawKnob()
        if isHard { drawArrow(); ask() }
        game.sensors.onVolume = { [unowned self] step, highest in
            if self.isHard { self.follow(step); return }
            self.filled = step > 0 && highest ? 100 : self.filled + Double(step) * 15
        }
        game.sensors.watchVolume(true)
        live(0)
    }

    private func drawNote() -> Shape {
        scene.piece(fill: paint.fill) { path in
            path.addEllipse(CGRect(x: -8, y: -5.5, width: 15, height: 11))
            path.append(UIBezierPath(rect: CGRect(x: 3.5, y: -34, width: 3.5, height: 34)))
            path.move(to: CGPoint(x: 3.5, y: -34))
            path.addCurve(to: CGPoint(x: 15, y: -9), controlPoint1: CGPoint(x: 8, y: -24), controlPoint2: CGPoint(x: 20, y: -22))
            path.addCurve(to: CGPoint(x: 3.5, y: -21), controlPoint1: CGPoint(x: 14, y: -17), controlPoint2: CGPoint(x: 8, y: -19))
            path.close()
        }
    }

    private func drawBody() {
        let far = scene.reach, colour = scene.shade(0.2)
        // The handle, around the number
        scene.box(-132, scene.top + 14, 132, 40, round: 26, stroke: colour, width: 13)
        scene.line(far * 0.7, -30, far * 0.8, -68, scene.shade(0.4), 4)
        scene.disc(far * 0.8, -68, 5, paint.fill)
        scene.box(-far - 24, -30, far + 24, low, round: 26, colour)
        // The glass of the dial
        scene.box(-far - 8, -15, far + 8, 15, round: 15, paint.ground)
    }

    private func drawSpeaker(_ x: CGFloat) -> Speaker {
        let box = scene.group(x, middle), size = VolumeUp.cone
        box.disc(0, 0, size + 15, scene.shade(0.38))
        box.disc(0, 0, size + 9, paint.ground)
        for turn in [45, 135, 225, 315] as [CGFloat] { box.disc((size + 24) * cos(turn * .pi / 180), (size + 24) * sin(turn * .pi / 180), 3.5, paint.ground) }
        let cone = box.group()
        cone.disc(0, 0, size, paint.fill)
        cone.disc(0, 0, size * 0.72, stroke: paint.onFill.withAlphaComponent(0.3), width: 3)
        let cap = cone.group()
        cap.disc(0, 0, size * 0.36, paint.onFill)
        cap.arc(size * 0.24, from: 190, over: 70, paint.fill, 3)
        return Speaker(x: x, cone: cone, cap: cap)
    }

    private func drawCassette() {
        let box = scene.group(0, 64)
        box.box(-86, -34, 86, 34, round: 10, paint.ground)
        box.box(-68, -24, 68, 24, round: 6, scene.shade(0.38))
        box.box(-50, -13, 50, 13, round: 13, paint.ground)
        for side in [-34, 34] as [CGFloat] {
            let reel = box.group(side, 0)
            reel.disc(0, 0, 9, paint.ink)
            for tooth in [0, 120, 240] as [CGFloat] {
                let turn = tooth * .pi / 180
                reel.line(9 * sin(turn), -9 * cos(turn), 5 * sin(turn), -5 * cos(turn), paint.ground, 3)
            }
            reels.append(reel)
        }
        box.line(-16, 7, 16, 7, scene.shade(0.38), 3)
    }

    /// Turned by the volume alone: forced, it only trembles.
    private func drawKnob() {
        let box = scene.group(0, low - VolumeUp.knobUp)
        for mark in 0...10 {
            let turn = (135 + 27 * CGFloat(mark)) * .pi / 180
            marks.append(box.disc(36 * cos(turn), 36 * sin(turn), 3, scene.shade(0.45)))
        }
        knob = box.group()
        knob.disc(0, 0, 26, scene.shade(0.8))
        knob.line(0, -20, 0, -9, paint.ground, 5)
    }

    private func drawArrow() {
        let box = scene.group(0, 64)
        box.box(-86, -34, 86, 34, round: 10, paint.ground)
        arrow = box.group()
        arrow.line(0, 20, 0, -18, paint.fill, 8)
        arrow.line(0, -18, -16, -3, paint.fill, 8)
        arrow.line(0, -18, 16, -3, paint.fill, 8)
    }

    /// Never where the phone has nothing more to tell: it says nothing at either end of its range.
    private func ask() {
        isUp = level > 0.8 ? false : level < 0.2 ? true : .random()
        waited = 0
        arrow.transform = .init(rotationAngle: isUp ? 0 : .pi)
        arrow.superview?.hop()
    }

    private func follow(_ step: Int) {
        level += Double(step) / 16
        defer { stepped = time }
        guard time - stepped > 0.3 else { return }
        guard (step > 0) == isUp else { fall(); return }
        followed += 1
        filled = Double(followed) * 100 / Double(VolumeUp.moves)
        if followed < VolumeUp.moves { ask() }
    }

    override func down(_ p: CGPoint) {
        let at = scene.toStage(p)
        for index in speakers.indices where hypot(at.x - speakers[index].x, at.y - middle) < VolumeUp.cone + 20 { speakers[index].pushed = 1 }
        if hypot(at.x, at.y - low + VolumeUp.knobUp) < 44 { forced = 1 }
    }

    override func tick(_ dt: Double) {
        live(CGFloat(dt))
        // The first one has all its time
        guard isHard && followed > 0 && followed < VolumeUp.moves else { return }
        waited += dt
        arrow.alpha = CGFloat(1 - 0.75 * waited / VolumeUp.patience)
        if waited > VolumeUp.patience { fall() }
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        loud = loud.towards(CGFloat(filled) / 100, 9, dt)
        // Hardly heard: the phone itself is being turned up
        if Int(beat + dt * 2) != Int(beat) { Sounds.shared.play(.drum, share: Float(0.12 + 0.2 * loud), degree: Int(beat) % 4 == 3 ? 4 : 0) }
        beat += dt * 2
        spread += dt * (0.35 + 0.35 * loud)
        reel += dt * (50 + 130 * loud) * .pi / 180
        forced *= exp(-5 * dt)
        for ring in rings {
            let gone = (spread + ring.turn).truncatingRemainder(dividingBy: 1), size = (VolumeUp.cone + 24 + gone * (70 + 190 * loud)) / 100
            ring.view.at(ring.x, middle).transform = CGAffineTransform(scaleX: size, y: size)
            ring.view.shape.lineWidth = (3 + 2 * loud) / size
            ring.view.alpha = sin(gone * .pi) * (0.1 + 0.5 * loud)
        }
        // At first a single one, that falls back in
        for (index, note) in notes.enumerated() {
            let index = CGFloat(index), seen = (loud * 7 - index + 1).clamped(0, 1), life = (age * 0.42 + index / 6).truncatingRemainder(dividingBy: 1)
            let hop = -sin(life * .pi) * 46, up = hop + (-life * 120 - hop) * loud, side: CGFloat = Int(index) % 2 == 0 ? -1 : 1
            note.at(side * apart + sin(life * 5 + index) * 14 + sin(index * 2.4) * 30, -16 + up)
            note.transform = CGAffineTransform(rotationAngle: sin(life * 6 + index) * 0.24).scaledBy(x: 1.15, y: 1.15)
            note.alpha = seen * (1 - loud * life)
        }
        let kick = exp(-4.5 * beat.truncatingRemainder(dividingBy: 1)) * (0.02 + 0.13 * loud)
        for index in speakers.indices {
            speakers[index].pushed *= exp(-5 * dt)
            let pushed = speakers[index].pushed, size = 1 + kick - sin(pushed * 14) * pushed * 0.12
            speakers[index].cone.transform = CGAffineTransform(scaleX: size, y: size)
            speakers[index].cap.transform = CGAffineTransform(scaleX: 1 + kick, y: 1 + kick)
        }
        reels.forEach { $0.transform = CGAffineTransform(rotationAngle: reel) }
        for (mark, light) in marks.enumerated() { light.shape.fillColor = (CGFloat(mark) <= loud * 10 + 0.05 ? paint.fill : scene.shade(0.45)).cgColor }
        knob.transform = CGAffineTransform(rotationAngle: (-135 + 270 * loud + sin(forced * 20) * forced * 16) * .pi / 180)
    }

    override func closed() {
        super.closed()
        game.sensors.onVolume = nil
        game.sensors.watchVolume(false)
    }

    /// The phone stops telling once the game has been left.
    override func woke(after nap: TimeInterval) { game.sensors.watchVolume(true) }
}
