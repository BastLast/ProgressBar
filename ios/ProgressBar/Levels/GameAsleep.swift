import UIKit

/// Let the game sleep: the bar only fills while nobody is looking at it. It is the quilt of someone in bed, who nods
/// off but keeps an eye on the player. Turning the lamp off is not enough: the screen is still lit.
///
/// HARDCORE: ten seconds of sleep, no more and no less: the alarm clock asks for them, and tells how many there were.
final class GameAsleep: Level {
    override var whenLeft: WhenLeft { .waits }
    private static let nap = 5.0
    /// What a nap of ten seconds may last in the HARDCORE mode, counted in one's head: unlocking the phone, which takes a
    /// few seconds, is part of it. And how long it lasted, once it has.
    private static let tenOrSo = 8...17
    private var timer: Picture?, lasted: Int?
    override var fuse: Double { 60 }
    /// From the place of a bar, down to the middle of the quilt, the head, the lamp and the floor.
    private static let quilt: CGFloat = 128, head: CGFloat = 72, lamp: CGFloat = 84, floor: CGFloat = 200
    private static let nodding = 6.5, startled = 1.1, believing = 2.2

    private var lampPicture: Picture!, sleeper: Picture!, bedding: Picture!
    private var life = 0.0
    private var isLampOn = true
    private var light: CGFloat = 1
    /// Seconds left asleep, or wide awake once touched; and since it last caught itself nodding off.
    private var asleep = 0.0, startled = 0.0, nodding = 0.0
    /// How open each eye is, from 0 to 1: the one that watches, and the other.
    private var watching: CGFloat = 1, other: CGFloat = 0
    /// Where it looks, from -1 to 1 both ways.
    private var gaze = CGPoint.zero, finger: CGPoint?

    private var reach: CGFloat { barWidth / 2 }
    private var table: CGFloat { 44 - reach }
    private var head: CGFloat { 190 - reach }
    private var start: CGFloat { 232 - reach }
    private var end: CGFloat { reach - 62 }

    override func build() {
        bar.isHidden = true
        bar.center.y = barY + GameAsleep.quilt
        lampPicture = Picture(self, CGRect(x: table - 72, y: -34, width: 144, height: 240)) { [unowned self] in self.lamp($0) }
        _ = Picture(self, CGRect(x: 110 - reach, y: 10, width: barWidth - 110, height: 200)) { [unowned self] in self.bed($0) }
        sleeper = Picture(self, CGRect(x: head - 66, y: -40, width: 220, height: 180)) { [unowned self] in self.sleeper($0); self.snore($0) }
        bedding = Picture(self, CGRect(x: start - 20, y: 56, width: end - start + 44, height: 116)) { [unowned self] in self.quilt($0) }
        if isHard { timer = Picture(self, CGRect(x: reach * 0.52 - 46, y: -42, width: 92, height: 98)) { [unowned self] in Crayon(on: $0, time: CGFloat(self.life)).tenSeconds(self.reach * 0.52, 8, CGFloat(self.lasted ?? -1)) } }
        // The phone may have closed the game while it was asleep
        if let since = progress.asleepSince { after(0.4) { [unowned self] in self.woke(after: Date().timeIntervalSince(since)) } }
    }

    override func slept() { if lasted == nil { progress.asleepSince = Date() } }

    override func woke(after nap: TimeInterval) {
        guard lasted == nil else { return }
        progress.asleepSince = nil
        // Found as it was while nobody looked
        asleep = 1
        watching = 0
        other = 0
        if isHard {
            let whole = Int(min(nap, 99))
            let isRight = GameAsleep.tenOrSo.contains(whole)
            lasted = isRight ? 10 : whole
            timer?.redraw()
            if isRight { filled = 100; return }
            // The time to read how long it was
            filled = Double(min(whole, 9)) * 10
            after(1.5) { [weak self] in self?.fall() }
        } else {
            filled = nap / GameAsleep.nap * 100
        }
        bedding.redraw()
        sleeper.redraw()
    }

    override func down(_ p: CGPoint) {
        finger = p
        let x = p.x - W / 2, y = p.y - barY
        if hypot(x - table, y - GameAsleep.lamp) < 64 {
            isLampOn.toggle()
            Sounds.shared.play(.press)
            tap()
            // For an instant it believes in the night
            asleep = isLampOn ? 0 : GameAsleep.believing
            if isLampOn { startled = 0.5 }
        } else if y > 20 {
            asleep = 0
            startled = GameAsleep.startled
        }
    }

    override func move(_ p: CGPoint) { finger = p }
    override func up(_ p: CGPoint) { finger = nil }

    override func tick(_ dt: Double) { live(dt) }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        let before = light
        light = light.towards(isLampOn ? 1 : 0, 14, dt)
        asleep = max(0, asleep - dt)
        startled = max(0, startled - dt)
        nodding = asleep > 0 || startled > 0 ? 0 : (nodding + dt).truncatingRemainder(dividingBy: GameAsleep.nodding)
        // Heavier and heavier, then it remembers that it is being looked at
        let lid = CGFloat((1 - nodding / (GameAsleep.nodding - 1.1)).clamped(0, 1) * (0.94 + 0.06 * sin(nodding * 5)))
        let isCaught = startled > 0 || nodding > GameAsleep.nodding - 0.9 || nodding < 0.5
        let goal = asleep > 0 || isWon ? 0 : isCaught ? 1 : lid
        watching = watching.towards(goal, goal > watching ? 16 : 7, dt)
        other = other.towards(startled > 0 && !isWon ? 1 : 0, 14, dt)
        let target = finger.map { CGPoint(x: ($0.x - W / 2 - head) / 200, y: ($0.y - barY - GameAsleep.head) / 120) } ?? CGPoint(x: 0.1, y: -0.1)
        gaze = CGPoint(x: gaze.x.towards(target.x.clamped(-1, 1), 12, dt), y: gaze.y.towards(target.y.clamped(-1, 1), 12, dt))
        if abs(light - before) > 0.001 { lampPicture.redraw() }
        sleeper.redraw()
        bedding.redraw()
        timer?.redraw()
    }

    private var breath: CGFloat { CGFloat(sin(life * 2 * .pi / 3.6)) }

    private func lamp(_ on: Picture) {
        on.at(table, 0) {
            let wood = on.shade(0.3), metal = on.shade(0.6)
            if light > 0.02 {
                let glow = paint.fill.withAlphaComponent(0.13 * light)
                on.fill(.through(-24, 44, 24, 44, 62, -30, -62, -30), glow)
                on.fill(.through(-34, 82, 34, 82, 64, 118, -64, 118), glow)
            }
            // The night table, with its drawer
            on.box(-44, 118, 44, 126, 4, wood)
            on.box(-36, 130, 36, 168, 4, wood)
            on.circle(0, 149, 3.5, paint.ground)
            on.stroke(-30, 166, -30, GameAsleep.floor - 3, wood, 6)
            on.stroke(30, 166, 30, GameAsleep.floor - 3, wood, 6)
            on.stroke(0, 84, 0, 112, metal, 5)
            on.stroke(-13, 114, 13, 114, metal, 6)
            on.part(.through(-22, 46, 22, 46, 34, 82, -34, 82), light > 0.5 ? paint.fill : on.shade(0.4))
        }
    }

    private func bed(_ on: Picture) {
        let wood = on.shade(0.3), left = 118 - reach, right = reach - 8
        on.box(left, 20, left + 16, GameAsleep.floor, 8, wood)
        on.box(right - 16, 74, right, GameAsleep.floor, 8, wood)
        on.box(left + 8, 158, right - 8, 178, 0, wood)
        on.box(left + 20, 134, right - 20, 155, 8, on.shade(0.6))
    }

    private func sleeper(_ on: Picture) {
        on.at(head, 0) {
            on.part(.from(-48, 130) {
                $0.bend(-64, 94, -30, 92)
                $0.bend(10, 84, 40, 94)
                $0.bend(64, 102, 54, 130)
                $0.close()
            }, on.shade(0.75))
        }
        let jump = startled > 0 ? 9 * CGFloat(exp(-5 * (GameAsleep.startled - startled))) : 0
        on.at(head, GameAsleep.head + 30, turn: -10 + breath * 1.2) {
            on.at(0, -30 - jump) {
                on.circle(0, 0, 41, paint.ground)
                on.circle(0, 0, 37, paint.ink)
                eye(on, -13, other)
                eye(on, 15, watching)
                let mouth = 3 + 2.5 * (1 - watching) + max(0, breath) * 1.5
                on.oval(1 - mouth, 19 - mouth * 0.7, 1 + mouth, 19 + mouth * 0.7, paint.ground)
                cap(on, jump)
            }
        }
    }

    /// Its lid comes down over it, and leaves a line once shut.
    private func eye(_ on: Picture, _ x: CGFloat, _ open: CGFloat) {
        guard open >= 0.12 else {
            on.stroke(.from(x - 8, 3) { $0.bend(x, 9, x + 8, 3) }, paint.ground, 3.2)
            return
        }
        let top = -7 + 14 * (1 - open)
        on.clip(.box(x - 12, top, x + 12, 16, 0)) {
            on.circle(x, 3, 9.5, paint.ground)
            on.circle(x + gaze.x * 3.5, 3 + gaze.y * 3.5, 3.6, paint.ink)
        }
        on.stroke(x - 9, top, x + 9, top, paint.ground, 3.2)
    }

    private func cap(_ on: Picture, _ jump: CGFloat) {
        on.at(0, -jump * 1.4) {
            let sway = breath * 4
            on.part(.from(-34, -16) {
                $0.bend(-30, -50, 6, -56)
                $0.bend(44, -66, 62 + sway, -34)
                $0.bend(42, -44, 33, -18)
                $0.close()
            }, paint.fill)
            on.stroke(-35, -16, 35, -18, paint.ground, 19)
            on.stroke(-35, -16, 35, -18, on.shade(0.75), 12)
            on.circle(63 + sway, -28, 13, paint.ground)
            on.circle(63 + sway, -28, 9, on.shade(0.75))
        }
    }

    /// The bar: it goes up and down with the breath, over a belly and two feet.
    private func quilt(_ on: Picture) {
        let wide = end - start, swell = breath * 5 * (startled > 0 ? 0.2 : 1)
        feet(on)
        let outline = UIBezierPath.from(start, 152) {
            $0.to(start, 108)
            $0.curve(start + wide * 0.10, 84 - swell, start + wide * 0.26, 78 - swell, start + wide * 0.42, 96 - swell * 0.5)
            $0.curve(start + wide * 0.60, 112, start + wide * 0.78, 106, end - 20, 98)
            $0.bend(end, 98, end + 2, 118)
            $0.to(end + 2, 152)
            $0.bend(end - 2, 162, end - 12, 162)
            $0.to(start + 10, 162)
            $0.bend(start, 162, start, 152)
            $0.close()
        }
        on.part(outline, paint.track, round: 0, gap: 5)
        on.clip(outline) {
            if filled > 0 { on.box(start, 40, start + (wide + 2) * CGFloat(filled) / 100, 170, 0, paint.fill) }
            let seam = paint.ground.withAlphaComponent(0.55)
            for column in 1...10 {
                let x = start + wide * CGFloat(column) / 10
                on.stroke(.from(x, 60) { $0.bend(x + 5, 120, x - 2, 170) }, seam, 2.4)
            }
            on.stroke(.from(start, 134 - swell * 0.3) { $0.bend(start + wide * 0.3, 120 - swell, end, 134) }, seam, 2.4)
        }
        // The sheet, turned down over it
        on.part(.from(start - 8, 100) {
            $0.bend(start + 10, 92 - swell * 0.6, start + 22, 90 - swell * 0.8)
            $0.to(start + 20, 160)
            $0.bend(start + 4, 166, start - 8, 158)
            $0.close()
        }, paint.ink, round: 4, gap: 3)
    }

    private func feet(_ on: Picture) {
        for foot in 0...1 {
            let turn = CGFloat(sin(life * 2.2 + Double(foot) * 1.9)) * 7 + CGFloat(foot) * 8
            on.at(end - 26 + CGFloat(foot) * 20, 120, turn: turn) {
                on.part(.from(-9, 0) {
                    $0.curve(-13, -28, -10, -50, 2, -50)
                    $0.curve(13, -50, 12, -24, 11, 0)
                    $0.close()
                }, foot == 0 ? on.shade(0.75) : paint.ink)
            }
        }
    }

    /// As soon as its eye shuts.
    private func snore(_ on: Picture) {
        let deep = 1 - watching / 0.45
        guard deep > 0 else { return }
        for letter in 0..<3 {
            let gone = CGFloat((life / 2.1 + Double(letter) / 3).truncatingRemainder(dividingBy: 1))
            let seen = min(1, gone * 5) * (1 - gone) * min(1, deep * 2), size = 20 + 20 * gone
            let writing = NSAttributedString(string: "z", attributes: [.font: Fonts.heavy(size), .foregroundColor: paint.fill.withAlphaComponent(seen)])
            writing.draw(at: CGPoint(x: head + 74 + gone * 46 + sin(gone * 7) * 6 - size * 0.3, y: 52 - gone * 74 - size * 0.95))
        }
    }
}
