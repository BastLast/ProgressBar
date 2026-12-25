package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import com.bastlast.progressbar.R

/** Pass a hand over the top of the phone, several times: its proximity sensor counts them. */
class Level21 : SensorLevel(Sensor.TYPE_PROXIMITY, sign = R.string.sign21) {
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
