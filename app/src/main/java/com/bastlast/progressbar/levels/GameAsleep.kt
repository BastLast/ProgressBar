package com.bastlast.progressbar.levels

import android.os.Bundle
import android.os.SystemClock
import android.view.View
import com.bastlast.progressbar.R

/** Let the game sleep: the bar only fills while nobody is looking at it. */
class GameAsleep : Level(sign = R.string.sign29) {
    private var leftAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.TRANSLATION_Y, 3_600, 0f, -10f, 0f, 10f, 0f)
        leftAt = savedInstanceState?.getLong(LEFT_AT) ?: 0
    }

    override fun onStop() {
        super.onStop()
        leftAt = SystemClock.elapsedRealtime()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putLong(LEFT_AT, SystemClock.elapsedRealtime())
    }

    override fun onStart() {
        super.onStart()
        if (leftAt > 0) {
            filled = ((SystemClock.elapsedRealtime() - leftAt) * FULL / NAP_MS).coerceIn(0, FULL.toLong()).toInt()
        }
    }

    private companion object {
        const val LEFT_AT = "leftAt"
        const val NAP_MS = 5_000L
    }
}
