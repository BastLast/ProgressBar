import UIKit

/// What only the HARDCORE version of `DrawBar` has: long magnets across the way, from below and from above in turn. Two
/// on each side, and the middle left free, for the halves to meet there.
final class Magnets {
    private let places: [(x: CGFloat, side: CGFloat)]
    /// Half of how wide they are, and of the ink; how far they go beyond the middle of the way.
    private static let wide: CGFloat = 9, ink: CGFloat = 8, tip: CGFloat = 10

    init(_ stage: Scenery, _ paint: Paint, _ end: CGFloat) {
        places = ([-0.66, -0.33, 0.33, 0.66] as [CGFloat]).enumerated().map { ($1 * end, $0 % 2 == 0 ? 1 : -1) }
        let wide = Magnets.wide, top = wide - Magnets.tip
        for (x, side) in places {
            let magnet = stage.group(x, 0), far = side > 0 ? Board.tray : -stage.top - 10
            magnet.transform = .init(scaleX: 1, y: side)
            magnet.line(0, top, 0, far - wide, paint.ground, wide * 2 + 7)
            magnet.line(0, top, 0, far - wide, stage.shade(0.45), wide * 2)
            magnet.line(0, top, 0, top + 16, paint.ink, wide * 2)
            magnet.line(1 - wide, top + 27, wide - 1, top + 27, paint.ground, 3)
            magnet.line(-3, top + 42, -3, far - 22, stage.shade(0.6), 2.5)
        }
    }

    /// Whether ink laid there would touch one. They are as round as the ink at their tip.
    func stops(_ x: CGFloat, _ y: CGFloat) -> Bool {
        // How far from its tip, along it: it goes on and on that way
        places.contains { hypot(x - $0.x, max(0, Magnets.wide - Magnets.tip - y * $0.side)) < Magnets.wide + Magnets.ink }
    }
}
