import Foundation

/// Every level, in the order they are played. A level keeps for ever the number it was born with, that of its
/// class, shared with the Android game: the save and the clues go by it. The order is that of `LEVELS` on
/// Android, but for two levels no iPhone game can have (30 and 69, here 102 and 101), and for the 6 and the 91 that
/// change places: the dark mode of an iPhone is too well hidden for a beginner. See ios/README.md.
/// Some need a number of their own: 60 has a zero, 68 a digit with a loop, 52 has two different digits, 71 can only
/// be the 95th, which lacks its own 5 to reach 100, 50 is halfway, 99 and 100 are the last two.
enum Levels {
    static let all: [Level.Type] = [
        Level1.self, Level2.self, Level3.self, Level4.self, Level5.self, // 1 to 5
        Level91.self, Level7.self, Level8.self, Level9.self, Level10.self, // 6 to 10
        Level18.self, Level19.self, Level37.self, Level17.self, Level11.self, // 11 to 15
        Level13.self, Level12.self, Level16.self, Level20.self, Level90.self, // 16 to 20
        Level23.self, Level15.self, Level34.self, Level24.self, Level26.self, // 21 to 25
        Level28.self, Level22.self, Level14.self, Level74.self, Level45.self, // 26 to 30
        Level42.self, Level21.self, Level70.self, Level53.self, Level31.self, // 31 to 35
        Level62.self, Level27.self, Level57.self, Level33.self, Level41.self, // 36 to 40
        Level6.self, Level25.self, Level56.self, Level63.self, Level47.self, // 41 to 45
        Level102.self, Level44.self, Level32.self, Level81.self, Level50.self, // 46 to 50
        Level29.self, Level59.self, Level46.self, Level52.self, Level39.self, // 51 to 55
        Level54.self, Level43.self, Level68.self, Level38.self, Level58.self, // 56 to 60
        Level79.self, Level36.self, Level40.self, Level35.self, Level65.self, // 61 to 65
        Level85.self, Level92.self, Level49.self, Level64.self, Level66.self, // 66 to 70
        Level75.self, Level55.self, Level80.self, Level78.self, Level97.self, // 71 to 75
        Level101.self, Level61.self, Level73.self, Level96.self, Level60.self, // 76 to 80
        Level72.self, Level88.self, Level48.self, Level83.self, Level67.self, // 81 to 85
        Level84.self, Level89.self, Level51.self, Level94.self, Level77.self, // 86 to 90
        Level76.self, Level86.self, Level98.self, Level82.self, Level71.self, // 91 to 95
        Level95.self, Level93.self, Level87.self, Level99.self, Level100.self // 96 to 100
    ]

    static let order: [Int] = all.map(birth)

    static func birth(_ type: Level.Type) -> Int { Int(String(describing: type).dropFirst("Level".count))! }

    static func type(_ birth: Int) -> Level.Type? { order.firstIndex(of: birth).map { all[$0] } }

    /// The first levels have one clue, those born after them two; so have the dark mode, which hides in the phone,
    /// and the phone to lay on its face.
    static func hints(_ birth: Int) -> Int { birth <= 36 && ![6, 27].contains(birth) ? 1 : 2 }

    /// Played with the way the phone is held: every iPhone and iPad can, but not a Mac running the game.
    private static let needMotion: Set<Int> = [11, 18, 23, 25, 27, 28, 36, 38, 46, 50, 54, 61, 66, 74, 86, 89]

    /// Whether this device has what the level is played with; if not, it is passed over for free.
    static func isPlayable(_ birth: Int, on sensors: Sensors) -> Bool {
        // Its icon has no menu there
        if birth == 83 && ProcessInfo.processInfo.isiOSAppOnMac { return false }
        if birth == 23 && !sensors.hasCompass { return false }
        return !needMotion.contains(birth) || sensors.hasMotion
    }
}
