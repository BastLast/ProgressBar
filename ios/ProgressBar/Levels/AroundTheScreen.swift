import UIKit

/// A mouse, a cheese, and a big cat asleep in the way: swiped away from the cat, the mouse leaves the screen by an edge
/// and comes back by the other, up to the cheese. Then the piece has to be brought home, and the cat is still there.
/// Twice. Towards the cat it skids, panics, and bolts so far back that its muzzle shows at the other edge: the clue.
///
/// Its hard version: the cat opens an eye now and then, once it has stopped snoring for longer than a run lasts. Nobody
/// must run while it looks.
final class AroundTheScreen: Level {
    /// What the mouse is doing, and for how many seconds.
    private enum Act: Double {
        case rest = 99, round = 1.05, dash = 0.3, skid = 0.35, fright = 0.5, bolt = 0.4, peek = 1, back = 0.6, nibble = 0.45, hand = 0.41, feast = 0.61
    }

    private static let moves = 4, out: CGFloat = 16, caught = 1.3, nap = 2.3, warning = 1.4, looking = 1.0
    private lazy var nap = CatNap(self)
    private var from: CGPoint?
    private var act = Act.rest
    /// How much of it is done, from 0 to 1, where it began, and where it ends.
    private var done = 0.0, start: CGFloat = 0, goal: CGFloat = 0
    /// Whether the mouse is beside the cheese, rather than at home.
    private var isAway = false
    private var moved = 0
    /// Seconds before the cat looks, in the hard version; less than 0, it is looking.
    private var nextLook = Double.random(in: 2.1...3.1)
    /// When not to run: the cat looks, or is about to.
    var isWatched: Bool { nextLook < AroundTheScreen.warning }
    override var fuse: Double { 40 }

    override func build() {
        bar.center.y = barY + CatNap.floor
        nap.x = nap.home
        nap.live(0)
    }

    override func down(_ p: CGPoint) { from = p }

    override func up(_ p: CGPoint) {
        guard let from else { return }
        self.from = nil
        let way = p.x - from.x
        if abs(way) > 40 && abs(way) > abs(p.y - from.y) { run(way > 0) } else { nap.tease(p) }
    }

    private func run(_ toTheRight: Bool) {
        guard act == .rest, moved < AroundTheScreen.moves else { return }
        nap.isFacingRight = toTheRight
        // At home the cat is on its right, and beside the cheese on its left
        if toTheRight == isAway { go(.round, isAway ? nap.home + nap.around : nap.table - nap.around) } else { go(.dash, nap.barrier(isAway) + (isAway ? 30 : -30)) }
    }

    private func go(_ next: Act, _ to: CGFloat? = nil) {
        act = next
        done = 0
        start = nap.x
        goal = to ?? nap.x
    }

    /// The mouse feasts on once the level is won.
    override func advance(_ dt: Double) { super.advance(dt); if isWon { nap.live(dt) } }

    override func tick(_ dt: Double) {
        guard dt > 0 else { return }
        if isHard { watch(dt) }
        guard !isEnded else { return }
        if act != .rest { done += dt / act.rawValue }
        let way = CGFloat(min(1, done)), before = nap.x, smooth = way * way * (3 - 2 * way), share: CGFloat
        switch act {
        case .dash: share = way * way
        case .skid, .bolt: share = 1 - (1 - way) * (1 - way)
        case .round: share = smooth * 0.6 + way * 0.4
        default: share = smooth
        }
        nap.x = act == .rest ? (isAway ? nap.table : nap.home) : start + (goal - start) * share
        nap.pace = nap.pace.towards(abs(nap.x - before) / CGFloat(dt), 20, dt)
        nap.skid = nap.skid.towards(act == .skid ? 1 : 0, 18, dt)
        nap.fright = nap.fright.towards([.fright, .bolt, .peek].contains(act) ? 1 : 0, 16, dt)
        nap.jump = act == .fright ? CGFloat(abs(sin(done * 2 * .pi)) * (1 - done * 0.5)) : 0
        nap.nibble = act == .nibble ? CGFloat(done) : 0
        if act != .rest && done >= 1 { finish() }
        nap.live(dt)
    }

    private func finish() {
        switch act {
        case .dash:
            go(.skid, nap.barrier(isAway))
            nap.look = AroundTheScreen.caught
            if isHard { fall() } else { shake() }
        case .skid: go(.fright)
        // Out by the edge, all but its tail: its muzzle is at the other one
        case .fright:
            nap.isFacingRight.toggle()
            go(.bolt, (isAway ? 1 : -1) * (nap.around / 2 + AroundTheScreen.out))
        case .bolt: go(.peek)
        case .peek:
            nap.isFacingRight.toggle()
            go(.back, isAway ? nap.table : nap.home)
        case .round:
            nap.x = isAway ? nap.home : nap.table
            isAway.toggle()
            go(isAway ? .nibble : .hand)
        case .nibble:
            nap.taken += 1
            nap.isCarrying = true
            reward()
        case .hand:
            nap.isCarrying = false
            nap.stored += 1
            if nap.stored == 2 { go(.feast) } else { reward() }
        case .feast: reward()
        case .back, .rest: go(.rest)
        }
    }

    private func reward() {
        moved += 1
        // Ready to go on: the nose towards what is wanted next, which the cat is in front of
        nap.isFacingRight = !isAway
        go(.rest)
        filled = Double(moved * 100 / AroundTheScreen.moves)
    }

    /// Its snore stops, a run already begun has the time to end, then it looks for a second.
    private func watch(_ dt: Double) {
        nextLook -= dt
        nap.isSnoring = nextLook > AroundTheScreen.warning
        if nextLook < 0 {
            nap.look = max(nap.look, 0.1)
            if act == .round || act == .dash { fall() }
        }
        if nextLook < -AroundTheScreen.looking { nextLook = AroundTheScreen.warning + AroundTheScreen.nap + .random(in: 0...1.6) }
    }
}
