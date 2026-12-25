package com.bastlast.progressbar

import android.hardware.Sensor
import android.hardware.SensorEvent

/** Pass a hand over the top of the phone, several times: its proximity sensor counts them. */
class Level21 : SensorLevel(R.layout.activity_level21, Sensor.TYPE_PROXIMITY) {
    private var covered = false

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.values[0] < minOf(event.sensor.maximumRange, NEAR_CM)
        if (now && !covered) {
            filled += 20
        }
        covered = now
    }

    private companion object {
        const val NEAR_CM = 5f
    }
}
