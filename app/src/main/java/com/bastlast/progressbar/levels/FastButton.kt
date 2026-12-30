package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/** Press fast: the bar leaks. */
class FastButton : Level(R.layout.one_button) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(80) { filled -= 1 }
    }

    override fun press(view: View) {
        filled += 9
    }
}
