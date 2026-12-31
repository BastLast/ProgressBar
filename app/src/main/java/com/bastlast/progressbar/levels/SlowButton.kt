package com.bastlast.progressbar.levels

import android.os.Bundle
import android.os.SystemClock
import android.view.View
import com.bastlast.progressbar.R

/** Press slowly: the button goes out, and has to be left alone until it is lit again. */
class SlowButton : Level(R.layout.one_button) {
    private val button: View by lazy { findViewById(R.id.button) }
    private var litAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(FRAME_MS, ::light)
    }

    override fun press(view: View) {
        val now = SystemClock.uptimeMillis()
        if (now < litAt) fail() else filled += 20
        litAt = now + PATIENCE_MS
    }

    /** By the clock of the level and not by an animation: Android lets the player turn those off. */
    private fun light() {
        val left = (litAt - SystemClock.uptimeMillis()).coerceIn(0, PATIENCE_MS)
        button.alpha = 1 - 0.75f * left / PATIENCE_MS
    }

    private companion object {
        const val PATIENCE_MS = 900L
    }
}
