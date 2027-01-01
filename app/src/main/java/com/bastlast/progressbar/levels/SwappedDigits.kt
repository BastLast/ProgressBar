package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withScale
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin

/**
 * The two digits of the number have swapped places, and the bar is as full as the number says. Put them back, by
 * dragging one onto the other or touching them in turn: what is still missing is the last digit, to be dropped into
 * the bar. The number is that of the place of the level: only 95 lacks its own units to reach 100.
 *
 * HARDCORE: they cannot stay in place, and swap by themselves, over and over: the digit has to fall into the bar while
 * the number is right. Too soon, or too late, is a fall.
 */
class SwappedDigits : Level() {
    private inner class Digit(val text: String, var place: Int) {
        var x = 0f
        var y = 0f
        var hop = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene71, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The middles of the two places, once the number is laid out. */
    private val places by lazy { listOf(0, 1).map { scene.digit(it).centerX() } }
    private val digits by lazy {
        listOf(0, 1).map { index ->
            val place = if (isRight) index else 1 - index
            Digit(number.text[index].toString(), place).apply { x = places[place] }
        }
    }

    /** Whether the digits are where they should be. */
    private var isRight = false

    /** What the number says, as it is written now. */
    private val written get() = number.text.toString().let { if (isRight) it else it.reversed() }.toInt()

    /** The digit the bar drinks, and how much of it is gone, from 0 to 1. */
    private var drunk: Digit? = null
    private var gone = 0f
    private var chosen: Digit? = null
    private var dragged: Digit? = null
    private val grip = PointF()
    private var moved = false
    private var quiet = 0f

    /** In the HARDCORE mode, since when they have not swapped. */
    private var since = 0f
    override val fuse = 30

    /** Whether the number reads as it should. */
    @VisibleForTesting
    internal val isInOrder get() = isRight

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isRight = savedInstanceState?.getBoolean(RIGHT) ?: false
        scene.takeNumber()
        filled = written
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(RIGHT, isRight)
    }

    /** What the bar opens with is no step. */
    override fun play(sound: Sound, speed: Float, share: Float) {
        if (sound != Sound.STEP || scene.time > 0) super.play(sound, speed, share)
    }

    /** The middle of the digits at rest. */
    private val middle get() = scene.baseline - scene.digit(0).height() / 2

    private fun touch(action: Int, finger: PointF) {
        if (drunk != null) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                dragged = digits.minBy { abs(it.x - finger.x) }.takeIf { abs(it.x - finger.x) < 62 && abs(finger.y - middle) < 70 }
                dragged?.let { grip.set(finger.x - it.x, finger.y - it.y) }
                moved = false
                quiet = 0f
            }
            MotionEvent.ACTION_MOVE -> dragged?.let {
                val x = finger.x - grip.x
                val y = finger.y - grip.y
                moved = moved || hypot(x - places[it.place], y) > STILL
                if (moved) {
                    it.x = x
                    it.y = y
                }
            }
            MotionEvent.ACTION_UP -> dragged?.let { drop(it) }
            MotionEvent.ACTION_CANCEL -> dragged = null
        }
    }

    private fun drop(digit: Digit) {
        dragged = null
        val other = places[1 - digit.place]
        when {
            moved && isInBar(digit) -> {
                chosen = null
                if (written + digit.text.toInt() == FULL) drunk = digit else if (isHard) fall() else shake()
            }
            moved -> {
                chosen = null
                if (!isHard && abs(digit.x - other) < abs(digit.x - places[digit.place])) swap()
            }
            isHard -> digit.hop = 1f
            chosen != null && chosen != digit -> swap()
            else -> {
                digit.hop = 1f
                chosen = digit
            }
        }
    }

    private fun isInBar(digit: Digit) = scene.baseline + digit.y > -TOUCHING && middle + digit.y < scene.dp(56) && abs(digit.x) < scene.reach + scene.dp(28)

    private fun swap() {
        digits.forEach { it.place = 1 - it.place }
        chosen = null
        isRight = !isRight
        filled = written
    }

    private fun step(seconds: Float) {
        quiet += seconds
        if (isHard && drunk == null) {
            since += seconds
            if (since > PACE_SECONDS) {
                since = 0f
                swap()
            }
        }
        digits.forEach {
            it.hop = (it.hop - seconds * 2.6f).coerceAtLeast(0f)
            if (it != dragged && it != drunk) {
                it.x = it.x.towards(places[it.place], 11f, seconds)
                it.y = it.y.towards(0f, 11f, seconds)
            }
        }
        if (quiet > CHOICE_SECONDS) {
            chosen = null
        }
        drunk?.let {
            // Into what is still empty
            it.x = it.x.towards(scene.reach * written / FULL, 14f, seconds)
            it.y = it.y.towards(-middle, 14f, seconds)
            gone = (gone + seconds / DRINK_SECONDS).coerceAtMost(1f)
            if (gone == 1f) filled = FULL
        }
    }

    /** The one that moves passes over the other. */
    private fun Canvas.paint() = digits.sortedBy { it == dragged || it == drunk }.forEach { digit ->
        // They go round each other
        val side = if (digit.place == 0) 1 else -1
        val between = (digit.x - places[0]) / (places[1] - places[0])
        val crossing = if (digit == dragged || digit == drunk) 0f else sin(between.coerceIn(0f, 1f) * PI.toFloat()) * side * -30
        val y = digit.y + crossing - sin(digit.hop * PI.toFloat()) * 20
        val size = if (digit == drunk) 1 - gone * gone else 1f
        val isChosen = digit == chosen || digit == dragged || digit == drunk
        // They cannot wait
        val trembles = if (isHard && drunk == null) ((since - PACE_SECONDS) / TREMBLING_SECONDS + 1).coerceIn(0f, 1f) else 0f
        withScale(size, size, digit.x, middle + y) {
            rotate(trembles * 6 * sin(since * 46 + digit.place * 2), digit.x, middle + y)
            drawText(digit.text, digit.x, scene.baseline + y, scene.lettering(if (isChosen) scene.fill else scene.ink))
        }
        if (digit == chosen) {
            drawLine(digit.x - 18, scene.baseline + 13, digit.x + 18, scene.baseline + 13, scene.line(scene.fill, 6f))
        }
    }

    private companion object {
        const val RIGHT = "right"
        const val STILL = 9f
        const val CHOICE_SECONDS = 3f
        const val DRINK_SECONDS = 0.3f

        /** In the HARDCORE mode: how often they swap, and how long they tremble before. */
        const val PACE_SECONDS = 2f
        const val TREMBLING_SECONDS = 0.5f

        /** Half the bar, and a little more. */
        const val TOUCHING = 10f
    }
}
