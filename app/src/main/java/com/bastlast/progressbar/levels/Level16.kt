package com.bastlast.progressbar.levels

import android.os.Bundle
import android.provider.Settings
import android.view.View
import com.bastlast.progressbar.R

/** Turn the brightness of the screen up; who already has it at its highest first turns it down. */
class Level16 : Level(sign = R.string.sign16) {
    private var wasDim = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.ROTATION, 12_000, 0f, 360f)
        every(100) {
            val brightness = Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS, 0) / 2
            wasDim = wasDim || brightness < DIM
            filled = if (wasDim) brightness else brightness.coerceAtMost(FULL - 1)
        }
    }

    private companion object {
        const val DIM = 80
    }
}
