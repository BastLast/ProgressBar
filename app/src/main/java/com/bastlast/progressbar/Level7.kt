package com.bastlast.progressbar

import android.view.View

/** Reach exactly 100 with 58, 29 and 42. */
class Level7 : Level(R.layout.activity_level7) {
    fun add1(view: View) = add(58)

    fun add2(view: View) = add(29)

    fun add3(view: View) = add(42)

    private fun add(value: Int) {
        val total = filled + value
        filled = if (total > FULL) 0 else total
    }
}
