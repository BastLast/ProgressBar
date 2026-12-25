package com.bastlast.progressbar.levels

import android.view.View
import com.bastlast.progressbar.R

/** Follow the rhythm: once on the right, twice on the left. */
class Level15 : Level(R.layout.rhythm) {
    private var beat = 0

    override fun press(view: View) {
        val expected = if (beat % 3 == 0) R.id.right else R.id.left
        if (view.id == expected) {
            beat++
            filled += 9
        } else {
            beat = 0
            fail()
        }
    }
}
