package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import kotlin.math.abs

/** The bar lies: it is already full. Push its end back to the start, without letting go. */
class LyingBar : Level() {
    private var left = FULL
    private var pushing = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.progress = FULL
    }

    /** Followed for the whole screen: the bar is much thinner than a finger. */
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> pushing = isOnTheEnd(event)
            MotionEvent.ACTION_MOVE -> if (pushing) push(event)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> letGo()
        }
        return super.dispatchTouchEvent(event)
    }

    private fun isOnTheEnd(event: MotionEvent): Boolean {
        val reach = REACH_DP * resources.displayMetrics.density
        val place = IntArray(2).also(bar::getLocationOnScreen)
        return abs(event.rawX - place[0] - bar.width) < reach && abs(event.rawY - place[1] - bar.height / 2f) < reach
    }

    private fun push(event: MotionEvent) {
        val start = IntArray(2).also(bar::getLocationOnScreen)[0]
        left = ((event.rawX - start) * FULL / bar.width).toInt().coerceIn(0, left)
        bar.progress = left
        if (left <= ALMOST_EMPTY) {
            pushing = false
            filled = FULL
        }
    }

    private fun letGo() {
        if (pushing && left < FULL) {
            left = FULL
            bar.setProgress(FULL, true)
            shake()
        }
        pushing = false
    }

    private companion object {
        const val REACH_DP = 56
        const val ALMOST_EMPTY = 2
    }
}
