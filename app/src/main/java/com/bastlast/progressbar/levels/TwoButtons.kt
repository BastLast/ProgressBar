package com.bastlast.progressbar.levels

import android.view.View
import com.bastlast.progressbar.R

/** Press one button, then the other. */
class TwoButtons : Level(R.layout.two_buttons) {
    private var last: View? = null

    override fun press(view: View) {
        if (view == last) fail() else filled += 13
        last = view
    }
}
