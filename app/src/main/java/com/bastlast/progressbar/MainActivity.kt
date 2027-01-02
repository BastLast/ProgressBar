package com.bastlast.progressbar

import android.animation.ObjectAnimator
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.view.children
import androidx.core.view.isVisible
import com.bastlast.progressbar.levels.LEVELS
import com.bastlast.progressbar.levels.id
import com.bastlast.progressbar.levels.isPlayableOn
import com.bastlast.progressbar.workshop.Workshop
import com.bastlast.progressbar.workshop.words

class MainActivity : Screen(R.layout.activity_main) {
    private val box by lazy { veil().also { it.isVisible = false } }

    /** The place the climb was at when this was painted, or 0 for the game itself. */
    private var painted = 0
    private fun toPaint() = if (Hard.isShown(this)) Hard.place(this) else 0

    override fun dress() {
        painted = toPaint()
        if (painted == 0) super.dress() else Hardcore.dress(theme, look, painted)
    }

    /** The buttons, then the cards, rise one after the other; only once, not each time the menu comes back. */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showWorkshop()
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

    private fun showWorkshop() {
        findViewById<TextView>(R.id.workshop_title).text = words("w_title") + " ›"
        findViewById<TextView>(R.id.workshop_make).text = words("w_make")
        findViewById<View>(R.id.workshop_card).run {
            isVisible = true
            setOnClickListener { startActivity(Intent(context, Workshop::class.java)) }
        }
    }

    override fun onResume() {
        super.onResume()
        Run.putAside(this)
        // Turned to the other mode, or the climb went on since
        if (painted != toPaint()) {
            recreate()
            return
        }
        findViewById<View>(R.id.hardcore).run {
            isVisible = Hard.isUnlocked(context)
            isSelected = painted > 0
        }
        if (painted > 0) {
            showTheClimb()
            return
        }
        findViewById<View>(R.id.speedrun).isVisible = Run.isUnlocked(this)
        dimTheChoice()
        val bar = findViewById<ProgressBar>(R.id.game)
        val playable = LEVELS.filter { it.isPlayableOn(this) }
        val won = Progress.won(this).let { won -> playable.count { it.id in won } }
        ObjectAnimator.ofInt(bar, "progress", 0, bar.max * won / playable.size).setDuration(FILLING_MS).start()
    }

    /** The same keys in the HARDCORE mode: play climbs, and the two next ones start again and practise. */
    private fun showTheClimb() {
        val isUnderWay = isClimbing()
        findViewById<View>(R.id.game).isVisible = false
        findViewById<BrokenBar>(R.id.broken).run {
            isVisible = true
            share = (painted - 1f) / LEVELS.size
        }
        findViewById<TextView>(R.id.play).text = if (isUnderWay) getString(R.string.run_resume, painted.toString()) else getString(R.string.play)
        findViewById<TextView>(R.id.speedrun).run {
            isVisible = true
            setText(R.string.run_restart)
            allow(isUnderWay)
        }
        findViewById<TextView>(R.id.choose).run {
            setText(R.string.hard_practice)
            allow(Hard.hasPractice(context))
        }
        val record = Hard.best(this)?.let { (falls, time) -> getString(R.string.hard_record, falls, Hard.write(time)) }
        findViewById<TextView>(R.id.hard_text).text = listOfNotNull(if (isUnderWay) getString(R.string.hard_falls_count, Hard.total(this)) else null, record)
            .joinToString(" · ").ifEmpty { getString(R.string.hard_rules) }
        findViewById<View>(R.id.hard_line).isVisible = true
    }

    private fun isClimbing() = Hard.next(this) != null && (Hard.place(this) > 1 || Hard.total(this) > 0)

    private fun View.allow(can: Boolean) {
        isEnabled = can
        alpha = if (can) 1f else DIM
    }

    /** Nothing to choose from before a first level is behind: every number would be dim. */
    private fun dimTheChoice() = findViewById<View>(R.id.choose).allow(
        if (painted > 0) Hard.hasPractice(this) else Progress.won(this).isNotEmpty() || Progress.skipped(this).isNotEmpty()
    )

    fun turn(view: View) {
        Hard.show(this, painted == 0)
        recreate()
    }

    /** Players who were further than the first levels when this came are told here. */
    override fun onPostResume() {
        super.onPostResume()
        if (TheShop.hasAnOffer(this)) {
            TheShop.offer(this, veil())
        }
    }

    fun play(view: View) {
        startActivity(if (painted == 0) Progress.resume(this) else if (Hard.next(this) == null) Hard.start(this) else Hard.goOn(this))
    }

    fun chooseLevel(view: View) {
        startActivity((if (painted == 0) Mode.BASE else Mode.PRACTICE).open(this, LevelChoice::class.java))
    }

    fun speedrun(view: View) {
        if (painted == 0) {
            startActivity(Intent(this, Speedrun::class.java))
            return
        }
        // Giving up a climb that took hours is worth a question
        box.findViewById<TextView>(R.id.question_text).setText(R.string.hard_restart_sure)
        box.findViewById<TextView>(R.id.no).apply {
            setText(R.string.back)
            setOnClickListener { box.isVisible = false }
        }
        box.findViewById<TextView>(R.id.yes).apply {
            setText(R.string.run_restart)
            setOnClickListener {
                box.isVisible = false
                startActivity(Hard.start(context))
            }
        }
        box.isVisible = true
    }

    fun settings(view: View) {
        startActivity(Intent(this, Settings::class.java))
    }

    private companion object {
        const val FILLING_MS = 700L
        const val RISE_PX = 36f
        const val RISE_MS = 280L
        const val CASCADE_MS = 70L
        const val DIM = 0.45f
    }
}
