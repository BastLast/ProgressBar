package com.bastlast.progressbar

import android.os.Bundle
import android.view.View

/** Hold both buttons at once. */
class Level24 : Level(R.layout.activity_level24) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val left = findViewById<View>(R.id.left)
        val right = findViewById<View>(R.id.right)
        every(30) { filled += if (left.isPressed && right.isPressed) 2 else -4 }
    }

    /** Pressing alone does nothing: the buttons only need to be clickable to know they are held. */
    fun hold(view: View) = Unit
}
