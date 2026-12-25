package com.bastlast.progressbar

import android.hardware.Sensor
import android.hardware.SensorEvent

/** Tilt the phone until it stands up. */
class Level11 : SensorLevel(R.layout.activity_level11, Sensor.TYPE_ACCELEROMETER) {
    override fun onSensorChanged(event: SensorEvent) {
        filled = (event.values[1] * FULL / STANDING).toInt()
    }

    private companion object {
        /** A little under gravity (9.81), which a phone held still never goes past. */
        const val STANDING = 9.3f
    }
}
