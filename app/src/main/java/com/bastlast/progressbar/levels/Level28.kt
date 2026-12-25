package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.abs

/** Keep the phone perfectly flat: the bubble of a spirit level has to stay in its middle. */
class Level28 : SensorLevel(Sensor.TYPE_ACCELEROMETER, controls = R.layout.spirit_level) {
    private var flat = false
    private val bubble by lazy { findViewById<View>(R.id.bubble) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(50) { filled += if (flat) 2 else -5 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        flat = z > 0 && abs(x) < FLAT && abs(y) < FLAT

        // Held in landscape, the width of the screen is the length of the phone; a bubble goes up
        val span = (bubble.parent as View).width * 0.45f
        bubble.translationX = (y / 9.81f * SENSITIVITY).coerceIn(-1f, 1f) * -span
    }

    private companion object {
        const val FLAT = 0.45f
        const val SENSITIVITY = 3f
    }
}
