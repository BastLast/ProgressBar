package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorManager
import android.os.Bundle
import android.os.SystemClock
import kotlin.math.sqrt

/** Shake the phone, as the trembling number suggests. */
class ShakePhone : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private var lastShake = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        var side = 1
        every(60) {
            side = -side
            number.translationX = side * TREMBLING
        }
        every(200) { filled -= 1 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        val now = SystemClock.elapsedRealtime()
        if (sqrt(x * x + y * y + z * z) > SHAKEN && now - lastShake > BETWEEN_SHAKES_MS) {
            lastShake = now
            filled += 8
        }
    }

    private companion object {
        const val TREMBLING = 6f
        const val SHAKEN = 1.8f * SensorManager.GRAVITY_EARTH
        const val BETWEEN_SHAKES_MS = 120L
    }
}
