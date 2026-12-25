package com.bastlast.progressbar

import android.os.Bundle
import android.view.View

/** There is no button: the number of the level is the button. It beats now and then to draw the eye. */
class Level19 : Level(R.layout.activity_level19) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val number = findViewById<View>(R.id.number)
        every(4_000) {
            number.animate().scaleX(1.08f).scaleY(1.08f).setDuration(150).withEndAction {
                number.animate().scaleX(1f).scaleY(1f).setDuration(150)
            }
        }
    }

    fun add(view: View) {
        filled += 15
    }
}
