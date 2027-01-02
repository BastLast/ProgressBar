import UIKit

/// For once, plus takes away: only the minus, dealt to one side or the other after each press, fills the bar.
/// It is the road of a mule, which does the contrary of what it is told; a farmer shows it what the keys say.
///
/// HARDCORE: the farmer changes his mind: the signs are dealt again all the time, pressed or not; and a plus is a fall.
final class WrongOnPurpose: Level {
    private var keys: [Key] = []
    /// Which button is the minus, and for how many deals in a row: pressing one side only leads nowhere.
    private var minus = 1, alike = 1
    /// In the hard version: when they were dealt, and where the minus was just before; the keys rest a little after a press.
    private var dealtAt = 0.0, minusBefore = 1, restsUntil = 0.0
    private static let deals = 1.1, late = 0.25, rest = 0.35
    override var fuse: Double { 25 }
    private var scene: Picture!, mule: Picture!
    /// How full the road is seen to be, how far the mule walked, and how fast, below 0 when it goes back.
    private var full: CGFloat = 0.5, walked: CGFloat = 0, pace: CGFloat = 0
    /// What is left of a shake of its head, of its temper, of the turn of the signs, of the voice of the farmer and of the jump of his hat.
    private var no: CGFloat = 0, cross: CGFloat = 0, turned: CGFloat = 0, shout: CGFloat = 0, hop: CGFloat = 0
    /// The last order, how far it is on its way, and from which key.
    private var order: CGFloat = 1, isOrderMinus = false, orderFrom: CGFloat = 0, age: CGFloat = 0

    override func build() {
        number.font = Fonts.heavy(76)
        number.fit().at(cornerLeft + number.bounds.width / 2, 58)
        let reach = barWidth / 2, edge = W / 2 + 4, low = H - barY, hat = below - barY - 84
        _ = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H), behind: true) { Crayon(on: $0, time: 0).countryside(edge, reach, low) }
        scene = Picture(self, CGRect(x: -125, y: hat, width: 250, height: low - hat), behind: true) { [unowned self] in
            let crayon = Crayon(on: $0, time: self.age), head = self.below - self.barY - 12
            crayon.at(0, head) { crayon.farmer(low - head + 4, self.minus == 0, self.turned, self.shaky, self.shout, self.hop, self.isHard) }
        }
        mule = Picture(self, CGRect(x: -W / 2, y: -barY, width: W, height: H)) { [unowned self] in self.paintMule(Crayon(on: $0, time: self.age), reach) }
        sendSubviewToBack(number)
        filled = 50
        for (index, x) in [barLeft + 52, barLeft + barWidth - 52].enumerated() {
            let key = Key("", paint).named(["left", "right"][index])
            key.onPress = { [unowned self] in self.press(index) }
            keys.append(key)
            add(key, x, below)
        }
        write()
    }

    private func press(_ index: Int) {
        if isHard && time < restsUntil { return }
        orderFrom = keys[index].center.x - W / 2
        isOrderMinus = index == minus
        order = 0
        no = 1
        shout = 1
        // Under the finger as it came down, the sign may have only just changed
        let isMeant = isHard && index == minusBefore && time - dealtAt < WrongOnPurpose.late
        if index == minus || isMeant {
            // The shake of a mistake, for what is none here
            bar.shakeSideways()
            tap(.medium)
            filled += 10
        } else {
            filled -= 25
            hop = 1
            if !isHard { Sounds.shared.play(.bray) }
            fall()
        }
        guard !isWon else { return }
        restsUntil = time + WrongOnPurpose.rest
        deal()
    }

    /// It does not like to be touched; he is surprised.
    override func down(_ p: CGPoint) {
        let x = p.x - W / 2, y = p.y - barY
        if abs(x - muleAt) < 80 && y > -140 && y < 20 {
            cross = 1
            Sounds.shared.play(.bray)
        } else if abs(x) < 110 && y > below - barY - 70 { hop = 1 }
    }

    /// Its middle: its nose is where it wants to go once the road is full.
    private var muleAt: CGFloat { -barWidth / 2 + 70 + full * (barWidth - 180) }

    /// He hesitates just before he changes his mind.
    private var shaky: CGFloat { isHard ? CGFloat((time - dealtAt) / WrongOnPurpose.deals - 0.65).clamped(0, 0.35) * 2.8 : 0 }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if !isFallen { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        let before = muleAt
        full = full.towards(CGFloat(filled) / 100, 5, dt)
        let moved = muleAt - before
        walked += moved
        pace = pace.towards((moved / max(dt, 0.001) / 90).clamped(-1, 1), 14, dt)
        no = max(0, no - dt * 1.6)
        cross = max(0, cross - dt * 1.4)
        turned = max(0, turned - dt * 4.5)
        shout = max(0, shout - dt * 2.2)
        hop = max(0, hop - dt * 1.8)
        order = min(1, order + dt * 4)
        scene.redraw()
        mule.redraw()
    }

    private func paintMule(_ crayon: Crayon, _ reach: CGFloat) {
        crayon.wings(reach * 0.5)
        crayon.muleDust(muleAt, max(0, -pace))
        crayon.mule(muleAt, walked, pace, no, cross, isWon)
        guard order < 1 else { return }
        let low = below - barY, ear = CGPoint(x: muleAt + 48, y: -122)
        crayon.order(orderFrom + (ear.x - orderFrom) * order, low - 40 + (ear.y - low + 40) * order, isOrderMinus, 1 - 0.5 * order)
    }

    override func tick(_ dt: Double) {
        guard isHard else { return }
        if time - dealtAt > WrongOnPurpose.deals { deal() }
        keys.forEach { $0.alpha = time < restsUntil ? 0.35 : 1 }
    }

    private func deal() {
        dealtAt = time
        minusBefore = minus
        let next = alike == 2 ? 1 - minus : Int.random(in: 0...1)
        alike = next == minus ? alike + 1 : 1
        minus = next
        turned = 1
        write()
    }

    private func write() { for (index, key) in keys.enumerated() { key.title = index == minus ? "−" : "+" } }
}
