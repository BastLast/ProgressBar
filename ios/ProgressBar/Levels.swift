import Foundation

/// Every level, in the order they are played, each with its id. The place where it is played, which is the number the
/// player sees, is only its rank here: it is the comment at the end of the line.
///
/// The id is for ever, and means nothing else: the save, the achievements and the texts (hint_27_1, scene27) go by it.
/// It is that of the same level on Android, and so is the order, but for two levels no iPhone game can have (30 and
/// 69, here 102 and 101), and for InTheDark and ShoeLace that change places: the dark mode of an iPhone is too well
/// hidden for a beginner. See ios/README.md.
///
/// Some need a place of their own: 60 has a zero, 68 a digit with a loop, 52 has two different digits, SwappedDigits
/// can only be the 95th, which lacks its own 5 to reach 100, 50 is halfway, 99 and 100 are the last two.
enum Levels {
    private static let all: [(id: Int, type: Level.Type)] = [
        // id and level, then its place
        (1, OneButton.self), // 1
        (2, TwoButtons.self), // 2
        (3, SlowButton.self), // 3
        (4, RollingBall.self), // 4
        (5, FastButton.self), // 5
        (91, ShoeLace.self), // 6
        (7, ExactSum.self), // 7
        (8, SliderStop.self), // 8
        (9, RunawayButton.self), // 9
        (10, PingPong.self), // 10
        (18, ShakePhone.self), // 11
        (19, NumberButton.self), // 12
        (37, MissingPiece.self), // 13
        (17, VolumeUp.self), // 14
        (11, StandUp.self), // 15
        (13, Padlock.self), // 16
        (12, HoldButton.self), // 17
        (16, Brightness.self), // 18
        (20, HandsOff.self), // 19
        (90, AroundTheScreen.self), // 20
        (23, Compass.self), // 21
        (15, Rhythm.self), // 22
        (34, LyingBar.self), // 23
        (24, BothButtons.self), // 24
        (26, Melody.self), // 25
        (28, SpiritLevel.self), // 26
        (22, StretchBar.self), // 27
        (14, Charger.self), // 28
        (74, CeilingButton.self), // 29
        (45, PianoKeys.self), // 30
        (42, HiddenBar.self), // 31
        (21, WavingHand.self), // 32
        (70, LongBrick.self), // 33
        (53, Umbrella.self), // 34
        (31, CopyPaste.self), // 35
        (62, PondReflection.self), // 36
        (27, RubberStamp.self), // 37
        (57, SlowSnail.self), // 38
        (33, GoBack.self), // 39
        (41, LeakyBar.self), // 40
        (6, InTheDark.self), // 41
        (25, SpinPhone.self), // 42
        (56, Popcorn.self), // 43
        (63, Sticker.self), // 44
        (47, LinkedPieces.self), // 45
        (102, PicketFence.self), // 46
        (44, Seesaw.self), // 47
        (32, MinuteStrike.self), // 48
        (81, UsbKey.self), // 49
        (50, Hourglass.self), // 50
        (29, GameAsleep.self), // 51
        (59, MarbleHerding.self), // 52
        (46, Lullaby.self), // 53
        (52, NumberPadlock.self), // 54
        (39, TapeMeasure.self), // 55
        (54, CameraHole.self), // 56
        (43, SliceBar.self), // 57
        (68, BubbleWrap.self), // 58
        (38, KnockKnock.self), // 59
        (58, WrongClock.self), // 60
        (79, RubberBand.self), // 61
        (36, Weightless.self), // 62
        (40, OtherQueue.self), // 63
        (35, SecretSignals.self), // 64
        (65, MouseArrow.self), // 65
        (85, TwoZeros.self), // 66
        (92, BehindTheWall.self), // 67
        (49, PasswordStrength.self), // 68
        (64, VideoBar.self), // 69
        (66, SixFaces.self), // 70
        (75, FakeEnding.self), // 71
        (55, StepBack.self), // 72
        (80, FloatingPieces.self), // 73
        (78, ZipFastener.self), // 74
        (97, SleepingCat.self), // 75
        (101, MirrorBalls.self), // 76
        (61, PhoneCall.self), // 77
        (73, WrongOnPurpose.self), // 78
        (96, PouringGlasses.self), // 79
        (60, ZeroBasket.self), // 80
        (72, ShutEye.self), // 81
        (88, InfinityEight.self), // 82
        (48, ScratchCoat.self), // 83
        (83, AppShortcut.self), // 84
        (67, Plaster.self), // 85
        (84, AskForHelp.self), // 86
        (89, SafeCracking.self), // 87
        (51, DrawBar.self), // 88
        (94, GlowInTheDark.self), // 89
        (77, BlindSearch.self), // 90
        (76, UnlockedPadlock.self), // 91
        (86, PiggyBank.self), // 92
        (98, StuckButton.self), // 93
        (82, FarAwayBar.self), // 94
        (71, SwappedDigits.self), // 95
        (95, Toothpaste.self), // 96
        (93, GreasyPattern.self), // 97
        (87, OverflowingBar.self), // 98
        (99, NinetyNine.self), // 99
        (100, GrandFinale.self) // 100
    ]

    /// The ids, in the order the levels are played.
    static let order: [Int] = all.map(\.id)

    static func type(_ id: Int) -> Level.Type? { all.first { $0.id == id }?.type }

    /// The first levels have one clue, those of an id over 36 two; so have the dark mode, which hides in the phone,
    /// the phone to lay on its face, and the game to let sleep.
    static func hints(_ id: Int) -> Int { id <= 36 && ![6, 27, 29].contains(id) ? 1 : 2 }

    /// Played with the way the phone is held: every iPhone and iPad can, but not a Mac running the game.
    private static let needMotion: Set<Int> = [11, 18, 23, 25, 27, 28, 36, 38, 46, 50, 54, 61, 66, 74, 86, 89]

    /// Whether this device has what the level is played with; if not, it is passed over for free.
    static func isPlayable(_ id: Int, on sensors: Sensors) -> Bool {
        // Its icon has no menu there
        if id == 83 && ProcessInfo.processInfo.isiOSAppOnMac { return false }
        if id == 23 && !sensors.hasCompass { return false }
        return !needMotion.contains(id) || sensors.hasMotion
    }
}
