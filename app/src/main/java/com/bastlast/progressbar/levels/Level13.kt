package com.bastlast.progressbar.levels

import android.os.Bundle
import android.view.View
import android.widget.Button
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.min
import kotlin.random.Random

/** Open the padlock: the closer its three digits are to the code, the fuller the bar. */
class Level13 : Level(R.layout.padlock) {
    private val digits by lazy { listOf(R.id.digit1, R.id.digit2, R.id.digit3).map { findViewById<Button>(it) } }

    /** Never a digit already in place, so that each of them has to be found. */
    private val code = List(3) { Random.nextInt(2, DIGITS - 1) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        compare()
    }

    override fun press(view: View) {
        val digit = view as Button
        digit.text = ((digit.text.toString().toInt() + 1) % DIGITS).toString()
        digit.translationY = ROLL_PX
        digit.animate().translationY(0f).duration = ROLL_MS
        compare()
    }

    /** On a padlock 9 is next to 0, so no digit is ever further than half a turn away. */
    private fun compare() {
        val away = digits.zip(code).sumOf { (digit, right) ->
            val gap = abs(digit.text.toString().toInt() - right)
            min(gap, DIGITS - gap)
        }
        filled = FULL - away * FULL / FURTHEST
    }

    private companion object {
        const val DIGITS = 10
        const val ROLL_PX = 14f
        const val ROLL_MS = 120L
        const val FURTHEST = 3 * DIGITS / 2
    }
}
