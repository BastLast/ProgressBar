import Foundation

/// Every level, in the order they are played. A level keeps for ever the number it was born with, that of its
/// class, shared with the Android game: the save and the clues go by it. The order is that of `LEVELS` on
/// Android, but for two levels no iPhone game can have (30 and 69, here 102 and 101), and for the 6 and the 91 that
/// change places: the dark mode of an iPhone is too well hidden for a beginner. See ios/README.md.
/// Some need a number of their own: 60 has a zero, 68 a digit with a loop, 52 has two different digits, 71 can only
/// be the 95th, which lacks its own 5 to reach 100, 50 is halfway, 99 and 100 are the last two.
enum Levels {
    static let all: [Level.Type] = [
        Level1.self, Level2.self, Level3.self, Level4.self, Level5.self,
        Level91.self, Level7.self, Level8.self, Level9.self, Level10.self,
        Level18.self, Level19.self, Level37.self, Level17.self, Level11.self,
        Level13.self, Level12.self, Level16.self, Level20.self, Level90.self,
        Level23.self, Level15.self, Level34.self, Level24.self, Level26.self,
        Level28.self, Level22.self, Level14.self, Level74.self, Level45.self,
        Level42.self, Level21.self, Level70.self, Level53.self, Level31.self,
        Level62.self, Level27.self, Level57.self, Level33.self, Level41.self,
        Level6.self, Level25.self, Level56.self, Level63.self, Level47.self,
        Level102.self, Level44.self, Level32.self, Level81.self, Level50.self,
        Level29.self, Level59.self, Level46.self, Level52.self, Level39.self,
        Level54.self, Level43.self, Level68.self, Level38.self, Level58.self,
        Level79.self, Level36.self, Level40.self, Level35.self, Level65.self,
        Level85.self, Level92.self, Level49.self, Level64.self, Level66.self,
        Level75.self, Level55.self, Level80.self, Level78.self, Level97.self,
        Level101.self, Level61.self, Level73.self, Level96.self, Level60.self,
        Level72.self, Level88.self, Level48.self, Level83.self, Level67.self,
        Level84.self, Level89.self, Level51.self, Level94.self, Level77.self,
        Level76.self, Level86.self, Level98.self, Level82.self, Level71.self,
        Level95.self, Level93.self, Level87.self, Level99.self, Level100.self
    ]

    static let order: [Int] = all.map(birth)

    static func birth(_ type: Level.Type) -> Int { Int(String(describing: type).dropFirst("Level".count))! }

    static func type(_ birth: Int) -> Level.Type? { order.firstIndex(of: birth).map { all[$0] } }

    /// The first levels have one clue, those born after them two; so has the dark mode, which hides in the phone.
    static func hints(_ birth: Int) -> Int { birth <= 36 && birth != 6 ? 1 : 2 }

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
