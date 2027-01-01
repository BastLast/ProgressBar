package com.bastlast.progressbar

import android.content.Intent
import android.view.View
import android.widget.TextView
import androidx.core.view.isVisible
import com.bastlast.progressbar.levels.LEVELS

/** Where a climb starts and goes on, with what there is to know of it in a few words. */
class HardPage : Screen(R.layout.activity_hard) {
    private val box by lazy { veil().also { it.isVisible = false } }
    private var painted = 0

    private fun place() = (LEVELS.indexOf(Hard.next(this)) + 1).coerceAtLeast(1)

    override fun dress() {
        painted = Hardcore.heat(place())
        Hardcore.dress(theme, look, place())
    }

    override fun onResume() {
        super.onResume()
        Run.putAside(this)
        // The climb got hotter since
        if (painted != Hardcore.heat(place())) {
            recreate()
            return
        }
        val next = Hard.next(this)
        findViewById<TextView>(R.id.go_on).apply {
            isVisible = next != null
            text = getString(R.string.run_resume, place().toString())
        }
        findViewById<TextView>(R.id.start).setText(if (next == null) R.string.run_go else R.string.run_restart)
        findViewById<TextView>(R.id.hard_record).apply {
            // The climb under way, or the best one
            text = if (next != null) getString(R.string.hard_falls_count, Hard.total(context)) else Hard.best(context)?.let { (falls, time) -> getString(R.string.hard_record, falls, Hard.write(time)) }
            isVisible = text.isNotEmpty()
        }
        findViewById<TextView>(R.id.practice).apply {
            isVisible = Hard.hasPractice(context)
            text = getString(R.string.hard_practice) + " ›"
        }
    }

    fun goOn(view: View) = startActivity(Hard.goOn(this))

    /** Giving up a climb that took hours is worth a question. */
    fun start(view: View) {
        if (Hard.next(this) == null || place() == 1) {
            startActivity(Hard.start(this))
            return
        }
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

    fun practise(view: View) = startActivity(Mode.PRACTICE.open(this, LevelChoice::class.java))

    fun leave(view: View) {
        startActivity(Intent(this, Challenges::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        finish()
    }
}
