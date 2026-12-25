package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import com.bastlast.progressbar.R
import kotlin.math.abs

/** A level played by swiping, anywhere on the screen, a ball resting in its slide. */
abstract class SwipeLevel : Level(R.layout.swipe) {
    protected val ball: View by lazy { findViewById(R.id.ball) }

    /** How far the ball goes from one end of its slide to the other. */
    protected val travel: Float get() = ((ball.parent as View).width - ball.width - 2 * ball.left).toFloat()

    protected abstract fun swiped(toTheRight: Boolean)

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val detector = GestureDetector(this, object : GestureDetector.SimpleOnGestureListener() {
            override fun onDown(e: MotionEvent): Boolean = true

            override fun onFling(e1: MotionEvent?, e2: MotionEvent, velocityX: Float, velocityY: Float): Boolean {
                val start = e1 ?: return false
                val x = e2.x - start.x
                if (abs(x) <= abs(e2.y - start.y) || abs(x) <= THRESHOLD || abs(velocityX) <= THRESHOLD) {
                    return false
                }
                swiped(x > 0)
                return true
            }
        })
        findViewById<View>(R.id.level).setOnTouchListener { _, event -> detector.onTouchEvent(event) }
    }

    protected companion object {
        const val ROLL_MS = 160L
        private const val THRESHOLD = 100
    }
}
