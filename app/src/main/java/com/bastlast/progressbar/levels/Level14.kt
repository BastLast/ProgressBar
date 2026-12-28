package com.bastlast.progressbar.levels

import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/** Plug the phone in, then unplug it. */
class Level14 : Level(R.layout.plug) {
    /** A charger, with its cable. */
    override val needsAnObject = true

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Along the prongs, as if looking for the socket
        val plug = findViewById<View>(R.id.plug)
        idle(plug, View.TRANSLATION_X, NUDGE_MS, 0f, NUDGE_PX, 0f)
        idle(plug, View.TRANSLATION_Y, NUDGE_MS, 0f, -NUDGE_PX, 0f)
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
        const val NUDGE_MS = 1_400L
        const val NUDGE_PX = 12f
    }
}
