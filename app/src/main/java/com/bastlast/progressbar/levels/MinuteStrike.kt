package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import com.bastlast.progressbar.R

/** The bar follows the seconds of the clock: press when the minute strikes. */
class MinuteStrike : Level(R.layout.clock) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(100) { bar.setProgress(if (strikes()) FULL else second() * FULL / MINUTE, true) }
    }

    override fun press(view: View) {
        if (strikes()) filled = FULL else shake()
    }

    private fun second(): Int = (System.currentTimeMillis() / 1_000 % MINUTE).toInt()

    /** One second more than what the clock shows, for the time it takes to press. */
    private fun strikes(): Boolean = second() <= 1

    private companion object {
        const val MINUTE = 60
    }
}
