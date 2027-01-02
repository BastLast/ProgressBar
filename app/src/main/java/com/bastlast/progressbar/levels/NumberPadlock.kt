package com.bastlast.progressbar.levels

import android.animation.ObjectAnimator
import android.os.Bundle
import android.os.SystemClock
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import com.bastlast.progressbar.R
import kotlin.random.Random

/**
 * The same padlock as before, but the bar says nothing: its code is the number of the level, written as in every
 * other one. Only who has tried many codes sees it nod; and a parrot says it all along.
 *
 * In the hard version the number changes, and the code with it. It trembles before it does.
 */
class NumberPadlock : Level(R.layout.level52_padlock) {
    private val scene: Scene by lazy { Scene(this, R.string.scene52, behind = true, step = ::step, draw = { chest.draw(this) }) }
    private val chest by lazy { ParrotChest(scene) }
    private val digits by lazy { listOf(R.id.digit1, R.id.digit2).map { findViewById<Button>(it) } }
    override val fuse = 30

    /** What the number says, which opens it. */
    @VisibleForTesting
    internal val code get() = number.text.toString().padStart(digits.size, '0')

    /** The number of the level, before it changes. */
    private val usual by lazy { code }
    private var lastPress = 0L
    private var opened = false

    /** How many times the player stopped on a wrong code. */
    private var misses = 0

    /** Seconds before the number changes, in the hard version. */
    private var changing = CHANGES_SECONDS

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bar.isInvisible = true
        if (isHard) change()
        scene.isVisible = true
        scene.outlives = true
        // Once all of the screen has its place, and not the drawing alone
        findViewById<View>(R.id.level).doOnLayout { lay() }
        every(100) {
            if (lastPress > 0 && !opened && SystemClock.uptimeMillis() - lastPress > SETTLED_MS) {
                lastPress = 0
                chest.resist()
                shake()
                if (++misses % PATIENCE == 0) nod()
            }
        }
    }

    /** The wheels are on the padlock, wherever the drawing has it. */
    private fun lay() {
        val parent = digits.first().parent as ViewGroup
        val (left, top) = findViewById<View>(R.id.controls).let { it.left to it.top }
        bar.translationY = ParrotChest.BAR * scene.unit
        digits.forEachIndexed { index, digit ->
            digit.updateLayoutParams {
                width = (WHEEL_WIDE * scene.unit).toInt()
                height = (WHEEL_HIGH * scene.unit).toInt()
            }
            val (x, y) = (index - 0.5f) * APART to ParrotChest.WHEELS
            digit.x = scene.width / 2f + (x - WHEEL_WIDE / 2) * scene.unit - left - parent.left
            digit.y = bar.top + bar.height / 2f + (y - WHEEL_HIGH / 2) * scene.unit - top - parent.top
        }
    }

    override fun press(view: View) {
        if (opened) {
            return
        }
        val digit = view as Button
        digit.text = ((digit.text.toString().toInt() + 1) % 10).toString()
        lastPress = SystemClock.uptimeMillis()
        if (digits.joinToString("") { it.text } == code) {
            opened = true
            chest.isOpen = true
            after(OPENING_MS) { filled = FULL }
        }
    }

    private fun step(seconds: Float) {
        if (isHard && !opened && !isFallen) {
            changing -= seconds
            chest.alarm = (1 - changing).coerceIn(0f, 1f)
            number.translationX = if (changing < 1) (Random.nextFloat() - 0.5f) * 7 * scene.unit else 0f
            if (changing < 0) change()
        }
        chest.full = filled / FULL.toFloat()
        chest.step(seconds)
    }

    /** Never further than a few presses from what is dialled, and never there already. */
    private fun change() {
        changing = CHANGES_SECONDS
        // Never that of the game itself, which would be won without looking
        val known = usual
        do {
            val first = Random.nextInt(2, 6)
            val turns = listOf(first, Random.nextInt(5, 9) - first + 1).shuffled()
            number.text = digits.mapIndexed { index, digit -> (digit.text.toString().toInt() + turns[index]) % 10 }.joinToString("")
        } while (code == known)
        if (lastPress > 0) lastPress = SystemClock.uptimeMillis()
        chest.speak()
    }

    private fun nod() {
        val low = NOD_DP * resources.displayMetrics.density
        ObjectAnimator.ofFloat(number, View.TRANSLATION_Y, 0f, low, 0f, low / 3, 0f).setDuration(NOD_MS).start()
    }

    private companion object {
        const val SETTLED_MS = 1_500L
        const val OPENING_MS = 220L

        /** The number nods once every so many wrong codes. */
        const val PATIENCE = 6
        const val NOD_DP = 7f
        const val NOD_MS = 500L

        /** The wheels, in the units of the drawing. */
        const val WHEEL_WIDE = 74f
        const val WHEEL_HIGH = 76f
        const val APART = 84f
        const val CHANGES_SECONDS = 7f
    }
}
