package com.bastlast.progressbar

import android.os.Bundle
import android.view.View

/** Press fast: the bar empties regularly. */
class Level5 : Level(R.layout.activity_level5) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(1_500) { filled = 0 }
    }

    fun add(view: View) {
        filled += 15
    }
}
