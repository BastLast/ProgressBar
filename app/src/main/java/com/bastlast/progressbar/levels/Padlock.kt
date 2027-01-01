package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.random.Random

/**
 * Open the suitcase, packed too full: the closer its three digits are to the code, the fuller the bar, and the more it
 * swells.
 *
 * HARDCORE: four digits, and the bar only tells once they have been left alone for a moment.
 */
class Padlock : Level(R.layout.padlock) {
    private val scene: Scene by lazy { Scene(this, R.string.scene13, behind = true, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    private val digits by lazy { listOf(R.id.digit1, R.id.digit2, R.id.digit3, R.id.digit4).take(hard(3, 4)).map { findViewById<Button>(it) } }
    override val fuse = 90

    /** Never a digit already in place, so that each of them has to be found. */
    private val code by lazy { List(digits.size) { Random.nextInt(2, DIGITS - 1) } }

    /** What is left of the jump of each digit, how full the suitcase looks, and how much it jumps. */
    private val jumps = FloatArray(4)
    private var full = 0f
    private var beat = 0f
    private var open = 0f
    private var waits = 0f

    /** Whether the bar has not told yet. */
    @VisibleForTesting
    internal val isThinking get() = waits > 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        digits.forEach { it.isVisible = true }
        findViewById<View>(R.id.level).doOnLayout { bar.translationY = BELT * scene.unit }
        compare()
    }

    override fun press(view: View) {
        val digit = view as Button
        digit.text = ((digit.text.toString().toInt() + 1) % DIGITS).toString()
        jumps[digits.indexOf(digit)] = 1f
        beat = 1f
        if (isHard) waits = THINKS else compare()
    }

    /** On a lock 9 is next to 0, so no digit is ever further than half a turn away. */
    private fun compare() {
        val away = digits.zip(code).sumOf { (digit, right) ->
            val gap = abs(digit.text.toString().toInt() - right)
            min(gap, DIGITS - gap)
        }
        filled = FULL - away * FULL / (digits.size * DIGITS / 2)
    }

    private fun step(seconds: Float) {
        if (waits > 0) {
            waits -= seconds
            if (waits <= 0) compare()
        }
        beat = max(0f, beat - seconds * 7)
        full = full.towards(filled / 100f, 9f, seconds)
        if (filled == FULL) open += seconds
        val apart = hard(118f, 112f)
        digits.forEachIndexed { index, digit ->
            jumps[index] = max(0f, jumps[index] - seconds * 8)
            scene.put(digit, (index - (digits.size - 1) / 2f) * apart, BELT - 62 - jumps[index] * 9)
        }
    }

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        belt(scene.reach, BELT)
        if (open > 0) clothes(BELT - 120, open)
        suitcase(BELT - 9, hard(212f, 256f), HIGH, full, beat, min(1f, open * 7))
    }

    private companion object {
        const val DIGITS = 10

        /** How far under its usual place the bar is, and how high the suitcase on it. */
        const val BELT = 158f
        const val HIGH = 150f

        /** Seconds without a press before the bar tells, in the HARDCORE mode. */
        const val THINKS = 0.8f
    }
}
