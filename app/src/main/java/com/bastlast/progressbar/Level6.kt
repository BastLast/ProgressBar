package com.bastlast.progressbar

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.view.View

/** Put the phone in the dark. */
class Level6 : SensorLevel(R.layout.activity_level6, Sensor.TYPE_LIGHT) {
    /** The light the darkness is compared with: the first one measured. */
    private var brightest = 0

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.values[0].toInt()
        if (brightest == 0) {
            brightest = (now * 1.2).toInt().coerceAtLeast(1)
        }
        filled = FULL - FULL * now / brightest
    }

    /** Measures the light again, for a game started in the dark. */
    fun add(view: View) {
        brightest = 0
    }
}
