package com.bastlast.progressbar

import android.os.Bundle
import android.provider.Settings

/** Turn the brightness of the screen up; who already has it at its highest first turns it down. */
class Level16 : Level(R.layout.activity_level16) {
    private var wasDim = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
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
