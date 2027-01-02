import UIKit

/// The backdrops of the workshop, behind the things of a level: from (0, 0) to as wide and as high as the screen is.
extension Crayon {
    func decor(_ name: String, _ wide: CGFloat, _ high: CGFloat) {
        guard !name.isEmpty else { return }
        box(0, high * 0.8, wide, high, 0, shade(0.14))
    }
}
