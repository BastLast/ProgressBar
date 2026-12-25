package com.bastlast.progressbar

import android.view.View

/** Press one button, then the other. */
class Level2 : Level(R.layout.activity_level2) {
    private var last = 0

    fun first(view: View) = press(1)

    fun second(view: View) = press(2)

    private fun press(button: Int) {
        filled = if (button == last) 0 else filled + 10
        last = button
    }
}
