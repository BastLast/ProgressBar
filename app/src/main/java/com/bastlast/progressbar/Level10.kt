package com.bastlast.progressbar

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.View

/** Swipe to the right, then to the left, and so on. */
class Level10 : Level(R.layout.activity_level10) {
    private var rightExpected = true

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        findViewById<View>(R.id.layout).setOnTouchListener(OnSwipeTouchListener(this) { toTheRight ->
            if (toTheRight == rightExpected) {
                rightExpected = !rightExpected
                filled += 10
            } else {
                filled = 0
            }
        })
    }
}
