package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.view.View
import kotlin.math.sqrt

/**
 * Let the phone weigh nothing, as its floating number suggests: lowered all at once, without ever leaving the
 * hand. The falls add up, so a few short ones are enough: nobody should have to throw their phone.
 */
class Weightless : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private var lastEvent = 0L
    private val falls = Falls()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idle(number, View.ROTATION, FLOATING_MS, 0f, TILT, 0f, -TILT, 0f)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        val elapsed = if (lastEvent == 0L) 0 else (event.timestamp - lastEvent) / 1_000_000
        lastEvent = event.timestamp
        falls.feel(sqrt(x * x + y * y + z * z), elapsed.coerceIn(0, LONGEST_STEP_MS))
        filled = (falls.total * FULL / FALL_MS).toInt()
    }

    private companion object {
        const val FALL_MS = 300L
        const val LONGEST_STEP_MS = 40L
        const val TILT = 8f
        const val FLOATING_MS = 2_800L
    }
}

/** Adds up the time spent weighing less than half of one's weight. */
class Falls {
    private var current = 0L

    /** In milliseconds. */
    var total = 0L
        private set

    /** Told the [force] felt, in m/s², for the last [milliseconds]. */
    fun feel(force: Float, milliseconds: Long) {
        if (force >= WEIGHTLESS) {
            current = 0
            return
        }
        current += milliseconds
        // Shaking crosses this too, but never for long
        if (current > SHORTEST_MS) {
            total += milliseconds
        }
    }

    private companion object {
        const val WEIGHTLESS = SensorManager.GRAVITY_EARTH / 2
        const val SHORTEST_MS = 30L
    }
}
