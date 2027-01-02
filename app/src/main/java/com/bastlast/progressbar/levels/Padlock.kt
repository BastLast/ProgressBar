package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.os.Bundle
import android.view.View
import android.widget.Button
import androidx.annotation.VisibleForTesting
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.random.Random

/**
 * Set the three dials of the kettle: the closer they are to the right ones, the hotter it gets, which the bar tells, being
 * its thermometer. At the right ones it boils.
 *
 * HARDCORE: four dials, and each touch lets out a cloud of steam: the bar only tells once it has cleared.
 */
class Padlock : Level(R.layout.padlock) {
    private val scene: Scene by lazy { Scene(this, R.string.scene13, behind = true, step = ::step, draw = { paint() }) }
    private val crayon by lazy { Crayon(scene) }
    private val digits by lazy { listOf(R.id.digit1, R.id.digit2, R.id.digit3, R.id.digit4).take(hard(3, 4)).map { findViewById<Button>(it) } }
    override val fuse = 90

    /** Never a digit already in place, so that each of them has to be found. */
    private val code by lazy { List(digits.size) { Random.nextInt(2, DIGITS - 1) } }

    /** What is left of the jump of each dial, how hot the kettle looks, and for how long it has been boiling. */
    private val jumps = FloatArray(4)
    private var hot = 0f
    private var boiling = 0f
    private var isBoiling = false
    private var waits = 0f

    /** Whether the bar has not told yet. */
    @VisibleForTesting
    internal val isThinking get() = waits > 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
        digits.forEach { it.isVisible = true }
        compare()
    }

    override fun press(view: View) {
        if (isBoiling) return
        val digit = view as Button
        digit.text = ((digit.text.toString().toInt() + 1) % DIGITS).toString()
        jumps[digits.indexOf(digit)] = 1f
        if (isHard) waits = CLEARS else compare()
    }

    /** On a dial 9 is next to 0, so no digit is ever further than half a turn away. */
    private fun compare() {
        val away = digits.zip(code).sumOf { (digit, right) ->
            val gap = abs(digit.text.toString().toInt() - right)
            min(gap, DIGITS - gap)
        }
        isBoiling = away == 0
        // The last hundredth is for it to whistle
        filled = min(FULL - 1, FULL - away * FULL / (digits.size * DIGITS / 2))
        if (isBoiling) play(Sound.WHISTLE)
    }

    private fun step(seconds: Float) {
        if (waits > 0) {
            waits -= seconds
            if (waits <= 0) compare()
            // The bar is over the scene: it goes, for the steam to be seen
            bar.alpha = 1 - (waits / CLEARS * 1.8f).coerceIn(0f, 1f)
        }
        if (isBoiling) {
            boiling += seconds
            if (boiling > WHISTLES) filled = FULL
        }
        hot = hot.towards(filled / 100f, 7f, seconds)
        digits.forEachIndexed { index, digit ->
            jumps[index] = max(0f, jumps[index] - seconds * 8)
            scene.put(digit, dial(index), DIALS - jumps[index] * 9)
        }
    }

    private fun dial(index: Int) = scene.reach - 62 - (digits.size - 1 - index) * 111

    private fun Canvas.paint() = crayon.run {
        canvas = this@paint
        val kettle = -scene.reach + hard(128f, 92f)
        val boil = min(1f, boiling * 5)
        thermometer(scene.reach, hot)
        if (waits > 0) mist(scene.reach, waits / CLEARS)
        stand(kettle, dial(0) - 66, scene.reach + 4, hot)
        steam(kettle, hot, boil)
        kettle(kettle, hot, boil)
    }

    private companion object {
        const val DIGITS = 10
        const val DIALS = 134f

        /** Seconds without a press before the steam has cleared, in the HARDCORE mode, and how long it whistles. */
        const val CLEARS = 0.8f
        const val WHISTLES = 0.9f
    }
}
