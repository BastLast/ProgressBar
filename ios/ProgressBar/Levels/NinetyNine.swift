import UIKit

/// The bar stops at 99 %: its last percent wakes up, hops off and runs away through a small door, that of level 1. It is
/// to be fetched there, by leaving this level for that one: see `OneButton`. Caught, it comes back and lies down in its place.
///
/// Where the list of levels is out of reach, in a run or in the HARDCORE mode, the door is ajar and opens on level 1.
/// HARDCORE: it is on its guard there. It can only be caught while it has its back turned.
final class NinetyNine: Level {
    enum Phase { case filling, fleeing, gone, room, caught, returning }

    private(set) var phase = Phase.filling
    override var fuse: Double { 40 }
    override var hasFuse: Bool { phase != .caught && phase != .returning }
    override var clueFloor: CGFloat { barY - 12 }

    /// Whether the way goes by the real level 1, and what happens is written down: only in the game itself.
    private var isTold: Bool { !isHard && !inRun }
    /// Whether the door can be opened from here.
    private(set) var isAjar = false
    /// How fast the story goes: nobody wants to hear it at length against the clock.
    private var haste: CGFloat { inRun ? 1.9 : isHard ? 1.4 : 1 }

    /// Whether the last percent sits on the bar of this level.
    static func isLost(from level: Level) -> Bool { !level.isHard && !level.inRun && level.game.progress.lostPercent == .fled }

    private lazy var reading = Text("0 %", Fonts.heavy(26), paint.ink)
    private var picture: Picture!, there: Picture!
    private var age: CGFloat = 0, reached = 0.0, note = 0
    /// Since the phase began, at the pace of the story.
    private var since: CGFloat = 0
    private var hole: CGFloat = 0, wobbled: CGFloat = 9, door: CGFloat = 0, rattle: CGFloat = 0, peek: CGFloat = 0, laugh: CGFloat = 0
    private var room: CGFloat = 0, press: CGFloat = 0, startled: CGFloat = -1, turn: CGFloat = 1
    /// What was heard already, in this phase.
    private var heard = 0

    // MARK: Its guard, in the HARDCORE mode

    /// Whether it has its eyes on who plays, until when, and since when.
    private(set) var isLooking = true
    private var until = 0.0, turnedAt = -1.0, hummed = 0.0
    /// A finger already on its way when it turns round is no mistake.
    static let onItsWay = 0.15
    private static let guardLasts = 1.3...2.1, backLasts = 1.3...1.9, doubtLasts = 0.4

    // MARK: Where things are

    private var end: CGFloat { min(barWidth / 2, W / 2 - margin - 4) }
    private var low: CGFloat { H - barY }
    private var floor: CGFloat { min(low - 30, 214) }
    /// Where the door, its place in the bar and the lost one in the room are touched, for the tests too.
    var doorAt: CGPoint { CGPoint(x: W / 2, y: barY + floor - Crayon.doorTall / 2) }
    var holeAt: CGPoint { CGPoint(x: W / 2 + end - PercentPose.hole / 2, y: barY) }
    var lostAt: CGPoint { CGPoint(x: W / 2 + Crayon.roomEnd - 36, y: barY + Crayon.roomBar - 34) }
    var isRoomOpen: Bool { phase == .room && room > 0.9 }

    override func build() {
        bar.isHidden = true
        isAjar = !isTold || !game.progress.isOpen(1)
        add(reading.sized(120, 34), W / 2, barY + 32).named("reading")
        let first = isHard ? Hardcore.paint(1, game.progress.look) : game.progress.look.paint(1)
        there = Picture(first, .zero) { _ in }
        picture = Picture(self, CGRect(x: -W / 2 - 8, y: -barY - 8, width: W + 16, height: H + 16)) { [unowned self] in self.paint(Crayon(on: $0, time: self.age)) }
        let was = isTold ? game.progress.lostPercent : .home
        if was != .home || startsOver {
            reached = 99
            hole = 1
            begin(was == .caught ? .returning : .gone)
            door = phase == .gone ? rest : 0
        }
        show()
        live(0)
    }

    /// How wide the door is when nobody is at it.
    private var rest: CGFloat { isAjar ? 0.24 : 0 }

    private func begin(_ next: Phase) {
        phase = next
        since = 0
        heard = 0
    }

    /// In the HARDCORE mode the bar that fills by itself is not yet a try: it is only shown.
    private func show() {
        if isHard {
            bar.set(reached)
            let degree = Sounds.degree(reached)
            if degree > note, time > 0 { step(degree, 0.6) }
            note = degree
        } else {
            filled = reached
        }
        reading.set("\(Int(reached)) %")
    }

    // MARK: The story

    override func tick(_ dt: Double) {
        since += CGFloat(dt) * haste
        switch phase {
        case .filling:
            // Fast, then slower and slower, as they all are
            reached = min(99, reached + dt * Double(haste) * max(5, (104 - reached) * 1.5))
            show()
            if reached == 99 { begin(.fleeing) }
        case .fleeing:
            hear(1.95, 0) { Sounds.shared.play(.pop, share: 0.5) }
            for foot in 0..<5 { hear(2.5 + CGFloat(foot) * 0.22, foot + 1) { Sounds.shared.play(.click, share: 0.4, degree: foot % 2) } }
            hear(4.05, 6) { self.slam() }
            if since > 4.5 { begin(.gone) }
        case .gone:
            break
        case .room:
            if isHard && room > 0.9 { watch(dt) }
        case .caught:
            if since > LostGuest.surprise { begin(.returning); room = 1 }
        case .returning:
            for foot in 0..<7 { hear(0.8 + CGFloat(foot) * 0.24, foot) { Sounds.shared.play(.click, share: 0.3, degree: foot % 2) } }
            hear(1.25, 7) { Sounds.shared.play(.knock, share: 0.5) }
            hear(2.5, 8) { Sounds.shared.play(.pop, share: 0.4) }
            if since > 3.85 {
                if isTold { game.progress.lostPercent = .home }
                reading.set("100 %")
                filled = 100
            }
        }
        live(CGFloat(dt))
    }

    /// Once in a phase, at its time: what is seen is heard.
    private func hear(_ at: CGFloat, _ rank: Int, _ play: () -> Void) {
        guard heard == rank, since >= at else { return }
        heard += 1
        play()
    }

    private func slam() {
        Sounds.shared.play(.knock)
        tap(.medium)
        rattle = 1
        if isTold { game.progress.lostPercent = .fled }
    }

    /// Its eyes on who plays, then its back, and a doubt just before it turns round.
    private func watch(_ dt: Double) {
        if turnedAt < 0 { turnedAt = time; until = time + .random(in: NinetyNine.guardLasts) }
        if time > until {
            isLooking.toggle()
            turnedAt = time
            until = time + .random(in: isLooking ? NinetyNine.guardLasts : NinetyNine.backLasts)
        }
        if !isLooking, until - time > NinetyNine.doubtLasts, time - hummed > 0.26 {
            hummed = time
            Sounds.shared.play(.click, share: 0.7, degree: [4, 2, 5, 3].randomElement()!)
        }
    }

    var doubtful: Bool { isHard && phase == .room && !isLooking && until - time < NinetyNine.doubtLasts }

    // MARK: The finger

    override func down(_ p: CGPoint) {
        switch phase {
        case .gone:
            if abs(p.x - doorAt.x) < 62 && p.y > doorAt.y - 76 && p.y < doorAt.y + 84 { isAjar ? open() : giggle() }
            else if abs(p.y - barY) < 44 && abs(p.x - W / 2) < barWidth / 2 + 20 { wobbled = 0; tap() }
        case .room:
            guard room > 0.9 else { return }
            if abs(p.x - lostAt.x) < 52 && abs(p.y - lostAt.y) < 62 { grab() }
            else if abs(p.x - W / 2) < 60 && abs(p.y - barY - Crayon.roomKey) < 40 { press = 1; Sounds.shared.play(.press); tap() }
        default: break
        }
    }

    private func giggle() {
        rattle = 1
        laugh = 1.7
        tap()
        Sounds.shared.play(.click, share: 0.5)
        for (index, degree) in [5, 6, 4, 6, 5].enumerated() { after(0.25 + Double(index) * 0.13) { Sounds.shared.play(.click, degree: degree) } }
    }

    private func open() {
        begin(.room)
        tap()
        Sounds.shared.play(.peel, share: 0.6)
    }

    private func grab() {
        startled = age
        Sounds.shared.play(.pop)
        if isHard && isLooking && time - turnedAt > NinetyNine.onItsWay { isLooking = true; fall(); return }
        tap(.medium)
        isLooking = true
        begin(.caught)
    }

    // MARK: Its life

    override func advance(_ dt: Double) {
        super.advance(dt)
        if isEnded { live(CGFloat(dt)) }
    }

    private func live(_ dt: CGFloat) {
        age += dt
        let quick = dt * haste
        wobbled += dt
        rattle = max(0, rattle - dt * 2.4)
        laugh = max(0, laugh - dt)
        press = max(0, press - dt * 5)
        hole = hole.towards(phase == .filling || phase == .fleeing && since < 1.9 || phase == .returning && since > 3.3 ? 0 : 1, 12, quick)
        // From time to time, it comes to see whether somebody is there
        let isSpying = laugh > 0 || phase == .gone && mod(age, 6) > 4.2
        peek = peek.towards(isSpying ? 1 : 0, 9, dt)
        let isPassing = phase == .fleeing && since > 2.9 && since < 3.95 || phase == .returning && since < 1.15
        // It swings open slowly, and shuts at once
        door = door.towards(isPassing ? 1 : phase == .gone || phase == .fleeing || !isAjar ? rest : 0, isPassing ? 14 : 30, quick)
        room = phase == .room || phase == .caught ? min(1, room + quick * 3) : max(0, room - quick * 3.4)
        turn = turn.towards(isLooking ? 1 : -1, 26, dt)
        picture.redraw()
    }

    private func mod(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a.truncatingRemainder(dividingBy: b) }

    private func paint(_ crayon: Crayon) {
        let inner = Crayon(on: there, time: age), light = inner.fill, floor = floor
        let pose = phase == .fleeing ? fleeing() : phase == .returning && filled < 100 ? returning() : nil
        // On the sill: between the door and what is behind it
        let isInside = phase == .fleeing && since > 3.5 || phase == .returning && since < 0.75
        crayon.hallway(W / 2 + 8, low, floor)
        crayon.shortBar(end, filled > 99.5 ? 1.1 : CGFloat(reached / 99), filled > 99.5 ? 0 : hole, wobbled < 1 ? sin(wobbled * 26) * (1 - wobbled) : 0)
        let sways = phase == .gone && isAjar ? door + 0.05 * sin(age * 2.6) : door
        crayon.doorway(floor, sways, inner.ground, light)
        if let pose, isInside { crayon.percent(pose, crayon.fill, crayon.onFill) }
        crayon.door(floor, sways, rattle, peek, inner.ground, light)
        crayon.giggle(floor, min(1, laugh))
        if let pose, !isInside { crayon.percent(pose, crayon.fill, crayon.onFill) }
        guard room > 0 else { return }
        let seen = room * room * (3 - 2 * room)
        crayon.box(-W / 2 - 8, -barY - 8, W / 2 + 8, low + 8, 0, crayon.ground.faded(0.86 * seen))
        crayon.levelOne(inner, floor, seen, press) {
            var lost = PercentPose(x: Crayon.roomEnd - 36, y: Crayon.roomBar - 8)
            let sinceFright = age - startled
            lost.isSeated = true
            lost.turn = turn
            if startled >= 0 {
                lost.fright = LostGuest.fright(sinceFright)
                lost.turn = 1
                if !isFallen { lost.sad = LostGuest.regret(sinceFright) }
            } else if isHard {
                // Left, right, then straight at whoever is there
                let looked = time - turnedAt
                lost.gazeX = looked < 0.3 ? -1 : looked < 0.6 ? 1 : 0
            } else {
                lost.gazeX = sin(age * 1.1)
            }
            crayon.percent(lost, crayon.fill, crayon.onFill)
            if isHard && startled < 0 && room > 0.9 { crayon.humming(lost.x, lost.y, isLooking || doubtful ? 0 : 1, doubtful ? 1 : 0) }
        }
    }

    /// How far something has gone from one instant to another, slowly at both ends.
    private func share(_ from: CGFloat, _ to: CGFloat) -> CGFloat {
        let way = min(1, max(0, (since - from) / (to - from)))
        return way * way * (3 - 2 * way)
    }

    private func straight(_ from: CGFloat, _ to: CGFloat) -> CGFloat { min(1, max(0, (since - from) / (to - from))) }

    /// It wakes up in the bar, looks around, hops off and runs to the door.
    private func fleeing() -> PercentPose {
        var pose = PercentPose()
        let up = share(0.45, 0.85), hop = straight(1.95, 2.45), run = straight(2.45, 3.55), into = share(3.5, 3.9)
        pose.sleep = since < 0.25 ? 1 : 0
        lay(&pose, up)
        pose.gazeX = since < 0.9 ? 0 : since < 1.25 ? -1 : since < 1.6 ? 1 : since < 1.95 ? 0 : -1
        if hop > 0 {
            pose.x += (end - 84 - pose.x) * hop
            pose.y = -8 + (floor + 8) * hop - 190 * hop * (1 - hop)
            pose.way = -1
        }
        if run > 0 {
            pose.x = (end - 84) * (1 - run) + 6 * run
            pose.y = floor
            pose.stride = since * 21
            pose.pace = run < 1 ? 1 : 0.5
        }
        enter(&pose, into)
        return pose
    }

    /// Out of the door, its head down, to its place.
    private func returning() -> PercentPose {
        var pose = PercentPose()
        let out = share(0.25, 0.7), walk = straight(0.7, 2.45), hop = straight(2.45, 2.9), down = share(3.05, 3.45)
        lay(&pose, hop >= 1 ? 1 - down : 1)
        pose.sleep = since > 3.5 ? 1 : 0
        pose.sad = 1 - share(3.5, 3.6)
        if hop < 1 {
            let edge = end - 84
            pose.x = hop > 0 ? edge + (end - 13 - edge) * hop : 6 + (edge - 6) * walk
            pose.y = hop > 0 ? floor - (floor + 8) * hop - 190 * hop * (1 - hop) : floor
            pose.way = walk > 0 ? 1 : 0
            pose.stride = since * 13
            pose.pace = walk > 0 && hop == 0 ? 0.65 : 0
        }
        enter(&pose, 1 - out)
        return pose
    }

    /// From its place in the bar to its feet, over it.
    private func lay(_ pose: inout PercentPose, _ up: CGFloat) {
        pose.lie = 1 - up
        pose.size = PercentPose.asleep + (PercentPose.grown - PercentPose.asleep) * up
        pose.x = end - PercentPose.hole + (PercentPose.hole - 13) * up
        pose.y = -8 * up
    }

    /// Through the door: a step further away.
    private func enter(_ pose: inout PercentPose, _ into: CGFloat) {
        pose.size *= 1 - 0.3 * into
        pose.y -= 5 * into
        pose.x += -6 * into
    }
}
