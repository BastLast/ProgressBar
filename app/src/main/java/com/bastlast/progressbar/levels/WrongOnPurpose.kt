package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import android.widget.Button
import com.bastlast.progressbar.R

/** The two buttons of TwoButtons, the other way round: pressing them in turn empties the bar, a mistake fills it. */
class WrongOnPurpose : Level(R.layout.two_buttons) {
    private var last: View? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        filled = FULL / 2
    }

    override fun press(view: View) {
        if (view == last) {
            shake()
            filled += STEP
        } else {
            filled -= STEP
            takeAway(view as Button)
        }
        last = view
    }

    /** For an instant, the button says what it has just done. */
    private fun takeAway(button: Button) {
        button.text = MINUS
        button.removeCallbacks(button.tag as? Runnable)
        val back = Runnable { button.setText(R.string.plus) }
        button.tag = back
        button.postDelayed(back, MINUS_MS)
    }

    private companion object {
        const val STEP = 13
        const val MINUS = "\u2212"
        const val MINUS_MS = 600L
    }
}
