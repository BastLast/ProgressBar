import UIKit

/// How a character carries itself, which is only for the eye: it walks as it moves, turns where it goes, and looks at
/// what matters. Nothing in a recipe tells it, and no rule knows of it.
struct Gait {
    /// How far it has walked, its own size being 100.
    private(set) var walk = 0.0
    /// 1 when it faces the way it is drawn, -1 the other way, and between the two while it turns round.
    private(set) var facing = 1.0
    /// From -1 to 1, as it sees them: ahead is above 0 on either side.
    private(set) var gaze = CGPoint.zero
    /// How long it has been in its mood, in seconds.
    private(set) var since = Machine.settled
    private var moodSince: Double?, last: CGPoint?
    /// How far it went lately one way or the other: a tremor is no reason to turn round.
    private var pull = 0.0, way = 1.0

    /// Any further at once is no walk: it was put there.
    private static let leap = 60.0

    /// One more instant; `target` is what it looks at, if anything.
    mutating func follow(_ state: Machine.State, at place: CGPoint, isMirrored: Bool, to target: CGPoint?, now: Double, _ dt: Double) {
        since = moodSince == state.moodSince ? since + dt : now - state.moodSince
        moodSince = state.moodSince
        let turn = state.turn * .pi / 180
        /// As it is seen from itself.
        func own(_ v: CGPoint) -> CGPoint {
            let x = Double(v.x) * cos(turn) + Double(v.y) * sin(turn), y = Double(v.y) * cos(turn) - Double(v.x) * sin(turn)
            return CGPoint(x: isMirrored ? -x : x, y: y)
        }
        let step = last.map { own(place - $0) } ?? .zero, far = Double(hypot(step.x, step.y))
        last = place
        if far < Gait.leap {
            walk += far * 100 / max(1, state.w)
            pull = (pull + Double(step.x)).clamped(-6, 6)
            if abs(pull) > 3 { way = pull > 0 ? 1 : -1 }
        } else {
            pull = 0
        }
        facing += (way - facing).clamped(-dt * 12, dt * 12)
        // What it looks at, or else where it goes
        var look = CGPoint(x: far > 0.1 ? 0.6 : 0, y: 0)
        if let target {
            let to = own(target - place), long = Double(hypot(to.x, to.y)), share = min(1, long / max(1, state.w)) / max(0.01, long)
            look = CGPoint(x: Double(to.x) * share * way, y: Double(to.y) * share)
        }
        let share = min(1, dt * 10)
        gaze = CGPoint(x: gaze.x + (look.x - gaze.x) * share, y: gaze.y + (look.y - gaze.y) * share)
    }
}

extension Crayon {
    /// An instant for what is drawn still: nobody blinks then.
    static let awake: CGFloat = 1.3

    /// A character of this size, around (0, 0), as it carries itself.
    func actor(_ name: String, _ mood: Thing.Mood, size: CGFloat, _ gait: Gait = Gait()) {
        at(0, 0, wide: size / 100 * gait.facing, high: size / 100) { actor(name, mood.rawValue, gait.since, gait.walk, gait.gaze) }
    }
}

extension Thing {
    /// A character in small, for a menu or a key: on the black it is made for, as the menus of the phone may be light.
    static func portrait(_ name: String, _ mood: Mood, _ paint: Paint, _ size: CGFloat = 30) -> UIImage {
        let room = CGSize(width: size, height: size)
        return UIGraphicsImageRenderer(size: room).image { context in
            paint.ground.setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: room), cornerRadius: size / 4).fill()
            context.cgContext.translateBy(x: size / 2, y: size / 2)
            Picture(paint, .zero) { Crayon(on: $0, time: Crayon.awake).actor(name, mood, size: size * 0.94) }.print()
        }.withRenderingMode(.alwaysOriginal)
    }
}

extension Recipe {
    /// What is behind a level, still unless told the time; nothing where there is none.
    func backdrop(_ paint: Paint, _ canvas: CGSize, at time: @escaping () -> CGFloat = { Crayon.awake }) -> Picture? {
        let name = decor
        guard !name.isEmpty else { return nil }
        let area = CGRect(x: -canvas.width / 2, y: -canvas.height / 2, width: canvas.width, height: canvas.height)
        return Picture(paint, area) { Crayon(on: $0, time: time()).decor(name, canvas.width, canvas.height) }.at(canvas.width / 2, canvas.height / 2)
    }
}
