package com.bastlast.progressbar.levels

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Vibrator
import androidx.core.content.getSystemService

/** Every level, in the order they are played. */
val LEVELS: List<Class<out Level>> = listOf(
    Level1::class.java, Level2::class.java, Level3::class.java, Level4::class.java, Level5::class.java,
    Level6::class.java, Level7::class.java, Level8::class.java, Level9::class.java, Level10::class.java,
    Level11::class.java, Level12::class.java, Level13::class.java, Level14::class.java, Level15::class.java,
    Level16::class.java, Level17::class.java, Level18::class.java, Level19::class.java, Level20::class.java,
    Level21::class.java, Level22::class.java, Level23::class.java, Level24::class.java, Level25::class.java,
    Level26::class.java, Level27::class.java, Level28::class.java, Level29::class.java, Level30::class.java,
    Level31::class.java, Level32::class.java, Level33::class.java, Level34::class.java, Level35::class.java,
    Level36::class.java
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
    Level36::class.java to listOf(Sensor.TYPE_ACCELEROMETER)
)

/** Whether this phone has what the level is played with. */
fun Class<out Level>.isPlayableOn(context: Context): Boolean {
    if (this == Level35::class.java && context.getSystemService<Vibrator>()?.hasVibrator() != true) {
        return false
    }
    val sensors = context.getSystemService<SensorManager>()
    return NEEDED_SENSORS[this].orEmpty().all { sensors?.getDefaultSensor(it) != null }
}
