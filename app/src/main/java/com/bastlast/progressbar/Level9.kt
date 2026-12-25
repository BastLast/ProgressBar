package com.bastlast.progressbar

import android.os.Bundle
import android.view.View
import kotlin.random.Random

/** Catch the button, which runs away at each press while the bar empties. */
class Level9 : Level(R.layout.activity_level9) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(150) { filled -= 1 }
    }

    fun add(view: View) {
        val screen = view.parent as View
        view.x = Random.nextFloat() * (screen.width - view.width)
        view.y = Random.nextFloat() * (screen.height - view.height)
        filled += 12
    }
}
