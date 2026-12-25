package com.bastlast.progressbar

import android.os.Handler
import android.os.Looper
import android.view.HapticFeedbackConstants
import android.widget.ProgressBar
import androidx.annotation.LayoutRes

/** A level: one progress bar, and its own way of filling it. */
abstract class Level(@LayoutRes layout: Int) : Screen(layout) {
    private val handler = Handler(Looper.getMainLooper())
    private val repeated = mutableListOf<Runnable>()
    private var won = false

    protected val bar: ProgressBar by lazy { findViewById(R.id.progress_horizontal) }

    /** How full the bar is; reaching 100 opens the next level. */
    protected var filled = 0
        set(value) {
            field = value.coerceAtLeast(0)
            bar.setProgress(field, true)
            if (field >= FULL) {
                win()
            }
        }

    /** Runs an action regularly, only while the level is on screen. */
    protected fun every(milliseconds: Long, action: () -> Unit) {
        repeated += object : Runnable {
            override fun run() {
                action()
                if (!won) {
                    handler.postDelayed(this, milliseconds)
                }
            }
        }
    }

    protected fun after(milliseconds: Long, action: () -> Unit) {
        handler.postDelayed(action, milliseconds)
    }

    override fun onResume() {
        super.onResume()
        repeated.forEach(handler::post)
    }

    override fun onPause() {
        super.onPause()
        handler.removeCallbacksAndMessages(null)
    }

    private fun win() {
        if (won) {
            return
        }
        won = true
        bar.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        val next = LEVELS.indexOf(javaClass) + 2
        Progress.save(this, next)
        startActivity(Progress.screenOf(this, next))
        finish()
    }

    companion object {
        const val FULL = 100
    }
}
