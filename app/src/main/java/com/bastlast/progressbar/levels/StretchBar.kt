package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import android.view.View
import com.bastlast.progressbar.R

/** Stretch the bar with two fingers. */
class StretchBar : Level(sign = R.string.sign22) {
    private var stretch = 1f
    private lateinit var detector: ScaleGestureDetector

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        idleSign(View.SCALE_X, 1_800, 1f, 1.2f, 1f)
        detector = ScaleGestureDetector(this, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
            override fun onScale(gesture: ScaleGestureDetector): Boolean {
                stretch *= gesture.scaleFactor
                filled = ((stretch - 1) * FULL / NEEDED).toInt()
                return true
            }
        })
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        detector.onTouchEvent(event)
        if (event.actionMasked == MotionEvent.ACTION_UP) {
            stretch = 1f
            filled = 0
        }
        return true
    }

    private companion object {
        /** How much further apart the fingers end up: from a thumb's width to most of the screen. */
        const val NEEDED = 1.5f
    }
}
