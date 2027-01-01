package com.bastlast.progressbar.levels

import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.sin

/**
 * The bar lies: it is already full. Push its end back to the start, without letting go.
 *
 * HARDCORE: it pushes back as soon as the finger slows down, and once empty it lies again, from its other end. Whoever
 * lets go, or lets it slip, falls.
 */
class LyingBar : Level() {
    private var left = FULL
    private var pushing = false

    /** In the hard version: whether it is pushed from its other end, and when the finger last moved. */
    private var isBackwards = false
    private var movedAt = 0L

    override val fuse = 20

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.progress = FULL
        if (isHard) every(FRAME_MS) { resist() }
    }

    /** It gives way to a finger that goes on, no more. */
    private fun resist() {
        if (!pushing || SystemClock.uptimeMillis() - movedAt < PATIENT_MS) return
        slip(PUSHES_BACK * FRAME_MS / 1_000f)
    }

    private var slipped = 0f

    private fun slip(far: Float) {
        slipped += far
        bar.progress = (left + slipped).toInt().coerceAtMost(FULL)
        bar.translationY = sin(slipped * 9) * 3
        if (slipped > SLIPS) {
            pushing = false
            fall()
        }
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
        return abs(event.rawX - place[0] - if (isBackwards) 0 else bar.width) < reach && abs(event.rawY - place[1] - bar.height / 2f) < reach
    }

    private fun push(event: MotionEvent) {
        val start = IntArray(2).also(bar::getLocationOnScreen)[0]
        val before = left
        val share = ((event.rawX - start) * FULL / bar.width).toInt()
        left = (if (isBackwards) FULL - share else share).coerceIn(0, left)
        if (left < before) {
            movedAt = SystemClock.uptimeMillis()
            slipped = 0f
            bar.translationY = 0f
        }
        if (!isHard || slipped == 0f) bar.progress = left
        if (left <= ALMOST_EMPTY) {
            pushing = false
            if (isHard && !isBackwards) {
                lieAgain()
                return
            }
            filled = FULL
        }
    }

    private fun lieAgain() {
        isBackwards = true
        left = FULL
        bar.scaleX = -1f
        bar.setProgress(FULL, true)
        bar.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        play(Sound.DROP)
    }

    private fun letGo() {
        if (isHard) {
            if (pushing && left < FULL) fall()
            pushing = false
            return
        }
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

        /** In hundredths of the bar: how much of it comes back in a second, and how much is too much; and the rest it bears. */
        const val PUSHES_BACK = 30f
        const val SLIPS = 15f
        const val PATIENT_MS = 90L
    }
}
