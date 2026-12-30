package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/** Hold both buttons at once. */
class BothButtons : Level(R.layout.two_buttons) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val left = findViewById<View>(R.id.left)
        val right = findViewById<View>(R.id.right)
        every(30) { filled += if (left.isPressed && right.isPressed) 2 else -4 }
    }
}
