package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ProgressBar
import androidx.core.view.children
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.birth
import com.bastlast.progressbar.levels.isPlayableOn

class MainActivity : Screen(R.layout.activity_main) {
    /** The buttons, then the cards, rise one after the other; only once, not each time the menu comes back. */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            return
        }
        dimTheChoice()
        (findViewById<ViewGroup>(R.id.buttons).children + findViewById<View>(R.id.cards)).forEachIndexed { index, view ->
            val shown = view.alpha
            view.alpha = 0f
            view.translationY = RISE_PX
            view.animate().alpha(shown).translationY(0f).setStartDelay(index * CASCADE_MS).duration = RISE_MS
        }
    }

    override fun onResume() {
        super.onResume()
        dimTheChoice()
        val bar = findViewById<ProgressBar>(R.id.game)
        val playable = LEVELS.filter { it.isPlayableOn(this) }
        val won = Progress.won(this).let { won -> playable.count { it.birth in won } }
        ObjectAnimator.ofInt(bar, "progress", 0, bar.max * won / playable.size).setDuration(FILLING_MS).start()
    }

    /** Nothing to choose from before a first level is behind: every number would be dim. */
    private fun dimTheChoice() = findViewById<View>(R.id.choose).run {
        isEnabled = Progress.won(context).isNotEmpty() || Progress.skipped(context).isNotEmpty()
        alpha = if (isEnabled) 1f else DIM
    }

    /** Players who were further than the first levels when this came are told here. */
    override fun onPostResume() {
        super.onPostResume()
        if (Achievements.mustOffer(this)) {
            val veil = FrameLayout(this).apply {
                id = R.id.question
                setBackgroundColor(VEIL)
                isClickable = true
                layoutInflater.inflate(R.layout.question, this)
            }
            addContentView(veil, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            offerAchievements(veil)
        }
    }

    fun play(view: View) {
        startActivity(Progress.resume(this))
    }

    fun chooseLevel(view: View) {
        startActivity(Intent(this, LevelChoice::class.java))
    }

    fun explain(view: View) {
        startActivity(Intent(this, About::class.java))
    }

    fun settings(view: View) {
        startActivity(Intent(this, Settings::class.java))
    }

    private companion object {
        const val FILLING_MS = 700L
        const val RISE_PX = 36f
        const val RISE_MS = 280L
        const val CASCADE_MS = 70L
        const val DIM = 0.3f
        const val VEIL = 0x99000000.toInt()
    }
}
