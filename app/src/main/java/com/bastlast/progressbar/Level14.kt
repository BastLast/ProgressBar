package com.bastlast.progressbar

import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Bundle

/** Plug the phone in, then unplug it. */
class Level14 : Level(R.layout.activity_level14) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(100) {
            if (isPlugged()) {
                filled = HALF
            } else if (filled == HALF) {
                filled = FULL
            }
        }
    }

    private fun isPlugged(): Boolean =
        (registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) > 0

    private companion object {
        const val HALF = 50
    }
}
