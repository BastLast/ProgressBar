package com.bastlast.progressbar.levels

import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Build
import android.os.Vibrator
import androidx.core.content.getSystemService
import androidx.core.content.pm.ShortcutManagerCompat
import com.bastlast.progressbar.R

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
private val LEVELS_AND_IDS: List<Pair<Int, Class<out Level>>> = listOf(
    // id to level, then its place
    1 to OneButton::class.java, // 1
    2 to TwoButtons::class.java, // 2
    3 to SlowButton::class.java, // 3
    4 to RollingBall::class.java, // 4
    5 to FastButton::class.java, // 5
    6 to InTheDark::class.java, // 6
    7 to ExactSum::class.java, // 7
    8 to SliderStop::class.java, // 8
    9 to RunawayButton::class.java, // 9
    10 to PingPong::class.java, // 10
    18 to ShakePhone::class.java, // 11
    19 to NumberButton::class.java, // 12
    37 to MissingPiece::class.java, // 13
    17 to VolumeUp::class.java, // 14
    11 to StandUp::class.java, // 15
    13 to Padlock::class.java, // 16
    12 to HoldButton::class.java, // 17
    16 to Brightness::class.java, // 18
    20 to HandsOff::class.java, // 19
    90 to AroundTheScreen::class.java, // 20
    23 to Compass::class.java, // 21
    15 to Rhythm::class.java, // 22
    34 to LyingBar::class.java, // 23
    24 to BothButtons::class.java, // 24
    26 to Melody::class.java, // 25
    28 to SpiritLevel::class.java, // 26
    22 to StretchBar::class.java, // 27
    14 to Charger::class.java, // 28
    74 to CeilingButton::class.java, // 29
    45 to PianoKeys::class.java, // 30
    42 to HiddenBar::class.java, // 31
    21 to WavingHand::class.java, // 32
    70 to LongBrick::class.java, // 33
    53 to Umbrella::class.java, // 34
    31 to CopyPaste::class.java, // 35
    62 to PondReflection::class.java, // 36
    27 to RubberStamp::class.java, // 37
    57 to SlowSnail::class.java, // 38
    33 to GoBack::class.java, // 39
    41 to LeakyBar::class.java, // 40
    91 to ShoeLace::class.java, // 41
    25 to SpinPhone::class.java, // 42
    56 to Popcorn::class.java, // 43
    63 to Sticker::class.java, // 44
    47 to LinkedPieces::class.java, // 45
    30 to AirplaneMode::class.java, // 46
    44 to Seesaw::class.java, // 47
    32 to MinuteStrike::class.java, // 48
    81 to UsbKey::class.java, // 49
    50 to Hourglass::class.java, // 50
    29 to GameAsleep::class.java, // 51
    59 to MarbleHerding::class.java, // 52
    46 to Lullaby::class.java, // 53
    52 to NumberPadlock::class.java, // 54
    39 to TapeMeasure::class.java, // 55
    54 to CameraHole::class.java, // 56
    43 to SliceBar::class.java, // 57
    68 to BubbleWrap::class.java, // 58
    38 to KnockKnock::class.java, // 59
    58 to WrongClock::class.java, // 60
    79 to RubberBand::class.java, // 61
    36 to Weightless::class.java, // 62
    40 to OtherQueue::class.java, // 63
    35 to SecretSignals::class.java, // 64
    65 to MouseArrow::class.java, // 65
    85 to TwoZeros::class.java, // 66
    92 to BehindTheWall::class.java, // 67
    49 to PasswordStrength::class.java, // 68
    64 to VideoBar::class.java, // 69
    66 to SixFaces::class.java, // 70
    75 to FakeEnding::class.java, // 71
    55 to StepBack::class.java, // 72
    80 to FloatingPieces::class.java, // 73
    78 to ZipFastener::class.java, // 74
    97 to SleepingCat::class.java, // 75
    69 to Flashlight::class.java, // 76
    61 to PhoneCall::class.java, // 77
    73 to WrongOnPurpose::class.java, // 78
    96 to PouringGlasses::class.java, // 79
    60 to ZeroBasket::class.java, // 80
    72 to ShutEye::class.java, // 81
    88 to InfinityEight::class.java, // 82
    48 to ScratchCoat::class.java, // 83
    83 to AppShortcut::class.java, // 84
    67 to Plaster::class.java, // 85
    84 to AskForHelp::class.java, // 86
    89 to SafeCracking::class.java, // 87
    51 to DrawBar::class.java, // 88
    94 to GlowInTheDark::class.java, // 89
    77 to BlindSearch::class.java, // 90
    76 to UnlockedPadlock::class.java, // 91
    86 to PiggyBank::class.java, // 92
    98 to StuckButton::class.java, // 93
    82 to FarAwayBar::class.java, // 94
    71 to SwappedDigits::class.java, // 95
    95 to Toothpaste::class.java, // 96
    93 to GreasyPattern::class.java, // 97
    87 to OverflowingBar::class.java, // 98
    99 to NinetyNine::class.java, // 99
    100 to GrandFinale::class.java // 100
)

val LEVELS: List<Class<out Level>> = LEVELS_AND_IDS.map { it.second }

private val IDS: Map<Class<out Level>, Int> = LEVELS_AND_IDS.associate { (id, level) -> level to id }

/** What the save and the texts know a level by: not the number the player sees. */
val Class<out Level>.birth: Int get() = IDS.getValue(this)

/** The clues of a level, from the vaguest to the plainest; most of the first levels have only one. */
fun Class<out Level>.hints(context: Context): List<String> {
    val own = OWN_HINTS[birth] ?: return listOf(context.resources.getStringArray(R.array.hints)[birth - 1])
    return context.resources.getStringArray(own).toList()
}

private val OWN_HINTS = mapOf(
    27 to R.array.hints_27,
    30 to R.array.hints_30,
    37 to R.array.hints_37, 38 to R.array.hints_38, 39 to R.array.hints_39, 40 to R.array.hints_40,
    41 to R.array.hints_41, 42 to R.array.hints_42, 43 to R.array.hints_43, 44 to R.array.hints_44,
    45 to R.array.hints_45, 46 to R.array.hints_46, 47 to R.array.hints_47, 48 to R.array.hints_48,
    49 to R.array.hints_49, 50 to R.array.hints_50, 51 to R.array.hints_51, 52 to R.array.hints_52,
    53 to R.array.hints_53, 54 to R.array.hints_54, 55 to R.array.hints_55, 56 to R.array.hints_56,
    57 to R.array.hints_57, 58 to R.array.hints_58, 59 to R.array.hints_59, 60 to R.array.hints_60,
    61 to R.array.hints_61, 62 to R.array.hints_62, 63 to R.array.hints_63, 64 to R.array.hints_64,
    65 to R.array.hints_65, 66 to R.array.hints_66, 67 to R.array.hints_67, 68 to R.array.hints_68,
    69 to R.array.hints_69, 70 to R.array.hints_70, 71 to R.array.hints_71, 72 to R.array.hints_72,
    73 to R.array.hints_73, 74 to R.array.hints_74, 75 to R.array.hints_75, 76 to R.array.hints_76,
    77 to R.array.hints_77, 78 to R.array.hints_78, 79 to R.array.hints_79, 80 to R.array.hints_80,
    81 to R.array.hints_81, 82 to R.array.hints_82, 83 to R.array.hints_83, 84 to R.array.hints_84,
    85 to R.array.hints_85, 86 to R.array.hints_86, 87 to R.array.hints_87, 88 to R.array.hints_88,
    89 to R.array.hints_89, 90 to R.array.hints_90, 91 to R.array.hints_91, 92 to R.array.hints_92,
    93 to R.array.hints_93, 94 to R.array.hints_94, 95 to R.array.hints_95, 96 to R.array.hints_96,
    97 to R.array.hints_97, 98 to R.array.hints_98, 99 to R.array.hints_99, 100 to R.array.hints_100
)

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
