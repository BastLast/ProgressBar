import UIKit

/// The bar follows the seconds of the clock: press when the minute strikes. A little man walks along with them to the
/// bell of the clock tower, gets there just in time and lifts his mallet: it is for the player to have him strike. Too
/// early, his own blow knocks him over, and he sees stars for a moment.
///
/// HARDCORE: it strikes every twenty seconds, but fog hides the clock for the last ones: they are to be counted. Too early
/// or too late is a fall.
final class MinuteStrike: Level {
    /// From the place of a bar, down to the one he walks on, his feet, and the parts of the tower.
    private static let ground: CGFloat = 158, feet: CGFloat = 149, panel: CGFloat = 40, dial: CGFloat = -24, button: CGFloat = 26
    /// Seconds the mallet takes to come down.
    private static let swing = 0.1
    /// Seconds he sees stars: less than the bell leaves to ring it, so that one blow too early never costs a minute.
    private static let dizzy = 2.5

    private let clock = Text("", .monospacedDigitSystemFont(ofSize: 26, weight: .heavy), .white)
    private let format = DateFormatter()
    /// Read here so that a test may choose the time.
    var now: () -> Date = Date.init

    private var tower: Picture!, hands: Picture!, bellPicture: Picture!, man: Picture!
    private var life = 0.0, shown = -1
    /// Where the man is, which way he looks, and how far he has walked.
    private var x: CGFloat?, face: CGFloat = 1, walked: CGFloat = 0
    /// From 0 on the shoulder to 1 above the head; seconds since it came down, if it did, and on what.
    private var lift: CGFloat = 0, struck: Double?, isRung = false
    /// Seconds he is still dizzy, where that blow sent him, and how far he lies, from 0 to 1.
    private var stars = 0.0, sent: CGFloat = 0, fallen: CGFloat = 0
    private var button: UIView!
    /// The second of each twenty from which the fog hides everything, and how far it is over the tower, in the HARDCORE mode.
    private static let hiddenFrom = 11
    private var fog: CGFloat = 0, fogPicture: Picture?
    private var period: Int { hard(60, 20) }
    override var hasFuse: Bool { false }
    /// Whether the clock was seen for long enough to count from it, and then hidden.
    private var isCounting = false, wasFoggy = false

    private var reach: CGFloat { barWidth / 2 }
    private var towerX: CGFloat { reach - 70 }
    private var bell: CGFloat { towerX - 112 }

    override func build() {
        bar.center.y = barY + MinuteStrike.ground
        bellPicture = Picture(self, CGRect(x: bell - 150, y: -60, width: 250, height: 200)) { [unowned self] in self.bell($0) }
        tower = Picture(self, CGRect(x: towerX - 74, y: -144, width: 148, height: 294)) { [unowned self] in self.tower($0) }
        hands = Picture(self, CGRect(x: towerX - 34, y: MinuteStrike.dial - 34, width: 68, height: 68)) { [unowned self] in self.dial($0) }
        man = Picture(self, CGRect(x: -104, y: 10, width: 208, height: 142)) { [unowned self] in self.man($0) }
        format.setLocalizedDateFormatFromTemplate("jmmss")
        clock.textColor = paint.ink
        clock.set(format.string(from: now()))
        clock.fit()
        clock.sized(clock.bounds.width + 20, clock.bounds.height)
        add(clock, W / 2 + towerX, barY + MinuteStrike.panel).transform = CGAffineTransform(scaleX: min(1, 118 / clock.bounds.width), y: min(1, 118 / clock.bounds.width))
        button = add(key("+", "key") { [unowned self] in self.press() }, W / 2, barY + MinuteStrike.button)
        if isHard { fogPicture = Picture(self, CGRect(x: bell - 110, y: -barY, width: W / 2 - bell + 110, height: barY + 190)) { [unowned self] in Crayon(on: $0, time: CGFloat(self.life)).fog(self.bell - 40, self.towerX + 74, self.fog) } }
        live(0)
    }

    private func press() {
        guard stars == 0 else { return }
        struck = 0
        isRung = strikes
        if strikes {
            // Out of the fog, he is there
            if isHard { x = bell - 54 }
            filled = 100
            return
        }
        if isHard { fall(); return }
        stars = MinuteStrike.dizzy
        sent = max(16 - reach, (x ?? 0) - 60)
        shake()
    }

    private var second: Int { Int(now().timeIntervalSince1970) % hard(60, 20) }
    /// One second more than what the clock shows, and one less: who misses it waits for a whole minute.
    private var strikes: Bool { second <= 1 || second >= hard(59, 19) }
    /// Whether the fog is there, which lifts once it is too late.
    private var isFoggy: Bool { isHard && !isWon && (second <= 1 || second >= MinuteStrike.hiddenFrom) }

    /// The fog lifts on a bell nobody rang: that is a fall, for who had the time to count.
    private func watchTheBell() {
        guard isHard, !isEnded else { return }
        if isFoggy { wasFoggy = true; return }
        if wasFoggy && isCounting { fall() }
        wasFoggy = false
        if second <= MinuteStrike.hiddenFrom - 3 { isCounting = true }
    }

    override func tick(_ dt: Double) {
        clock.set(format.string(from: now()))
        watchTheBell()
        bar.set(isFoggy ? Double(MinuteStrike.hiddenFrom) / Double(period) * 100 : strikes ? 100 : Double(second) / Double(period) * 100)
        live(dt)
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { live(dt) }
    }

    private func live(_ dt: Double) {
        life += dt
        let isFoggy = isFoggy
        // Its first wisps come before it
        fog = fog.towards(isFoggy ? 1 : isHard && second >= MinuteStrike.hiddenFrom - 2 && !isWon ? 0.25 : 0, isWon ? 12 : 3, dt)
        clock.alpha = fog > 0.6 ? 0 : 1
        fogPicture?.isHidden = fog < 0.01
        if fog >= 0.01 { fogPicture?.redraw() }
        let now = isFoggy ? MinuteStrike.hiddenFrom : second, ready = bell - 54
        stars = max(0, stars - dt)
        button.alpha = stars > 0 ? 0.35 : 1
        fallen = fallen.towards(stars > 0.5 ? 1 : 0, 12, dt)
        // He gets there when it is time, and not before
        let goal = stars > 0 ? sent : strikes && !isFoggy ? ready : 16 - reach + (ready + reach - 16) * CGFloat(now) / CGFloat(period - 1)
        let before = x ?? goal
        // A step each second, and running when he has to start again
        let isLate = stars == 0 && goal < before - 30
        let at = isLate ? max(goal, before - 620 * CGFloat(dt)) : before.towards(goal, 7, dt)
        x = at
        walked += abs(at - before)
        face = face.towards(isLate ? -1 : 1, 16, dt)
        lift = lift.towards(stars > 0 ? 0 : strikes && !isFoggy ? 1 : (CGFloat(now - period + 6) / 5).clamped(0, 0.9), 6, dt)
        struck = struck.map { $0 + dt }.flatMap { $0 < 0.9 || isWon ? $0 : nil }
        man.center.x = W / 2 + at
        man.transform = CGAffineTransform(scaleX: abs(face) < 0.25 ? 0.25 : face, y: 1)
        man.redraw()
        bellPicture.redraw()
        if shown != now { shown = now; hands.redraw() }
    }

    private func tower(_ on: Picture) {
        on.at(towerX, 0) {
            let stone = on.shade(0.3), feet = MinuteStrike.feet, panel = MinuteStrike.panel
            on.part(.through(-58, 58, 58, 58, 64, feet, -64, feet), stone)
            on.part(.through(-66, 18, 66, 18, 66, 62, -66, 62), stone)
            on.part(.through(-52, -62, 52, -62, 52, 14, -52, 14), stone)
            on.part(.through(-62, -66, 62, -66, 0, -112), paint.fill)
            on.stroke(0, -114, 0, -130, on.shade(0.6), 3.5)
            on.circle(0, -133, 5, on.shade(0.6))
            on.box(-60, panel - 15, 60, panel + 15, 5, paint.ground)
            // Its door
            on.fill(.from(-15, feet) {
                $0.to(-15, 104)
                $0.curve(-15, 84, 15, 84, 15, 104)
                $0.to(15, feet)
                $0.close()
            }, paint.ground)
        }
    }

    private func dial(_ on: Picture) {
        on.at(towerX, MinuteStrike.dial) {
            on.circle(0, 0, 33, paint.ground)
            on.circle(0, 0, 29, paint.ink)
            for hour in 0..<12 {
                let at = CGFloat(hour) * .pi / 6
                on.stroke(25 * sin(at), 25 * cos(at), 22 * sin(at), 22 * cos(at), paint.ground, hour % 3 == 0 ? 3.4 : 1.8)
            }
            let date = now(), time = (Int(date.timeIntervalSince1970) + TimeZone.current.secondsFromGMT(for: date)) % 43_200
            hand(on, CGFloat(time) / 43_200, 13, 4.4, paint.ground)
            hand(on, CGFloat(time / 60 % 60) / 60, 20, 3.4, paint.ground)
            hand(on, CGFloat(time % 60) / 60, 23, 2.4, paint.fill == paint.ink ? on.shade(0.45) : paint.fill)
            on.circle(0, 0, 3.4, paint.ground)
        }
    }

    private func hand(_ on: Picture, _ turn: CGFloat, _ long: CGFloat, _ width: CGFloat, _ color: UIColor) {
        on.at(0, 0, turn: turn * 360) { on.stroke(0, 0, 0, -long, color, width) }
    }

    /// It hangs from the tower, and quivers when it is time.
    private func bell(_ on: Picture) {
        on.stroke(towerX - 60, 46, bell, 46, on.shade(0.3), 7)
        on.stroke(towerX - 60, 76, towerX - 84, 48, on.shade(0.3), 5)
        let since = (isRung ? struck : nil).map { $0 - MinuteStrike.swing }
        var turn = sin(life * 1.4)
        if let since, since > 0 { turn = 16 * sin(since * 24) } else if strikes { turn = 2.5 * sin(life * 46) }
        on.at(bell, 46, turn: CGFloat(turn)) {
            on.circle(0, 56, 6.5, on.shade(0.6))
            on.part(.from(-27, 51) {
                $0.bend(-17, 43, -16, 26)
                $0.curve(-15, 4, 15, 4, 16, 26)
                $0.bend(17, 43, 27, 51)
                $0.close()
            }, paint.fill, round: 5)
        }
        guard let since, since > 0 else { return }
        for ring in 0...2 {
            let far = CGFloat(since) * 260 - CGFloat(ring) * 22
            if far > 0 && far < 110 { on.circle(bell, 80, 30 + far, paint.fill.withAlphaComponent(1 - far / 110), line: 5) }
        }
    }

    private func man(_ on: Picture) {
        if fallen > 0.5 {
            for index in 0..<3 {
                let turn = CGFloat(life) * 5 + CGFloat(index) * 2 * .pi / 3
                on.circle(-56 + 24 * cos(turn), MinuteStrike.feet - 34 + 7 * sin(turn), 3.5, paint.fill)
            }
        }
        on.at(0, MinuteStrike.feet - 8 * fallen, turn: -82 * fallen) {
            let stride = sin(walked * 0.3) * 8, hop = abs(sin(walked * 0.3)) * 2, legs = on.shade(0.6)
            // How far down the mallet is: on the bell, or through the air and on with it
            let since = struck ?? 0, swing = MinuteStrike.swing
            let blow = struck == nil ? 0 : since < swing ? CGFloat(since / swing) : isRung ? 1 : max(0, 1 - CGFloat(since - swing) * 2.4)
            for side in [-1, 1] as [CGFloat] {
                let foot = side * (4 + stride)
                on.stroke(side * 4, -20, foot, -3, legs, 7)
                on.stroke(foot, -3, foot + 5, -3, legs, 6)
            }
            on.at(0, -hop) {
                let trembling = lift > 0.85 && struck == nil ? CGFloat(sin(life * 30)) * 2 : 0
                let arm = (-52 + 40 * lift) * (1 - blow) + 66 * blow + trembling
                on.part(.through(-9, -42, 9, -42, 14, -16, -14, -16), paint.fill, round: 5, gap: 3)
                on.circle(0, -53, 15, paint.ground)
                on.circle(0, -53, 12, paint.ink)
                on.circle(6, -54, 2, paint.ground)
                on.stroke(.from(3, -47.5) { $0.bend(6, -46, 9, -48) }, paint.ground, 1.8)
                // His hat jumps when he hits nothing
                let jump = struck != nil && !isRung ? 14 * CGFloat(sin(min(1, since * 2) * .pi)) : 0, hat = on.shade(0.45)
                on.stroke(-13, -61 - jump, 14, -61 - jump, hat, 4.5)
                on.box(-8, -76 - jump, 9, -60 - jump, 3, hat)
                // Lifted behind his head, so as to be seen from in front
                let up = lift * (1 - blow)
                on.at(2 - 16 * up, -36 - 16 * up, turn: arm) {
                    on.stroke(0, 0, 0, -44, paint.ground, 9)
                    on.stroke(0, 0, 0, -44, legs, 4.5)
                    on.part(.through(-10, -52, 10, -52, 10, -40, -10, -40), on.shade(0.75), round: 4, gap: 3)
                    on.circle(0, -8, 4.5, paint.ink)
                }
            }
        }
    }
}
