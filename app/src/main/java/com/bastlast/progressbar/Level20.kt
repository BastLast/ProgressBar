package com.bastlast.progressbar

import android.os.Bundle
import android.view.MotionEvent
import android.view.View

/** Do nothing: the bar fills by itself, and any touch empties it. */
class Level20 : Level(R.layout.activity_level20) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(120) { filled += 1 }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            filled = 0
        }
        return super.dispatchTouchEvent(event)
    }

    /** The button is only there to be tempting. */
    fun tempt(view: View) = Unit
}
