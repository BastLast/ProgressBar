import UIKit

/// The HARDCORE version of GrandFinale: ten memories of this mode, each by the rules of its level, one after the other. Its
/// twin on Android is levels/hard/HardFinale.kt.
///
/// It knows nothing of the phone: it is told what the finger does, from the middle of the bar, and tells when it is a fall.
/// The last one, which is to pull the bar over the screen, is drawn by the level itself, by `sides`.
final class HardFinale {
    enum Memory: Int, CaseIterable { case signs, numbers, lane, snow, tennis, ledges, bell, hands, lace, pull }

    /// The middle of the drawings, and where the key of the bell is.
    static let y: CGFloat = 118, key: CGFloat = 110
    static let ledges = [CGPoint(x: -180, y: 150), CGPoint(x: 0, y: 176), CGPoint(x: 180, y: 150)]
    private static let stays: CGFloat = 0.95, soon: CGFloat = 0.68, late: CGFloat = 1.14, pulled: CGFloat = 110
    static let strikes: CGFloat = 8

    private let fall: () -> Void, tap: () -> Void
    private(set) var index = 0
    var memory: Memory { Memory(rawValue: index)! }
    /// How much of it is done, and how long it has been there.
    private(set) var done: CGFloat = 0, waited: CGFloat = 0
    private var finger: CGPoint?, from = CGPoint.zero, beat: CGFloat = 0
    /// 1: the sign, and how long it lasts.
    private(set) var isPlus = true
    private var turns: CGFloat = 1.2
    /// 5: where the real one is.
    private(set) var place = 1
    private var others = ["99", "101"]
    /// 4 and 11: the side the ball is on, and its way from there.
    private(set) var side: CGFloat = -1, way: CGFloat = 0
    private var isRolling = false, hit: CGFloat = 0, returns = 0, tired: CGFloat = 0, swing: [CGFloat] = [0, 0]
    /// 17: where the button has slid to.
    private(set) var x: CGFloat = 0
    private var held: CGFloat = 0
    /// 10: the ledge it is on, the one before and the one after.
    private var ledge = 1, before = 1, after = 2, stayed: CGFloat = 0, jump: CGFloat = 1
    /// 48: the seconds of the clock.
    private(set) var second: CGFloat = 0
    /// 7: the end already used, and how far the other one is pulled.
    private var used: CGFloat = 0, drawn: CGFloat = 0
    /// 98: how far each side of the bar is, above then below.
    private(set) var sides: [CGFloat] = [0, 0]

    init(fall: @escaping () -> Void, tap: @escaping () -> Void) {
        self.fall = fall
        self.tap = tap
    }

    var button: CGPoint {
        let eased = jump * jump * (3 - 2 * jump), a = HardFinale.ledges[before], b = HardFinale.ledges[ledge]
        return CGPoint(x: a.x + (b.x - a.x) * eased, y: a.y + (b.y - a.y) * eased - 39 - 22 * sin(jump * .pi))
    }

    // MARK: The finger

    func down(_ p: CGPoint) {
        finger = p
        from = p
        switch memory {
        case .signs where isOn(p, 0):
            press(isPlus, 0.34) { isPlus = false; turns = .random(in: 0.6...1.3) }
        case .numbers:
            for one in 0..<3 where abs(p.x - CGFloat(one - 1) * 190) < 90 && abs(p.y - HardFinale.y) < 56 { press(one == place, 0.34, then: deal); break }
        case .ledges where p.distance(to: button) < 52: press(true, 0.26, then: leave)
        case .bell where isOn(p, HardFinale.key): press(abs(second - HardFinale.strikes) <= 1, 1) {}
        // A moment of grace: the finger may still be on its way from the one before
        case .hands where waited > 0.7: fall()
        default: break
        }
    }

    func move(_ p: CGPoint) {
        guard finger != nil else { return }
        finger = p
        if memory == .lace { pullLace(p) }
        if memory == .pull { pull(p) }
    }

    func up(_ p: CGPoint) {
        let across = p.x - from.x, isSwipe = finger != nil && abs(across) > 40 && abs(across) > abs(p.y - from.y)
        if isSwipe && memory == .lane && !isRolling { roll(across > 0) }
        if isSwipe && memory == .tennis { send(across > 0) }
        if memory == .snow && finger != nil && held > 0 { fall() }
        finger = nil
        drawn = 0
    }

    private func isOn(_ p: CGPoint, _ x: CGFloat) -> Bool { abs(p.x - x) < 70 && abs(p.y - HardFinale.y) < 50 }

    private func press(_ isRight: Bool, _ share: CGFloat, then: () -> Void) {
        beat = 1
        guard isRight else { fall(); return }
        tap()
        done += share
        then()
    }

    private func deal() {
        place = .random(in: 0..<3)
        others = Array(["10", "99", "101", "110", "1000", "108"].shuffled().prefix(2))
    }

    private func roll(_ toTheRight: Bool) {
        guard toTheRight == (side < 0) else { fall(); return }
        isRolling = true
        way = 0
    }

    private func send(_ toTheRight: Bool) {
        if tired > 0 || toTheRight != (side < 0) || (returns > 0 && way < HardFinale.soon) { tired = 0.4; return }
        tap()
        swing[side < 0 ? 0 : 1] = 1
        side = -side
        way = 0
        returns += 1
        done = CGFloat(returns - 1) / 4
    }

    private func leave() {
        before = ledge
        ledge = after
        after = (ledge + .random(in: 1..<HardFinale.ledges.count)) % HardFinale.ledges.count
        jump = 0
        stayed = 0
    }

    private func pullLace(_ p: CGPoint) {
        let end: CGFloat = from.x < 0 ? -1 : 1, isEnd = hypot(from.x - end * 128, from.y - HardFinale.y - 44) < 62, far = p.distance(to: from)
        drawn = isEnd ? max(0, (p.x - from.x) * end).clamped(0, 60) : 0
        if far < 50 || (!isEnd && abs(from.y - HardFinale.y) > 80) { return }
        finger = nil
        drawn = 0
        guard isEnd, end != used else { fall(); return }
        tap()
        used = end
        done += 0.5
    }

    /// One side reaches its edge and lets go; with the other one still far enough, all is done.
    private func pull(_ p: CGPoint) {
        if abs(from.y) > 80 && sides.max()! < 0.1 { return }
        let one = p.y > from.y ? 1 : 0
        sides[one] = max(sides[one], min(1, abs(p.y - from.y) / HardFinale.pulled))
        guard sides[one] == 1 else { return }
        finger = nil
        tap()
        if sides[1 - one] > 0.15 { done = 1 }
    }

    // MARK: Time

    /// Tells whether a memory has just been done.
    func step(_ seconds: CGFloat) -> Bool {
        waited += seconds
        beat = max(0, beat - seconds * 5)
        switch memory {
        case .signs:
            turns -= seconds
            if turns < 0 {
                isPlus.toggle()
                turns = isPlus ? .random(in: 0.9...1.6) : .random(in: 0.6...1.3)
            }
        case .lane: stepLane(seconds)
        case .snow: stepSnow(seconds)
        case .tennis:
            tired -= seconds
            swing = swing.map { max(0, $0 - seconds * 5) }
            if returns > 0 { way += seconds / 1.3 }
            if way > HardFinale.late { fall() }
        case .ledges:
            stayed += seconds
            jump = min(1, jump + seconds / 0.18)
            if stayed > HardFinale.stays { leave() }
        // Missed, it goes round again
        case .bell: second = (second + seconds).truncatingRemainder(dividingBy: HardFinale.strikes + 2)
        case .hands: done += seconds / 5
        case .pull:
            for one in 0...1 where finger.map({ ($0.y > from.y) != (one == 1) }) ?? true { sides[one] = max(0, sides[one] - seconds / 2.6) }
        case .numbers, .lace: break
        }
        guard done >= 0.999 else { return false }
        if memory != .pull { next() }
        return true
    }

    private func next() {
        index += 1
        done = 0
        waited = 0
        finger = nil
        side = -1
        way = 0
        if memory == .numbers { deal() }
        if memory == .tennis { way = 1 }
    }

    private func stepLane(_ seconds: CGFloat) {
        if hit > 0 { hit += seconds }
        guard isRolling else { return }
        way += seconds / 0.2
        if way < 1 || (hit > 0 && hit < 0.35) { way = min(1, way); return }
        if hit == 0 {
            tap()
            hit = 0.001
            way = 1
            return
        }
        // Another one, at either end
        isRolling = false
        hit = 0
        way = 0
        side = Bool.random() ? 1 : -1
        done += 0.34
    }

    private func stepSnow(_ seconds: CGFloat) {
        guard let finger, held > 0 || isOn(finger, 0) else { return }
        held += seconds
        x = 110 * sin(held * 0.4) * min(1, held)
        if abs(finger.x - x) > 62 || abs(finger.y - HardFinale.y) > 58 { fall() } else { done += seconds / 3.5 }
    }

    // MARK: What is seen

    func paint(_ on: Crayon) {
        let y = HardFinale.y, small = 1 - 0.08 * beat
        switch memory {
        case .signs: on.plainKey(0, y, isPlus ? "+" : "−", isPlus ? on.fill : on.fill.faded(0.45), small)
        case .numbers:
            var all = others
            all.insert("100", at: place)
            on.threeNumbers(y, all[0], all[1], all[2], beat)
        case .lane: on.smallLane(0, y, side, min(1, way), hit)
        case .snow:
            on.petrolButton(x, y, done, held > 0 ? 1 : 0)
            on.plainKey(x, y, "+", on.fill, 1)
        case .tennis: tennis(on)
        case .ledges:
            let isOff = stayed > HardFinale.stays - 0.35, all = HardFinale.ledges
            for (one, place) in all.enumerated() { on.ledge(place.x, place.y, 58, 0, isOff && one == after ? 1 : 0) }
            let goal = jump < 1 ? all[ledge].x - all[before].x : isOff ? all[after].x - all[ledge].x : 0
            on.buddy(button.x, button.y, 0.8, (goal / 90).clamped(-1, 1), 0.3, 0, stayed * 16, jump < 1 ? 1 : 0, done)
            on.plainKey(button.x, button.y, "+", on.fill, 0.8)
        case .bell:
            let hidden = ((second - 4) * 3).clamped(0, 1) * (1 - ((second - HardFinale.strikes - 1) * 4).clamped(0, 1))
            on.smallTower(-90, y - 4, second / HardFinale.strikes, hidden, 0)
            on.plainKey(HardFinale.key, y, "+", on.fill, small)
        case .hands:
            let more = min(1, waited / 2)
            on.begging(0, y, more)
            on.plainKey(0, y - abs(sin(on.time * 7)) * more * 14, "+", on.fill, 1)
        case .lace: on.smallLace(0, y - 4, used == 0 ? 2 : 1, used, from.x < 0 ? -1 : 1, drawn)
        case .pull: break
        }
    }

    private func tennis(_ on: Crayon) {
        on.tennisTable(160, 120, 186)
        for one in [-1, 1] as [CGFloat] {
            let waits: CGFloat = returns > 0 && one == side && way >= HardFinale.soon ? 1 : 0
            on.player(one, one * 208, 186, one * 168, 88, swing[one < 0 ? 0 : 1], -one, waits, 0)
        }
        if returns == 0 {
            on.disc(-168, 64 - 18 * abs(sin(on.time * 6)), 7.5, on.ink)
        } else if way < 1 {
            on.tennisBall(-side * 168, side * 168, 72, 120, way)
        } else {
            on.disc(side * (168 + (way - 1) * 336), 72 + (way - 1) * 120, 7.5, on.ink)
        }
    }
}
