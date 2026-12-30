package com.bastlast.progressbar.levels

import android.view.View
import com.bastlast.progressbar.R

/** Follow the rhythm: once on the right, twice on the left, over and over. It may be joined at any beat. */
class Level15 : Level(R.layout.rhythm) {
    /** The last presses since the last mistake, as many as the rhythm has. */
    private var played = ""

    override fun press(view: View) {
        played = (played + if (view.id == R.id.right) RIGHT else LEFT).takeLast(BEATS)
        if (played in RHYTHM) {
            filled += 9
        } else {
            played = ""
            fail()
        }
    }

    private companion object {
        const val RIGHT = 'R'
        const val LEFT = 'L'
        const val BEATS = 3

        /** Long enough to hold the three beats from wherever they start. */
        const val RHYTHM = "RLLRL"
    }
}
