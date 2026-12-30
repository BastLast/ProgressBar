package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.PI

/** Spin the phone on the table, one full turn clockwise. */
class SpinPhone : SensorLevel(Sensor.TYPE_GYROSCOPE, sign = R.string.sign25) {
    private var turned = 0.0
    private var last = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.ROTATION, 4_000, 0f, 360f)
    }

    override fun onResume() {
        super.onResume()
        last = 0
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (last != 0L) {
            // The gyroscope counts anticlockwise, in radians per second
            turned = (turned - event.values[2] * (event.timestamp - last) / NANOSECONDS).coerceAtLeast(0.0)
            filled = (turned * FULL / (2 * PI)).toInt()
        }
        last = event.timestamp
    }

    private companion object {
        const val NANOSECONDS = 1e9
    }
}
