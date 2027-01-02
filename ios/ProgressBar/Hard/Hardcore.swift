import UIKit

/// All that is settled by hand in the HARDCORE mode, its rules and its colours: nothing of them is written anywhere
/// else. The fuse and the numbers of each level are in the level. The same on Android: Hardcore.kt and embers.xml.
enum Hardcore {
    static let name = "HARDCORE"

    // MARK: The rules, in seconds

    /// Before the fuse is lit. Nothing counts as a fall until then: it takes that long to see the trap.
    static let grace = 1.5
    /// How long a level lasts, unless it says otherwise, once the fuse is lit.
    static let fuse = 30.0
    /// How many times longer fuses are for who hears the screen, or plays with a switch.
    static let patient = 2.0
    /// From a fall to the next try.
    static let rest = 0.85
    /// Falls after which a level may be passed over. It never costs more than that, passed over or won later.
    static let cap = 10
    /// What a level costs when the device cannot play it, or when what it needs is not at hand.
    static let missing = 3
    /// How long before such a level may be passed over.
    static let missingAfter = 15.0

    // MARK: The ranking

    /// The identifier in App Store Connect, whose scores are whole numbers, the lowest first. Empty, there is no ranking.
    static let ranking = ""
    /// Twelve falls in 95 minutes are 12095: the minutes, never more than that, only tell equals apart.
    static func score(falls: Int, time: TimeInterval) -> Int { falls * 1000 + min(999, Int(time / 60)) }
    /// No climb is shorter than that, whoever plays: it is not sent.
    static let soonest: TimeInterval = 20 * 60

    // MARK: The achievements. What their texts say of them is in store/succes/hardcore

    /// How many of the first levels have to be behind, once then twice.
    static let warm = 25, whiteHot = 75
    /// Levels won in a row without a fall.
    static let spotless = 10
    /// Falls on a level, then won all the same.
    static let tenthRound = 9
    /// A whole climb with fewer falls than that.
    static let masterly = 50
    /// Seconds left of the fuse when a level is won, at most.
    static let close = 1.0

    // MARK: What it sounds like

    /// The notes of the bar, a fifth lower than in the game, in semitones.
    static let lower: Float = -7
    /// The fall is the noise of a mistake, lower too, and cut short.
    static let fallLower: Float = -5, fallLasts = 0.26

    // MARK: The colours

    /// One colour, hotter and lighter as one climbs: fill, track and line.
    private static let embers = [(0xFF5A36, 0x2A1410, 0x6B3A2E), (0xFF8A1F, 0x2A1A0C, 0x6B4A22), (0xFFC02E, 0x2A210C, 0x6B5822), (0xFFF0CF, 0x2B2823, 0x6B6557)]
    /// For who plays in black and white.
    private static let bone = (0xEDE6DA, 0x2A2825, 0x625D55)
    private static let ink = 0xF6EEE6, ground = 0x000000
    /// Another heat every so many levels.
    static let heatLevels = 25

    /// From 0 to 3, for a level by its place from 1.
    static func heat(_ place: Int) -> Int { (max(0, place - 1) / heatLevels).clamped(0, embers.count - 1) }

    /// Whatever the look, the ground is black.
    static func paint(_ place: Int, _ look: Look) -> Paint {
        let (fill, track, line) = look == .mono ? bone : embers[heat(place)]
        return Paint(ground: UIColor(ground), ink: UIColor(ink), fill: UIColor(fill), onFill: UIColor(ground), track: UIColor(track), line: UIColor(line))
    }
}
