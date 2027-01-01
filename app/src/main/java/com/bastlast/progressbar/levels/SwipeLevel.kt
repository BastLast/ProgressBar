package com.bastlast.progressbar.levels

import android.graphics.PointF
import android.view.MotionEvent
import kotlin.math.abs

/** A level played by swiping, anywhere on the screen: its scene tells it what the finger does. */
abstract class SwipeLevel : Level() {
    private var start: PointF? = null

    /** How far the finger has pulled, from where it was put down; 0 without a finger. */
    protected var pull = 0f
        private set

    protected abstract fun swiped(toTheRight: Boolean)

    protected fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> start = PointF(finger.x, finger.y)
            MotionEvent.ACTION_MOVE -> start?.let { pull = finger.x - it.x }
            MotionEvent.ACTION_UP -> start?.let {
                val x = finger.x - it.x
                if (abs(x) > abs(finger.y - it.y) && abs(x) > ENOUGH) swiped(x > 0)
            }
        }
        if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) {
            start = null
            pull = 0f
        }
    }

    private companion object {
        const val ENOUGH = 40
    }
}
