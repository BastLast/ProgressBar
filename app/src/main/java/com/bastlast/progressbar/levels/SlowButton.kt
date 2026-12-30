package com.bastlast.progressbar.levels

import android.os.SystemClock
import android.view.View
import com.bastlast.progressbar.R

/** Press slowly: the button goes out, and has to be left alone until it is lit again. */
class SlowButton : Level(R.layout.one_button) {
    private var litAt = 0L

    override fun press(view: View) {
        val now = SystemClock.uptimeMillis()
        if (now < litAt) fail() else filled += 20
        litAt = now + PATIENCE_MS
        view.animate().cancel()
        view.alpha = 0.25f
        view.animate().alpha(1f).setDuration(PATIENCE_MS)
    }

    private companion object {
        const val PATIENCE_MS = 900L
    }
}
