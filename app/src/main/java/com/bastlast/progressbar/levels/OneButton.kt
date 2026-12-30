package com.bastlast.progressbar.levels

import android.view.View
import com.bastlast.progressbar.R

/** Press the button. */
class OneButton : Level(R.layout.one_button) {
    override fun press(view: View) {
        filled += 20
    }
}
