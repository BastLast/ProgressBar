package com.bastlast.progressbar.levels

import android.view.View
import android.widget.Button
import com.bastlast.progressbar.R

/** Reach exactly 100 with 58, 29 and 42. */
class ExactSum : Level(R.layout.three_numbers) {
    override fun press(view: View) {
        val total = filled + (view as Button).text.toString().toInt()
        if (total > FULL) fail() else filled = total
    }
}
