package com.bastlast.progressbar

import android.content.Intent
import android.view.View

/** Tells the players of the first 36 levels, once, why they start over. */
class StartOver : Screen(R.layout.activity_start_over) {
    fun go(view: View) {
        Tokens.startOver(this)
        play(Sound.TOKEN)
        startActivity(Intent(this, MainActivity::class.java))
        finish()
    }
}
