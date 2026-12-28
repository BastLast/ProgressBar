package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.View
import kotlin.math.sqrt

/**
 * Let the phone weigh nothing, as its floating number suggests. The falls add up, so a few tiny throws are
 * enough: nobody should have to throw their phone high.
 */
class Level36 : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private var lastEvent = 0L
    private var fallen = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idle(number, View.ROTATION, FLOATING_MS, 0f, TILT, 0f, -TILT, 0f)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        val elapsed = (event.timestamp - lastEvent) / 1_000_000
        lastEvent = event.timestamp
        if (sqrt(x * x + y * y + z * z) < WEIGHTLESS) {
            fallen += elapsed.coerceIn(0, LONGEST_STEP_MS)
            filled = (fallen * FULL / FALL_MS).toInt()
        }
    }

    private companion object {
        const val WEIGHTLESS = 3f
        const val FALL_MS = 300L
        const val LONGEST_STEP_MS = 40L
        const val TILT = 8f
        const val FLOATING_MS = 2_800L
    }
}
