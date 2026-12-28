package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.Achievement
import com.bastlast.progressbar.Achievements
import com.bastlast.progressbar.R

/** Do nothing: the bar fills by itself, and any touch empties it. The button is only there to be tempting. */
class Level20 : Level(R.layout.one_button) {
    private var touched = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(80) {
            filled += 1
            if (filled == FULL && !touched) {
                Achievements.earn(this, Achievement.COOL_HEAD)
            }
        }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            touched = true
            fail()
        }
        return super.dispatchTouchEvent(event)
    }
}
