import UIKit

/// What only the HARDCORE version of `Hourglass` has: somebody stuck in its neck, and a glass that does not like it.
struct Plug {
    /// How long the glass bears it, and how long it takes to fall out of the neck.
    private static let holds = 2.4, falls = 0.35
    private static let cracks = ["M 6 4 L 14 14 L 12 22 L 24 30", "M -6 6 L -15 12 L -13 24 L -26 34", "M 24 30 L 22 42 L 34 48",
                                 "M -26 34 L -22 46 L -36 54 L -32 64", "M 34 48 L 44 46 L 52 60 L 48 74", "M 14 14 L 2 26 L 6 40"].map(UIBezierPath.told)

    /// How much sand has to be gone for it to happen.
    private var places = [Double.random(in: 0.2...0.35), .random(in: 0.55...0.75)]
    private var pushed = 0.0, freed = 0.0
    private(set) var isStuck = false
    var isBroken: Bool { pushed > Plug.holds }

    mutating func step(_ dt: Double, gone: Double, isOver: Bool, isUpright: Bool) {
        guard isStuck else {
            pushed = max(0, pushed - dt * 2)
            if isOver, let place = places.first, gone > place { isStuck = true; freed = 0; places.removeFirst() }
            return
        }
        if isOver { pushed += dt }
        freed = isUpright ? freed + dt : 0
        if freed > Plug.falls { isStuck = false }
    }

    func cracks(_ art: Picture) {
        for crack in Plug.cracks.prefix(Int(pushed / Plug.holds * Double(Plug.cracks.count))) { art.stroke(crack, art.paint.ink, 3) }
    }
}
