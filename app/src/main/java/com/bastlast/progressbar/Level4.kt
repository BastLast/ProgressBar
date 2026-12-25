package com.bastlast.progressbar

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.View

/** Swipe to the right. */
class Level4 : Level(R.layout.activity_level4) {
    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        findViewById<View>(R.id.layout).setOnTouchListener(OnSwipeTouchListener(this) { toTheRight ->
            if (toTheRight) {
                filled += 15
            }
        })
    }
}
