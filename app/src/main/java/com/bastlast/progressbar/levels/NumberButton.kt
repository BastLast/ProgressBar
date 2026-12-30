package com.bastlast.progressbar.levels

import android.os.Bundle

/** There is no button: the number of the level is the button. It beats now and then to draw the eye. */
class NumberButton : Level() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        number.setOnClickListener {
            filled += 20
            beat()
        }
        every(3_000, ::beat)
    }

    private fun beat() {
        number.animate().scaleX(1.08f).scaleY(1.08f).setDuration(120).withEndAction {
            number.animate().scaleX(1f).scaleY(1f).duration = 120
        }
    }
}
