package com.bastlast.progressbar

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.annotation.LayoutRes
import androidx.core.content.getSystemService

/** A level played with sensors of the phone, listened to only while it is on screen. */
abstract class SensorLevel(@LayoutRes layout: Int, private vararg val types: Int) : Level(layout), SensorEventListener {
    private val sensors by lazy { getSystemService<SensorManager>() }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    override fun onResume() {
        super.onResume()
        types.forEach { type ->
            sensors?.getDefaultSensor(type)?.let { sensors?.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
        }
    }

    override fun onPause() {
        super.onPause()
        sensors?.unregisterListener(this)
    }
}
