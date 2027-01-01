package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/**
 * Press fast: the bar leaks.
 *
 * HARDCORE: twice as fast, and a press is worth less.
 */
class FastButton : Level(R.layout.one_button) {
    private val gain get() = hard(9, 7)
    private val leak get() = hard(80L, 40L)
    override val fuse = 20

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(leak) { filled -= 1 }
    }

    override fun press(view: View) {
        filled += gain
    }
}
