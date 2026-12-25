package com.bastlast.progressbar

import android.view.View

/** Press the button. */
class Level1 : Level(R.layout.activity_level1) {
    fun add(view: View) {
        filled += 20
    }
}
