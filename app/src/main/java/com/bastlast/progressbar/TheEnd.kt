package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.GridLayout
import android.widget.ProgressBar
import androidx.core.content.edit
import androidx.core.net.toUri
import com.bastlast.progressbar.levels.LEVELS

/** Shown once every level is done. */
class TheEnd : Screen(R.layout.activity_the_end) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            play(Sound.ACHIEVEMENT)
        }
        val bars = findViewById<GridLayout>(R.id.bars)
        repeat(LEVELS.size) { index ->
            look.inflater(this, index + 1).inflate(R.layout.end_bar, bars)
            ObjectAnimator.ofInt(bars.getChildAt(index) as ProgressBar, "progress", 0, 100).apply {
                startDelay = index * CASCADE_MS
                duration = FILLING_MS
                start()
            }
        }
        bars.postDelayed(::askForStars, LEVELS.size * CASCADE_MS + FILLING_MS + BREATH_MS)
    }

    /** Once only: the button to rate the game stays for later. */
    private fun askForStars() {
        val kept = getSharedPreferences("end", MODE_PRIVATE)
        if (isDestroyed || isFinishing || kept.getBoolean(ASKED, false)) {
            return
        }
        kept.edit { putBoolean(ASKED, true) }
        veil().let { ask(it, R.string.ask_stars) { rate(it) } }
    }

    fun rate(view: View) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, "market://details?id=$packageName".toUri()))
        } catch (_: ActivityNotFoundException) {
            startActivity(Intent(Intent.ACTION_VIEW, "https://play.google.com/store/apps/details?id=$packageName".toUri()))
        }
    }

    fun speedrun(view: View) {
        startActivity(Intent(this, Speedrun::class.java))
        finish()
    }

    fun playAgain(view: View) {
        startActivity(Intent(this, LevelChoice::class.java))
        finish()
    }

    private companion object {
        const val CASCADE_MS = 36L
        const val FILLING_MS = 350L
        const val BREATH_MS = 600L
        const val ASKED = "asked_for_stars"
    }
}
