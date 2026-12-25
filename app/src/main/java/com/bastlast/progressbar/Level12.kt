package com.bastlast.progressbar

import android.os.Bundle
import android.view.View

/** Hold the button down instead of pressing it. */
class Level12 : Level(R.layout.activity_level12) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        findViewById<View>(R.id.button).setOnLongClickListener {
            filled += 20
            true
        }
    }

    fun reset(view: View) {
        filled = 0
    }
}
