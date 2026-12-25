package com.bastlast.progressbar

import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorManager
import androidx.core.content.getSystemService
import java.io.IOException

/** Every level, in the order they are played. */
val LEVELS: List<Class<out Level>> = listOf(
    Level1::class.java, Level2::class.java, Level3::class.java, Level4::class.java, Level5::class.java,
    Level6::class.java, Level7::class.java, Level8::class.java, Level9::class.java, Level10::class.java,
    Level11::class.java, Level12::class.java, Level13::class.java, Level14::class.java, Level15::class.java,
    Level16::class.java, Level17::class.java, Level18::class.java, Level19::class.java, Level20::class.java,
    Level21::class.java, Level22::class.java, Level23::class.java, Level24::class.java, Level25::class.java,
    Level26::class.java, Level27::class.java, Level28::class.java, Level29::class.java, Level30::class.java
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
    Level28::class.java to listOf(Sensor.TYPE_ACCELEROMETER)
)

/** The level reached, kept in the same file since the first version so nobody starts over. */
object Progress {
    private const val FILE = "save"

    fun currentLevel(context: Context): Int = try {
        context.openFileInput(FILE).bufferedReader().use { it.readText().trim().toInt() }
    } catch (_: IOException) {
        1
    } catch (_: NumberFormatException) {
        1
    }

    fun save(context: Context, level: Int) {
        context.openFileOutput(FILE, Context.MODE_PRIVATE).use { it.write(level.toString().toByteArray()) }
    }

    /**
     * The screen of a level, or the end of the game once they are all done. A level whose sensor this phone
     * does not have gives way to the next one, so nobody stays stuck.
     */
    fun screenOf(context: Context, level: Int): Intent {
        val sensors = context.getSystemService<SensorManager>()
        val playable = LEVELS.drop(level - 1).firstOrNull { screen ->
            NEEDED_SENSORS[screen].orEmpty().all { sensors?.getDefaultSensor(it) != null }
        }
        return Intent(context, playable ?: Tempend::class.java)
    }
}
