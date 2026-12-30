package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.os.Bundle
import android.os.SystemClock
import android.view.View
import android.view.animation.CycleInterpolator
import android.view.animation.DecelerateInterpolator
import android.widget.Button
import com.bastlast.progressbar.R

/**
 * The same padlock as before, but the bar says nothing: its code is the number of the level, written as in every
 * other one. Only who has tried many codes sees it nod.
 */
class NumberPadlock : Level(R.layout.level52_padlock) {
    private val digits by lazy { listOf(R.id.digit1, R.id.digit2).map { findViewById<Button>(it) } }
    private val shackle: View by lazy { findViewById(R.id.shackle) }
    private val code by lazy { number.text.toString().padStart(digits.size, '0') }
    private var lastPress = 0L
    private var opened = false

    /** How many times the player stopped on a wrong code. */
    private var misses = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        every(100) {
            if (lastPress > 0 && !opened && SystemClock.uptimeMillis() - lastPress > SETTLED_MS) {
                lastPress = 0
                resist()
                if (++misses % PATIENCE == 0) nod()
            }
        }
    }

    override fun press(view: View) {
        if (opened) {
            return
        }
        val digit = view as Button
        digit.text = ((digit.text.toString().toInt() + 1) % 10).toString()
        digit.translationY = ROLL_PX
        digit.animate().translationY(0f).duration = ROLL_MS
        lastPress = SystemClock.uptimeMillis()
        if (digits.joinToString("") { it.text } == code) {
            opened = true
            shackle.animate().translationY(-shackle.height * 0.3f).setInterpolator(DecelerateInterpolator()).setStartDelay(ROLL_MS).setDuration(180).withEndAction { filled = FULL }
        }
    }

    /** The shackle holds. */
    private fun resist() {
        shackle.animate().translationY(-shackle.height * 0.12f).setInterpolator(CycleInterpolator(2f)).duration = RESIST_MS
    }

    private fun nod() {
        val low = NOD_DP * resources.displayMetrics.density
        ObjectAnimator.ofFloat(number, View.TRANSLATION_Y, 0f, low, 0f, low / 3, 0f).setDuration(NOD_MS).start()
    }

    private companion object {
        const val SETTLED_MS = 1_500L
        const val RESIST_MS = 420L

        /** The number nods once every so many wrong codes. */
        const val PATIENCE = 6
        const val NOD_DP = 7f
        const val NOD_MS = 500L
        const val ROLL_PX = 14f
        const val ROLL_MS = 120L
    }
}
