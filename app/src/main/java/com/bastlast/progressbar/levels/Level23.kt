package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.view.Surface
import android.widget.TextView
import com.bastlast.progressbar.R
import kotlin.math.abs

/** Point the top of the screen to the north, or to the south for who already faces north. */
class Level23 : SensorLevel(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_MAGNETIC_FIELD, sign = R.string.north) {
    private var gravity: FloatArray? = null
    private var magnet: FloatArray? = null
    private var target: Double? = null
    private var held = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(50) { compare() }
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            gravity = smooth(gravity, event.values)
        } else {
            magnet = smooth(magnet, event.values)
        }
    }

    private fun smooth(before: FloatArray?, now: FloatArray): FloatArray =
        before?.let { FloatArray(3) { axis -> it[axis] + (now[axis] - it[axis]) * SMOOTHING } } ?: now.copyOf(3)

    private fun compare() {
        val heading = heading() ?: return
        val goal = target ?: choose(heading).also { target = it }
        val away = abs((heading - goal + 540) % 360 - 180)

        // It has to stay there for a moment, so that turning past it is not enough
        held = if (away < CLOSE_ENOUGH) held + 1 else 0
        filled = if (held >= HELD_LONG_ENOUGH) FULL else ((180 - away) * (FULL - 1) / (180 - CLOSE_ENOUGH)).toInt().coerceAtMost(FULL - 1)
    }

    private fun choose(heading: Double): Double {
        val south = abs((heading + 180) % 360 - 180) < 60
        findViewById<TextView>(R.id.sign).setText(if (south) R.string.south else R.string.north)
        return if (south) 180.0 else 0.0
    }

    /** Where the top of the screen points, in degrees from the north. */
    private fun heading(): Double? {
        val turned = FloatArray(9)
        if (!SensorManager.getRotationMatrix(turned, null, gravity ?: return null, magnet ?: return null)) {
            return null
        }
        val (x, y) = when (window.decorView.display?.rotation) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val held = FloatArray(9)
        SensorManager.remapCoordinateSystem(turned, x, y, held)
        return (Math.toDegrees(SensorManager.getOrientation(held, FloatArray(3))[0].toDouble()) + 360) % 360
    }

    private companion object {
        const val SMOOTHING = 0.2f
        const val CLOSE_ENOUGH = 12.0
        const val HELD_LONG_ENOUGH = 16
    }
}
