package com.bastlast.progressbar

import android.os.Bundle
import android.view.View

/** Press slowly: once a second at most. */
class Level3 : Level(R.layout.activity_level3) {
    private var tooSoon = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(1_000) { tooSoon = false }
    }

    fun add(view: View) {
        filled = if (tooSoon) 0 else filled + 15
        tooSoon = true
    }
}
