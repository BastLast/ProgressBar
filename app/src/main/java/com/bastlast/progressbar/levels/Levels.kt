package com.bastlast.progressbar.levels

import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Build
import android.os.Vibrator
import androidx.core.content.getSystemService
import com.bastlast.progressbar.R

/**
 * Every level, in the order they are played. A level keeps for ever the number it was born with, that of its
 * class: the save and the hints go by it, so that levels can be moved or slipped in between two versions.
 * Some need a number of their own: 60 has a zero, 52 and 71 have two different digits, 71 has no zero.
 */
val LEVELS: List<Class<out Level>> = listOf(
    Level1::class.java, Level2::class.java, Level3::class.java, Level4::class.java, Level5::class.java,
    Level6::class.java, Level7::class.java, Level8::class.java, Level9::class.java, Level10::class.java,
    Level18::class.java, Level19::class.java, Level37::class.java, Level17::class.java, Level11::class.java,
    Level13::class.java, Level12::class.java, Level16::class.java, Level20::class.java, Level23::class.java,
    Level15::class.java, Level34::class.java, Level24::class.java, Level26::class.java, Level28::class.java,
    Level22::class.java, Level14::class.java, Level42::class.java, Level21::class.java, Level53::class.java,
    Level31::class.java, Level62::class.java, Level27::class.java, Level33::class.java, Level41::class.java,
    Level91::class.java, Level25::class.java, Level63::class.java, Level30::class.java, Level44::class.java,
    Level32::class.java, Level81::class.java, Level29::class.java, Level46::class.java, Level52::class.java,
    Level54::class.java, Level43::class.java, Level38::class.java, Level58::class.java, Level50::class.java,
    Level35::class.java, Level36::class.java, Level65::class.java, Level85::class.java, Level97::class.java,
    Level71::class.java, Level69::class.java, Level61::class.java, Level72::class.java, Level60::class.java
)

/** The number a level was born with, that of its class. */
val Class<out Level>.birth: Int get() = simpleName.removePrefix("Level").toInt()

/** The clues of a level, from the vaguest to the plainest; the first levels have only one. */
fun Class<out Level>.hints(context: Context): List<String> {
    val own = OWN_HINTS[birth] ?: return listOf(context.resources.getStringArray(R.array.hints)[birth - 1])
    return context.resources.getStringArray(own).toList()
}

private val OWN_HINTS = mapOf(
    37 to R.array.hints_37, 38 to R.array.hints_38, 41 to R.array.hints_41, 42 to R.array.hints_42,
    43 to R.array.hints_43, 44 to R.array.hints_44, 46 to R.array.hints_46, 50 to R.array.hints_50,
    52 to R.array.hints_52, 53 to R.array.hints_53, 54 to R.array.hints_54, 58 to R.array.hints_58,
    60 to R.array.hints_60, 61 to R.array.hints_61, 62 to R.array.hints_62, 63 to R.array.hints_63,
    65 to R.array.hints_65, 69 to R.array.hints_69, 71 to R.array.hints_71, 72 to R.array.hints_72,
    81 to R.array.hints_81, 85 to R.array.hints_85, 91 to R.array.hints_91, 97 to R.array.hints_97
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
    Level61::class.java to listOf(Sensor.TYPE_PROXIMITY, Sensor.TYPE_ACCELEROMETER)
)

/** Whether this phone has what the level is played with. */
fun Class<out Level>.isPlayableOn(context: Context): Boolean {
    if (this == Level35::class.java && context.getSystemService<Vibrator>()?.hasVibrator() != true) {
        return false
    }
    // Before Android 11, nothing tells for sure that the player pulled the bars of the system down
    if (this == Level42::class.java && Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
        return false
    }
    if (this == Level69::class.java && !context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)) {
        return false
    }
    val sensors = context.getSystemService<SensorManager>()
    return NEEDED_SENSORS[this].orEmpty().all { sensors?.getDefaultSensor(it) != null }
}
