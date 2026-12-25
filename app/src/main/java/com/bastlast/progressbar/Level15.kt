package com.bastlast.progressbar

import android.view.View

/** Follow the rhythm: once on the second button, twice on the first. */
class Level15 : Level(R.layout.activity_level15) {
    private var firsts = 2

    fun first(view: View) = press(firsts < 2) { firsts++ }

    fun second(view: View) = press(firsts == 2) { firsts = 0 }

    private fun press(expected: Boolean, next: () -> Unit) {
        if (expected) {
            next()
            filled += 8
        } else {
            filled = 0
        }
    }
}
