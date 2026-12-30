package com.bastlast.progressbar.levels

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/** Put the phone in the dark. */
class InTheDark : SensorLevel(Sensor.TYPE_LIGHT, sign = R.string.sign6) {
    /** The light the darkness is compared with: the first one measured. */
    private var brightest = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.ROTATION, 4_000, 0f, 10f, 0f, -10f, 0f)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val now = event.values[0].toInt()
        brightest = maxOf(brightest, (now * 1.2).toInt())

        // Someone already in the dark has to see the light first
        filled = if (brightest < SOME_LIGHT) 0 else FULL - FULL * now / brightest
    }

    override fun onResume() {
        super.onResume()

        // Measured again each time, for a game first opened in the dark
        brightest = 0
    }

    private companion object {
        const val SOME_LIGHT = 4
    }
}
