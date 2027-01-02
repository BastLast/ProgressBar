package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Bundle
import android.view.WindowManager
import androidx.annotation.LayoutRes
import androidx.annotation.StringRes
import androidx.core.content.getSystemService

/** A level played with sensors of the phone, listened to only while it is on screen. */
abstract class SensorLevel(
    private vararg val types: Int,
    @LayoutRes controls: Int = 0,
    @StringRes sign: Int = 0
) : Level(controls, sign), SensorEventListener {
    private val sensors by lazy { getSystemService<SensorManager>() }

    /** Nobody touches the screen: it must not go out. */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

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
