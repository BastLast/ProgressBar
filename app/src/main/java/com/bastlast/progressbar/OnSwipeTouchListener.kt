package com.bastlast.progressbar

import android.annotation.SuppressLint
import android.content.Context
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import kotlin.math.abs

/** Tells a swipe to the right from one to the left. */
class OnSwipeTouchListener(context: Context, private val onSwipe: (toTheRight: Boolean) -> Unit) : View.OnTouchListener {
    private val detector = GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
        override fun onDown(e: MotionEvent): Boolean = true

        override fun onFling(e1: MotionEvent?, e2: MotionEvent, velocityX: Float, velocityY: Float): Boolean {
            val start = e1 ?: return false
            val x = e2.x - start.x
            if (abs(x) <= abs(e2.y - start.y) || abs(x) <= THRESHOLD || abs(velocityX) <= THRESHOLD) {
                return false
            }
            onSwipe(x > 0)
            return true
        }
    })

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouch(v: View, event: MotionEvent): Boolean = detector.onTouchEvent(event)

    private companion object {
        const val THRESHOLD = 100
    }
}
