package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/** Hold the button down: letting it go empties the bar. */
class HoldButton : Level(R.layout.one_button) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val button = findViewById<View>(R.id.button)
        every(30) { if (button.isPressed) filled += 1 else if (filled > 0) fail() }
    }
}
