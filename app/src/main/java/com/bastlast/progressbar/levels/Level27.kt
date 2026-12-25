package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle

/** Lay the phone on its face: its number is written the way it reads from behind. */
class Level27 : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private var faceDown = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.scaleX = -1f
        every(50) { filled += if (faceDown) 3 else -3 }
    }

    override fun onSensorChanged(event: SensorEvent) {
        faceDown = event.values[2] < FACE_DOWN
    }

    private companion object {
        const val FACE_DOWN = -8.5f
    }
}
