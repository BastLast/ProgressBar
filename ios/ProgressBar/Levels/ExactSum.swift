import UIKit

/// What everybody weighs. The best two of the game itself miss 100 by exactly the number of the level, which has to get in too.
enum Load {
    static func inTheGame(_ place: Int) -> [(Rider.Kind, Int)] { [(.hippo, 58), (.giraffe, 42 - place), (.penguin, 37 - place)] }

    /// Dealt again each time in the HARDCORE mode, for one set only to make 100: two or three of the four, and the number;
    /// but never the two it takes in the game itself, for it to be worked out again.
    static func dealt<Chance: RandomNumberGenerator>(_ place: Int, using dice: inout Chance) -> [(Rider.Kind, Int)] {
        while true {
            let weights = (0..<4).map { _ in Int.random(in: 11...61, using: &dice) }.sorted(by: >), right = exact(weights, place)
            if Set(weights).count == 4 && right.count == 1 && right[0].contains(place) && right[0] != [weights[0], weights[1], place] { return Array(zip([.hippo, .giraffe, .turtle, .penguin], weights)) }
        }
    }

    /// The sets that weigh exactly 100.
    static func exact(_ weights: [Int], _ place: Int) -> [[Int]] {
        let all = weights + [place]
        return (1..<(1 << all.count)).map { set in all.indices.filter { set >> $0 & 1 == 1 }.map { all[$0] } }.filter { $0.reduce(0, +) == 100 }
    }
}

/// A lift that only leaves with exactly 100, its load being the bar. Those who wait for it walk in and out as they are
/// tapped. No set of them makes 100: the best two miss it by the number of the level, which has to come down and get in.
///
/// HARDCORE: four of them, who never weigh the same twice, and the first one in starts a countdown, a lamp after the
/// other: once they are all out the doors shut, on exactly 100 or on a fall. An overload is one too.
final class ExactSum: Level {
    /// The part of its way the number spends in the air; how long the alarm, the doors, and the way up last; and in the
    /// HARDCORE mode, from the first one in to the doors.
    static let hop: CGFloat = 0.55, alarmLasts: CGFloat = 0.8, doorsLast: CGFloat = 0.3, leavingLasts: CGFloat = 0.95, countdown: CGFloat = 6, lamps = 4

    private(set) var riders: [Rider] = []
    private var lift: Lift!
    /// Where the number is when it is only a number.
    private var perch = CGPoint.zero
    private var sink: CGFloat = 0, sinking: CGFloat = 0
    /// Seconds since too many got in, and since everybody is right; less than 0 when it is not so.
    private var alarm: CGFloat = -1, leaving: CGFloat = -1
    /// Seconds since the first one got in; how much the doors are asked to shut for nothing; how long the right two have waited.
    private var waited: CGFloat = 0, poked: CGFloat = 0, hoping: CGFloat = 0
    /// Who asked the phone for fewer animations sees nobody jump nor shake.
    private let isCalm = UIAccessibility.isReduceMotionEnabled
    override var fuse: Double { 45 }

    private var load: Int { riders.filter(\.isAboard).reduce(0) { $0 + $1.weight } }
    private var floor: CGFloat { lift.floor }

    override func build() {
        lift = Lift(self, isHard: isHard)
        number.isAccessibilityElement = false
        perch = CGPoint(x: 0, y: number.center.y + 36 - barY)
        var chance = SystemRandomNumberGenerator()
        for (kind, weight) in isHard ? Load.dealt(place, using: &chance) : Load.inTheGame(place) { riders.append(Rider(kind, weight, self)) }
        riders.append(Rider(.number, place, self))
        for rider in riders { rider.onStart = { [unowned self, unowned rider] _ in self.call(rider) } }
        settle()
        for one in riders { walk(one, 0) }
        live(0)
    }

    /// From the widest at the back to whoever is the last to fit, closer to one another when there are many.
    private func settle() {
        let land = lift.left - 12 + lift.reach
        for one in riders {
            let share: CGFloat
            switch one.kind {
            case .hippo: share = hard(0.68, 0.73)
            case .giraffe: share = hard(0.37, 0.47)
            case .turtle: share = 0.28
            case .penguin: share = hard(0.12, 0.08)
            case .number: share = 0.91
            }
            one.home = land * share - lift.reach
        }
        let going = riders.filter(\.isIn), close = min(1, 262 / max(1, going.reduce(0) { $0 + $1.kind.wide }))
        // The snout of the giraffe goes further than its feet
        var right = lift.right - (going.first?.kind == .giraffe ? 24 : 13)
        for one in going {
            let goal = right - one.kind.wide * close / 2
            one.slot = one.way == 0 ? goal : one.slot + (goal - one.slot) * 0.16
            right -= one.kind.wide * close
        }
    }

    private func call(_ one: Rider) {
        guard alarm < 0, leaving < 0, !one.isThrown else { return }
        one.isIn.toggle()
        one.sorry = 0
        Sounds.shared.play(.press)
    }

    /// The doors only mean to shut: there is not 100 in there.
    override func down(_ p: CGPoint) {
        let x = p.x - W / 2
        guard alarm < 0, leaving < 0, lift.left < x, x < lift.right, p.y > barY + 12 else { return }
        poked = 1
        Sounds.shared.play(.click)
    }

    override func tick(_ dt: Double) {
        let dt = CGFloat(dt)
        settle()
        for one in riders { walk(one, dt) }
        let weighs = load
        if leaving < 0 && alarm < 0 { weigh(weighs, dt) }
        guard !isFallen else { return }
        let isHoping = !isHard && weighs == 100 - place && riders.last!.way == 0 && !riders.contains { $0.isIn && !$0.isAboard }
        hoping = isHoping ? hoping + dt : 0
        if alarm >= 0 {
            alarm += dt
            if alarm > ExactSum.alarmLasts { throwOut() }
        }
        if leaving >= 0 {
            leaving += dt
            if leaving > ExactSum.leavingLasts { filled = 100 }
        }
        live(dt)
    }

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isWon { leaving += CGFloat(dt); live(CGFloat(dt)) }
    }

    private func walk(_ one: Rider, _ dt: CGFloat) {
        let before = one.way, lasts = one.isThrown ? 0.55 : one.kind.seconds
        one.way = (one.way + dt / lasts * (one.isIn ? 1 : -1)).clamped(0, 1)
        one.squash *= exp(-9 * dt)
        one.sorry = max(0, one.sorry - dt / 1.8)
        let way = one.way
        one.feet.y = floor
        if one.kind == .number {
            if one.isThrown {
                one.feet = CGPoint(x: perch.x + (one.slot - perch.x) * way, y: perch.y + (floor - perch.y) * way - (isCalm ? 0 : sin(way * .pi) * 50))
            } else if way < ExactSum.hop {
                // Down from its place first, then on its feet
                let gone = way / ExactSum.hop
                one.feet = CGPoint(x: perch.x + (one.home - perch.x) * gone, y: perch.y + (floor - perch.y) * gone * gone - (isCalm ? 0 : sin(gone * .pi) * 34))
            } else {
                one.feet.x = one.home + (one.slot - one.home) * (way - ExactSum.hop) / (1 - ExactSum.hop)
            }
            if before < ExactSum.hop && way >= ExactSum.hop { one.squash = 1 }
        } else {
            one.feet.x = one.home + (one.slot - one.home) * way * way * (3 - 2 * way)
            if one.isThrown && !isCalm { one.feet.y -= sin(way * .pi) * 84 }
        }
        if before < 1 && way == 1 { one.squash = 0.7 }
        if one.isThrown && way == 0 { (one.isThrown, one.squash, one.sorry) = (false, 1, 1) }
    }

    private func weigh(_ weighs: Int, _ dt: CGFloat) {
        if weighs >= 100 {
            // Nobody else gets in, and whoever was on the way stays out
            for one in riders where !one.isAboard { one.isIn = false }
        }
        if weighs > 100 {
            alarm = 0
            fail()
            return
        }
        if weighs == 100 {
            leaving = 0
            tap(.medium)
        }
        filled = Double(min(99, weighs))
        if isHard && (waited > 0 || weighs > 0) {
            waited += dt
            if waited > ExactSum.countdown && weighs != 100 { fall() }
        }
    }

    private func throwOut() {
        alarm = -1
        for one in riders where one.way > 0 { (one.isIn, one.isThrown) = (false, true) }
        Sounds.shared.play(.knock, share: 0.5)
    }

    private func live(_ dt: CGFloat) {
        sinking += (CGFloat(load) / 100 * 11 + (alarm >= 0 ? 9 : 0) - sink) * 190 * dt
        sinking *= exp(-9 * dt)
        sink += sinking * dt
        poked = max(0, poked - dt * 1.7)
        // Away once the doors are shut, faster and faster
        let gone = max(0, leaving - ExactSum.doorsLast - 0.1), moved = CGPoint(x: alarm >= 0 && !isCalm ? sin(alarm * 70) * 3 : 0, y: sink - (isCalm ? 0 : 820 * gone * gone))
        lift.show(Lift.State(moved: moved, sink: sink, alarm: alarm, leaving: leaving, waited: waited, poked: poked, hoping: hoping, missing: CGFloat(load) / 100, isCalm: isCalm))
        let walker = riders.first { $0.way > 0 && $0.way < 1 }
        for one in riders { one.show(Rider.Scene(time: CGFloat(time), moved: one.isAboard ? moved : .zero, look: look(one, walker), hoping: hoping, isLeft: leaving >= 0 && one.way == 0, isCalm: isCalm)) }
    }

    /// At the lift, or at whoever moves; up at the number, by those who only wait for it; down, by the sorry ones.
    private func look(_ one: Rider, _ walker: Rider?) -> CGPoint {
        if one.sorry > 0 { return CGPoint(x: 0, y: 2.6) }
        var at = one.isAboard ? CGPoint(x: one.feet.x - 60, y: one.feet.y - 50) : CGPoint(x: lift.left + 60, y: floor - 60)
        if let walker, walker !== one { at = CGPoint(x: walker.feet.x, y: walker.feet.y - 50) }
        if hoping > 0.5 {
            if one.isAboard { at = CGPoint(x: 0, y: -80) } else if one.kind == .number { at = CGPoint(x: lift.right - 90, y: floor) }
        }
        let away = at - CGPoint(x: one.feet.x, y: one.feet.y - 90), far = max(1, hypot(away.x, away.y))
        return CGPoint(x: away.x / far * 2.6, y: away.y / far * 2.6)
    }
}
