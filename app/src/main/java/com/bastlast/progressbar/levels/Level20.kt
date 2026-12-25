package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R

/** Do nothing: the bar fills by itself, and any touch empties it. The button is only there to be tempting. */
class Level20 : Level(R.layout.one_button) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(80) { filled += 1 }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            fail()
        }
        return super.dispatchTouchEvent(event)
    }
}
