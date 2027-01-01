package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.animation.OvershootInterpolator
import androidx.core.view.isVisible
import com.bastlast.progressbar.R

/** Nothing to do but ask for help: the "?" is there from the start, and fills the bar in five presses. */
class AskForHelp : Level() {
    private val help: View by lazy { findViewById(R.id.help) }
    private var presses = 0

    /** Asking is the way of this level: the clue that comes with it is not one more. */
    override val freeClues = 1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        help.isVisible = true
        // Nobody wants to touch it: it only insists after a while
        help.postDelayed({ idle(help, View.ALPHA, 1_600, 1f, 0.45f, 1f) }, QUIET_MS)
    }

    /** Pressing the "?" is the gesture of the level; the link to the plainer clue asks for help as anywhere else. */
    override fun help(view: View) {
        if (view !== help) {
            super.help(view)
            return
        }
        if (presses == 0) {
            showHint()
        }
        presses++
        grow()
        filled = presses * FULL / PRESSES
    }

    /** The "?" stays, whatever is read. */
    override fun showHint() {
        super.showHint()
        help.isVisible = true
    }

    /** Out of the way of the clue, in the middle of the empty place under the bar, and bigger each time. */
    private fun grow() {
        val screen = findViewById<View>(R.id.level)
        val size = SMALLEST + presses * GROWTH
        help.animate().scaleX(size).scaleY(size)
            .x((screen.width - help.width) / 2f).y((bar.bottom + screen.height - help.height) / 2f)
            .setInterpolator(OvershootInterpolator()).duration = GROWING_MS
    }

    /** Pressed anywhere else, the "?" turns up its nose: here I am. */
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_DOWN) {
            ObjectAnimator.ofFloat(help, View.ROTATION, 0f, -24f, 24f, -14f, 14f, 0f).setDuration(WAGGING_MS).start()
            // It was the button of another level: not this time
            val place = IntArray(2).also(number::getLocationOnScreen)
            if (event.rawX - place[0] in 0f..number.width.toFloat() && event.rawY - place[1] in 0f..number.height.toFloat()) {
                ObjectAnimator.ofFloat(number, View.TRANSLATION_X, 0f, -24f, 24f, -14f, 14f, 0f).setDuration(WAGGING_MS).start()
            }
        }
        return super.onTouchEvent(event)
    }

    private companion object {
        const val PRESSES = 5
        const val QUIET_MS = 12_000L
        const val SMALLEST = 1.3f
        const val GROWTH = 0.4f
        const val GROWING_MS = 320L
        const val WAGGING_MS = 450L
    }
}
