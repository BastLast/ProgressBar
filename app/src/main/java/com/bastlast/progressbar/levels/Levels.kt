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
 * Every level, in the order they are played. A level keeps for ever the number it was born with, that of its
 * class: the save and the hints go by it, so that levels can be moved or slipped in between two versions.
 * Some need a number of their own: 60 has a zero, 68 a digit with a loop, 52 has two different digits, 71 can only
 * be the 95th, which lacks its own 5 to reach 100, 50 is halfway, 99 and 100 are the last two.
 */
val LEVELS: List<Class<out Level>> = listOf(
    Level1::class.java, Level2::class.java, Level3::class.java, Level4::class.java, Level5::class.java, // 1 to 5
    Level6::class.java, Level7::class.java, Level8::class.java, Level9::class.java, Level10::class.java, // 6 to 10
    Level18::class.java, Level19::class.java, Level37::class.java, Level17::class.java, Level11::class.java, // 11 to 15
    Level13::class.java, Level12::class.java, Level16::class.java, Level20::class.java, Level90::class.java, // 16 to 20
    Level23::class.java, Level15::class.java, Level34::class.java, Level24::class.java, Level26::class.java, // 21 to 25
    Level28::class.java, Level22::class.java, Level14::class.java, Level74::class.java, Level45::class.java, // 26 to 30
    Level42::class.java, Level21::class.java, Level70::class.java, Level53::class.java, Level31::class.java, // 31 to 35
    Level62::class.java, Level27::class.java, Level57::class.java, Level33::class.java, Level41::class.java, // 36 to 40
    Level91::class.java, Level25::class.java, Level56::class.java, Level63::class.java, Level47::class.java, // 41 to 45
    Level30::class.java, Level44::class.java, Level32::class.java, Level81::class.java, Level50::class.java, // 46 to 50
    Level29::class.java, Level59::class.java, Level46::class.java, Level52::class.java, Level39::class.java, // 51 to 55
    Level54::class.java, Level43::class.java, Level68::class.java, Level38::class.java, Level58::class.java, // 56 to 60
    Level79::class.java, Level36::class.java, Level40::class.java, Level35::class.java, Level65::class.java, // 61 to 65
    Level85::class.java, Level92::class.java, Level49::class.java, Level64::class.java, Level66::class.java, // 66 to 70
    Level75::class.java, Level55::class.java, Level80::class.java, Level78::class.java, Level97::class.java, // 71 to 75
    Level69::class.java, Level61::class.java, Level73::class.java, Level96::class.java, Level60::class.java, // 76 to 80
    Level72::class.java, Level88::class.java, Level48::class.java, Level83::class.java, Level67::class.java, // 81 to 85
    Level84::class.java, Level89::class.java, Level51::class.java, Level94::class.java, Level77::class.java, // 86 to 90
    Level76::class.java, Level86::class.java, Level98::class.java, Level82::class.java, Level71::class.java, // 91 to 95
    Level95::class.java, Level93::class.java, Level87::class.java, Level99::class.java, Level100::class.java // 96 to 100
)

/** The number a level was born with, that of its class. */
val Class<out Level>.birth: Int get() = simpleName.removePrefix("Level").toInt()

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
    Level6::class.java to listOf(Sensor.TYPE_LIGHT),
    Level11::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level18::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level21::class.java to listOf(Sensor.TYPE_PROXIMITY),
    Level23::class.java to listOf(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_MAGNETIC_FIELD),
    Level25::class.java to listOf(Sensor.TYPE_GYROSCOPE),
    Level27::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level28::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level36::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level38::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level46::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level50::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level54::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level61::class.java to listOf(Sensor.TYPE_PROXIMITY, Sensor.TYPE_ACCELEROMETER),
    Level66::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level74::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level80::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level86::class.java to listOf(Sensor.TYPE_ACCELEROMETER),
    Level89::class.java to listOf(Sensor.TYPE_ACCELEROMETER)
)

/** Whether this phone has what the level is played with. */
fun Class<out Level>.isPlayableOn(context: Context): Boolean {
    if ((this == Level35::class.java || this == Level77::class.java) && context.getSystemService<Vibrator>()?.hasVibrator() != true) {
        return false
    }
    // Before Android 11, nothing tells for sure that the player pulled the bars of the system down
    if (this == Level42::class.java && Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
        return false
    }
    if (this == Level69::class.java && !context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)) {
        return false
    }
    // Whether a home screen shows shortcuts cannot be asked, but those that do let some be pinned too
    if (this == Level83::class.java && (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1 || !ShortcutManagerCompat.isRequestPinShortcutSupported(context))) {
        return false
    }
    val sensors = context.getSystemService<SensorManager>()
    return NEEDED_SENSORS[this].orEmpty().all { sensors?.getDefaultSensor(it) != null }
}
