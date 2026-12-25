package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.Intent
import android.view.View
import android.widget.ProgressBar
import com.bastlast.progressbar.levels.LEVELS

class MainActivity : Screen(R.layout.activity_main) {
    override fun onResume() {
        super.onResume()
        val bar = findViewById<ProgressBar>(R.id.game)
        val done = (Progress.reached(this) - 1).coerceAtMost(LEVELS.size)
        ObjectAnimator.ofInt(bar, "progress", 0, bar.max * done / LEVELS.size).setDuration(FILLING_MS).start()
    }

    fun play(view: View) {
        startActivity(Progress.screenOf(this, Progress.reached(this)))
    }

    fun chooseLevel(view: View) {
        startActivity(Intent(this, LevelChoice::class.java))
    }

    fun explain(view: View) {
        startActivity(Intent(this, About::class.java))
    }

    private companion object {
        const val FILLING_MS = 700L
    }
}
