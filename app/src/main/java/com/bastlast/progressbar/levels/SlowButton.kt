package com.bastlast.progressbar.levels

import android.os.Bundle
import android.os.SystemClock
import android.view.View
import com.bastlast.progressbar.R
import kotlin.random.Random

/**
 * Press slowly: the button goes out, and has to be left alone until it is lit again.
 *
 * HARDCORE: nobody knows when, and it is lit all at once.
 */
class SlowButton : Level(R.layout.one_button) {
    private val button: View by lazy { findViewById(R.id.button) }
    private var litAt = 0L
    private var dimmed = PATIENCE_MS
    private val pause get() = hard(PATIENCE_MS, Random.nextLong(600, 2_200))
    override val fuse = 25

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(FRAME_MS, ::light)
    }

    override fun press(view: View) {
        val now = SystemClock.uptimeMillis()
        if (now < litAt) fail() else filled += 20
        dimmed = pause
        litAt = now + dimmed
    }

    /** By the clock of the level and not by an animation: Android lets the player turn those off. */
    private fun light() {
        val left = (litAt - SystemClock.uptimeMillis()).coerceIn(0, dimmed)
        button.alpha = 1 - 0.75f * if (isHard && left > 0) 1f else left.toFloat() / dimmed
    }

    private companion object {
        const val PATIENCE_MS = 900L
    }
}
