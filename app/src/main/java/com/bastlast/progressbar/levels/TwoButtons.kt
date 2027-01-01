package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/**
 * Press one button, then the other.
 *
 * HARDCORE: the bar leaks, and a press is worth less.
 */
class TwoButtons : Level(R.layout.two_buttons) {
    private var last: View? = null
    override val fuse = 20

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isHard) every(67) { filled -= 1 }
    }

    override fun press(view: View) {
        if (view == last) fail() else filled += hard(13, 7)
        last = view
    }
}
