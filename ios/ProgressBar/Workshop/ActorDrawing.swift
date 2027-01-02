import UIKit

/// The characters of the workshop. Each is drawn around (0, 0), in the square from -50 to 50, facing right.
extension Crayon {
    /// `mood` is calm, happy, surprised or asleep, and began `since` seconds ago; `walk` is how far it has walked, and
    /// `gaze` where it looks, from -1 to 1.
    func actor(_ name: String, _ mood: String, _ since: CGFloat, _ walk: CGFloat, _ gaze: CGPoint) {
        line(-14, 30, -14 + sin(walk / 6) * 10, 46, ink, 7)
        line(14, 30, 14 - sin(walk / 6) * 10, 46, ink, 7)
        disc(0, 0, 38, ink)
        for eye in [-4, 20] as [CGFloat] {
            if mood == "asleep" { line(eye - 6, -6, eye + 6, -6, ground, 4) } else { disc(eye + gaze.x * 4, -6 + gaze.y * 4, mood == "surprised" ? 9 : 5, ground) }
        }
        if mood == "happy" { arc(8, 6, 12, 20, 140, ground, 4) }
        write(String(name.prefix(2)), 0, 22, 14, fill)
    }
}
