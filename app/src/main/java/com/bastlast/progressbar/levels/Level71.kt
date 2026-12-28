package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sin

/**
 * The two digits of the number have swapped places: put them back, by dragging one onto the other or touching
 * them in turn. The number is that of the place of the level, which needs two different digits.
 */
class Level71 : Level() {
    private inner class Digit(val text: String, var place: Int) {
        var x = 0f
        var y = 0f
        var hop = 0f
    }

    private val scene: Scene by lazy { Scene(this, R.string.scene71, step = ::step, draw = { paint() }, touch = ::touch) }

    /** The middles of the two places, once the number is laid out. */
    private val places by lazy { listOf(0, 1).map { scene.digit(it).centerX() } }
    private val digits by lazy { listOf(0, 1).map { Digit(number.text[it].toString(), it).apply { x = places[it] } } }

    private var crossed = false
    private var solved = false
    private var level = 0f
    private var chosen: Digit? = null
    private var dragged: Digit? = null
    private val grip = PointF()
    private var moved = false
    private var quiet = 0f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.takeNumber()
    }

    private fun touch(action: Int, finger: PointF) {
        if (!crossed || solved) {
            return
        }
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                val middle = scene.baseline + scene.digit(0).height() / -2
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
            moved -> {
                chosen = null
                if (abs(digit.x - other) < abs(digit.x - places[digit.place])) swap()
            }
            chosen != null && chosen != digit -> swap()
            else -> {
                digit.hop = 1f
                chosen = digit
            }
        }
    }

    private fun swap() {
        digits.forEach { it.place = 1 - it.place }
        chosen = null
        if (crossed) {
            solved = true
        } else {
            crossed = true
        }
    }

    private fun step(seconds: Float) {
        if (!crossed && scene.time > TRUE_NUMBER_SECONDS) {
            swap()
        }
        quiet += seconds
        digits.forEach {
            it.hop = (it.hop - seconds * 2.6f).coerceAtLeast(0f)
            if (it != dragged) {
                it.x = it.x.towards(places[it.place], 11f, seconds)
                it.y = it.y.towards(0f, 11f, seconds)
            }
        }
        if (quiet > CHOICE_SECONDS) {
            chosen = null
        }
        if (solved && scene.time > 0) {
            level += seconds * 220
            filled = level.toInt()
        }
    }

    private fun Canvas.paint(): Unit = digits.forEach { digit ->
        // Each breathes on its own; after a while, they make as if to cross
        val side = if (digit.place == 0) 1 else -1
        val between = (digit.x - places[0]) / (places[1] - places[0])
        val crossing = if (digit == dragged) 0f else sin(between.coerceIn(0f, 1f) * PI.toFloat()) * side * -30
        val breath = if (crossed && !solved) sin(scene.time * 2.6f + digit.place * PI.toFloat()) * 3 else 0f
        val feint = if (crossed && !solved && dragged == null && scene.time > FEINT_AFTER) sin(scene.time * 2.2f).coerceAtLeast(0f) else 0f
        val hop = sin(digit.hop * PI.toFloat()) * 20
        val x = digit.x + feint * side * 15
        val y = digit.y + crossing + breath - hop - feint * side * 7
        val isChosen = digit == chosen || digit == dragged
        drawText(digit.text, x, scene.baseline + y, scene.lettering(if (isChosen) scene.fill else scene.ink))
        if (digit == chosen) {
            drawLine(x - 18, scene.baseline + 13, x + 18, scene.baseline + 13, scene.line(scene.fill, 6f))
        }
    }

    private companion object {
        const val TRUE_NUMBER_SECONDS = 0.8f
        const val STILL = 9f
        const val CHOICE_SECONDS = 3f
        const val FEINT_AFTER = 7f
    }
}
