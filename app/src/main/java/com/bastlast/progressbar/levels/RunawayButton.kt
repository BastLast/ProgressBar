package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R
import kotlin.random.Random

/** Catch the button, which runs away at each press while the bar leaks. */
class RunawayButton : Level(R.layout.one_button) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(150) { filled -= 1 }
    }

    override fun press(view: View) {
        filled += 12
        val room = view.parent as View
        view.animate()
            .x(Random.nextFloat() * (room.width - view.width))
            .y(Random.nextFloat() * (room.height - view.height))
            .duration = ESCAPE_MS
    }

    private companion object {
        const val ESCAPE_MS = 120L
    }
}
