package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.GridLayout
import android.widget.ProgressBar
import androidx.core.view.isVisible
import com.bastlast.progressbar.levels.LEVELS

/** Shown once every level is done. */
class TheEnd : Screen(R.layout.activity_the_end) {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            play(Sound.ACHIEVEMENT)
        }
        findViewById<View>(R.id.hardcore_card).isVisible = true
        val bars = findViewById<GridLayout>(R.id.bars)
        repeat(LEVELS.size) { index ->
            look.inflater(this, index + 1).inflate(R.layout.end_bar, bars)
            ObjectAnimator.ofInt(bars.getChildAt(index) as ProgressBar, "progress", 0, 100).apply {
                startDelay = index * CASCADE_MS
                duration = FILLING_MS
                start()
            }
        }
        bars.postDelayed({ if (!isDestroyed && !isFinishing) TheShop.finish(this) }, LEVELS.size * CASCADE_MS + FILLING_MS + BREATH_MS)
    }

    fun speedrun(view: View) {
        startActivity(Intent(this, Speedrun::class.java))
        finish()
    }

    fun share(view: View) = ShareCard.ofTheEnd(this, LEVELS.size).send()

    fun playAgain(view: View) {
        startActivity(Intent(this, LevelChoice::class.java))
        finish()
    }

    private companion object {
        const val CASCADE_MS = 36L
        const val FILLING_MS = 350L
        const val BREATH_MS = 600L
    }
}
