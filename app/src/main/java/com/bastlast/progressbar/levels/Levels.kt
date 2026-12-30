package com.bastlast.progressbar.levels

import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Build
import android.os.Vibrator
import androidx.annotation.ArrayRes
import androidx.core.content.getSystemService
import androidx.core.content.pm.ShortcutManagerCompat
import com.bastlast.progressbar.R

/** All that has to be told of a level for it to be in the game, besides its line in the manifest. */
private class Entry(val id: Int, val level: Class<out Level>, @param:ArrayRes val hints: Int)

/**
 * Every level, in the order they are played, each with its id. The place where it is played, which is the number the
 * player sees, is only its rank here: it is the comment at the end of the line.
 *
 * The id is for ever, and means nothing else: the save, the achievements and the texts (hints_27, scene27, sign6) go
 * by it, so that levels can be moved or slipped in between two versions. A new level takes the next free id.
 *
 * Some need a place of their own: 60 has a zero, 68 a digit with a loop, 52 has two different digits, SwappedDigits
 * can only be the 95th, which lacks its own 5 to reach 100, 50 is halfway, 99 and 100 are the last two.
 */
private val ENTRIES = listOf(
    // id, level and clues, then its place
    Entry(1, OneButton::class.java, R.array.hints_1), // 1
    Entry(2, TwoButtons::class.java, R.array.hints_2), // 2
    Entry(3, SlowButton::class.java, R.array.hints_3), // 3
    Entry(4, RollingBall::class.java, R.array.hints_4), // 4
    Entry(5, FastButton::class.java, R.array.hints_5), // 5
    Entry(6, InTheDark::class.java, R.array.hints_6), // 6
    Entry(7, ExactSum::class.java, R.array.hints_7), // 7
    Entry(8, SliderStop::class.java, R.array.hints_8), // 8
    Entry(9, RunawayButton::class.java, R.array.hints_9), // 9
    Entry(10, PingPong::class.java, R.array.hints_10), // 10
    Entry(18, ShakePhone::class.java, R.array.hints_18), // 11
    Entry(19, NumberButton::class.java, R.array.hints_19), // 12
    Entry(37, MissingPiece::class.java, R.array.hints_37), // 13
    Entry(17, VolumeUp::class.java, R.array.hints_17), // 14
    Entry(11, StandUp::class.java, R.array.hints_11), // 15
    Entry(13, Padlock::class.java, R.array.hints_13), // 16
    Entry(12, HoldButton::class.java, R.array.hints_12), // 17
    Entry(16, Brightness::class.java, R.array.hints_16), // 18
    Entry(20, HandsOff::class.java, R.array.hints_20), // 19
    Entry(90, AroundTheScreen::class.java, R.array.hints_90), // 20
    Entry(23, Compass::class.java, R.array.hints_23), // 21
    Entry(15, Rhythm::class.java, R.array.hints_15), // 22
    Entry(34, LyingBar::class.java, R.array.hints_34), // 23
    Entry(24, BothButtons::class.java, R.array.hints_24), // 24
    Entry(26, Melody::class.java, R.array.hints_26), // 25
    Entry(28, SpiritLevel::class.java, R.array.hints_28), // 26
    Entry(22, StretchBar::class.java, R.array.hints_22), // 27
    Entry(14, Charger::class.java, R.array.hints_14), // 28
    Entry(74, CeilingButton::class.java, R.array.hints_74), // 29
    Entry(45, PianoKeys::class.java, R.array.hints_45), // 30
    Entry(42, HiddenBar::class.java, R.array.hints_42), // 31
    Entry(21, WavingHand::class.java, R.array.hints_21), // 32
    Entry(70, LongBrick::class.java, R.array.hints_70), // 33
    Entry(53, Umbrella::class.java, R.array.hints_53), // 34
    Entry(31, CopyPaste::class.java, R.array.hints_31), // 35
    Entry(62, PondReflection::class.java, R.array.hints_62), // 36
    Entry(27, RubberStamp::class.java, R.array.hints_27), // 37
    Entry(57, SlowSnail::class.java, R.array.hints_57), // 38
    Entry(33, GoBack::class.java, R.array.hints_33), // 39
    Entry(41, LeakyBar::class.java, R.array.hints_41), // 40
    Entry(91, ShoeLace::class.java, R.array.hints_91), // 41
    Entry(25, SpinPhone::class.java, R.array.hints_25), // 42
    Entry(56, Popcorn::class.java, R.array.hints_56), // 43
    Entry(63, Sticker::class.java, R.array.hints_63), // 44
    Entry(47, LinkedPieces::class.java, R.array.hints_47), // 45
    Entry(30, AirplaneMode::class.java, R.array.hints_30), // 46
    Entry(44, Seesaw::class.java, R.array.hints_44), // 47
    Entry(32, MinuteStrike::class.java, R.array.hints_32), // 48
    Entry(81, UsbKey::class.java, R.array.hints_81), // 49
    Entry(50, Hourglass::class.java, R.array.hints_50), // 50
    Entry(29, GameAsleep::class.java, R.array.hints_29), // 51
    Entry(59, MarbleHerding::class.java, R.array.hints_59), // 52
    Entry(46, Lullaby::class.java, R.array.hints_46), // 53
    Entry(52, NumberPadlock::class.java, R.array.hints_52), // 54
    Entry(39, TapeMeasure::class.java, R.array.hints_39), // 55
    Entry(54, CameraHole::class.java, R.array.hints_54), // 56
    Entry(43, SliceBar::class.java, R.array.hints_43), // 57
    Entry(68, BubbleWrap::class.java, R.array.hints_68), // 58
    Entry(38, KnockKnock::class.java, R.array.hints_38), // 59
    Entry(58, WrongClock::class.java, R.array.hints_58), // 60
    Entry(79, RubberBand::class.java, R.array.hints_79), // 61
    Entry(36, Weightless::class.java, R.array.hints_36), // 62
    Entry(40, OtherQueue::class.java, R.array.hints_40), // 63
    Entry(35, SecretSignals::class.java, R.array.hints_35), // 64
    Entry(65, MouseArrow::class.java, R.array.hints_65), // 65
    Entry(85, TwoZeros::class.java, R.array.hints_85), // 66
    Entry(92, BehindTheWall::class.java, R.array.hints_92), // 67
    Entry(49, PasswordStrength::class.java, R.array.hints_49), // 68
    Entry(64, VideoBar::class.java, R.array.hints_64), // 69
    Entry(66, SixFaces::class.java, R.array.hints_66), // 70
    Entry(75, FakeEnding::class.java, R.array.hints_75), // 71
    Entry(55, StepBack::class.java, R.array.hints_55), // 72
    Entry(80, FloatingPieces::class.java, R.array.hints_80), // 73
    Entry(78, ZipFastener::class.java, R.array.hints_78), // 74
    Entry(97, SleepingCat::class.java, R.array.hints_97), // 75
    Entry(69, Flashlight::class.java, R.array.hints_69), // 76
    Entry(61, PhoneCall::class.java, R.array.hints_61), // 77
    Entry(73, WrongOnPurpose::class.java, R.array.hints_73), // 78
    Entry(96, PouringGlasses::class.java, R.array.hints_96), // 79
    Entry(60, ZeroBasket::class.java, R.array.hints_60), // 80
    Entry(72, ShutEye::class.java, R.array.hints_72), // 81
    Entry(88, InfinityEight::class.java, R.array.hints_88), // 82
    Entry(48, ScratchCoat::class.java, R.array.hints_48), // 83
    Entry(83, AppShortcut::class.java, R.array.hints_83), // 84
    Entry(67, Plaster::class.java, R.array.hints_67), // 85
    Entry(84, AskForHelp::class.java, R.array.hints_84), // 86
    Entry(89, SafeCracking::class.java, R.array.hints_89), // 87
    Entry(51, DrawBar::class.java, R.array.hints_51), // 88
    Entry(94, GlowInTheDark::class.java, R.array.hints_94), // 89
    Entry(77, BlindSearch::class.java, R.array.hints_77), // 90
    Entry(76, UnlockedPadlock::class.java, R.array.hints_76), // 91
    Entry(86, PiggyBank::class.java, R.array.hints_86), // 92
    Entry(98, StuckButton::class.java, R.array.hints_98), // 93
    Entry(82, FarAwayBar::class.java, R.array.hints_82), // 94
    Entry(71, SwappedDigits::class.java, R.array.hints_71), // 95
    Entry(95, Toothpaste::class.java, R.array.hints_95), // 96
    Entry(93, GreasyPattern::class.java, R.array.hints_93), // 97
    Entry(87, OverflowingBar::class.java, R.array.hints_87), // 98
    Entry(99, NinetyNine::class.java, R.array.hints_99), // 99
    Entry(100, GrandFinale::class.java, R.array.hints_100) // 100
)

val LEVELS: List<Class<out Level>> = ENTRIES.map { it.level }

private val ENTRY_OF: Map<Class<out Level>, Entry> = ENTRIES.associateBy { it.level }

/** What the save and the texts know a level by: not the number the player sees. */
val Class<out Level>.id: Int get() = ENTRY_OF.getValue(this).id

/** The clues of a level, from the vaguest to the plainest; most of the first levels have only one. */
fun Class<out Level>.hints(context: Context): List<String> = context.resources.getStringArray(ENTRY_OF.getValue(this).hints).toList()

/** The sensors a level cannot be played without. */
private val NEEDED_SENSORS: Map<Class<out Level>, List<Int>> = mapOf(
    InTheDark::class.java to listOf(Sensor.TYPE_LIGHT),
    StandUp::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    ShakePhone::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    WavingHand::class.java to listOf(Sensor.TYPE_PROXIMITY),
    Compass::class.java to listOf(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_MAGNETIC_FIELD),
    SpinPhone::class.java to listOf(Sensor.TYPE_GYROSCOPE),
    RubberStamp::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    SpiritLevel::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Weightless::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    KnockKnock::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Lullaby::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Hourglass::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    CameraHole::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    PhoneCall::class.java to listOf(Sensor.TYPE_PROXIMITY, Sensor.TYPE_ACCELEROMETER),
    SixFaces::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    CeilingButton::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    FloatingPieces::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    PiggyBank::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    SafeCracking::class.java to listOf(Sensor.TYPE_ACCELEROMETER)
)

/** Whether this phone has what the level is played with. */
fun Class<out Level>.isPlayableOn(context: Context): Boolean {
    if ((this == SecretSignals::class.java || this == BlindSearch::class.java) && context.getSystemService<Vibrator>()?.hasVibrator() != true) {
        return false
    }
    // Before Android 11, nothing tells for sure that the player pulled the bars of the system down
    if (this == HiddenBar::class.java && Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
        return false
    }
    if (this == Flashlight::class.java && !context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)) {
        return false
    }
    // Whether a home screen shows shortcuts cannot be asked, but those that do let some be pinned too
    if (this == AppShortcut::class.java && (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1 || !ShortcutManagerCompat.isRequestPinShortcutSupported(context))) {
        return false
    }
    val sensors = context.getSystemService<SensorManager>()
    return NEEDED_SENSORS[this].orEmpty().all { sensors?.getDefaultSensor(it) != null }
}
