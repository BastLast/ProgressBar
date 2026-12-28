package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import androidx.annotation.VisibleForTesting
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import androidx.core.view.doOnLayout
import com.bastlast.progressbar.R
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

/** Someone unlocked this level with greasy fingers: draw the pattern again, along the mark they left. */
class Level93 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene93, step = ::step, draw = { paint() }, touch = ::touch) }
    private var pattern = 0
    private var misses = 0

    /** The dots gone through, and the finger that draws. */
    private val drawn = mutableListOf<Int>()
    private var finger: PointF? = null
    private var trembling = 0f
    private var grease = FAINT

    @VisibleForTesting
    internal val path get() = PATTERNS[pattern].map(Char::digitToInt)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pattern = savedInstanceState?.getInt(PATTERN) ?: Random.nextInt(PATTERNS.size)
        misses = savedInstanceState?.getInt(MISSES) ?: 0
        scene.doOnLayout {
            bar.translationY = BAR_Y * scene.unit
            number.translationX = bar.left.toFloat() - number.left
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(PATTERN, pattern)
        outState.putInt(MISSES, misses)
    }

    private fun touch(action: Int, at: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                drawn.clear()
                finger = PointF(at.x, at.y)
                goThrough(at.x, at.y)
            }
            MotionEvent.ACTION_MOVE -> finger?.let {
                // A fast finger is only seen here and there
                val steps = (hypot(at.x - it.x, at.y - it.y) / 10).toInt() + 1
                for (step in 1..steps) {
                    goThrough(it.x + (at.x - it.x) * step / steps, it.y + (at.y - it.y) * step / steps)
                }
                it.set(at)
            }
            MotionEvent.ACTION_UP -> letGo()
            MotionEvent.ACTION_CANCEL -> {
                finger = null
                drawn.clear()
            }
        }
    }

    private fun goThrough(x: Float, y: Float) {
        val dot = (0..8).firstOrNull { hypot(dotX(it) - x, dotY(it) - y) < REACH } ?: return
        if (dot !in drawn) {
            drawn += dot
            scene.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
    }

    private fun letGo() {
        finger = null
        if (drawn == path || drawn == path.reversed()) {
            filled = FULL
            return
        }
        if (drawn.size > 1) {
            misses++
            trembling = 1f
            shake()
        }
        drawn.clear()
    }

    private fun step(seconds: Float) {
        trembling = (trembling - seconds * 2.5f).coerceAtLeast(0f)
        // Plainer after each miss, and little by little for who only looks
        val waited = ((scene.time - PATIENCE) / PATIENCE).coerceIn(0f, 1f) * 0.12f
        grease = grease.towards((FAINT + misses * 0.09f + waited).coerceAtMost(PLAIN), 3f, seconds)
    }

    private fun Canvas.paint() {
        smear()
        val shaken = sin(trembling * 40) * trembling * 7
        for (dot in 0..8) {
            drawCircle(dotX(dot) + shaken, dotY(dot), if (dot in drawn) 13f else 9f, scene.solid(if (dot in drawn) scene.fill else scene.ink))
        }
        if (drawn.isNotEmpty()) {
            val line = Path().apply {
                drawn.forEachIndexed { index, dot -> if (index == 0) moveTo(dotX(dot), dotY(dot)) else lineTo(dotX(dot), dotY(dot)) }
                finger?.let { lineTo(it.x, it.y) }
            }
            drawPath(line, scene.line(scene.fill, 8f))
        }
    }

    private fun Canvas.smear() {
        val trail = Path().apply {
            path.forEachIndexed { index, dot -> if (index == 0) moveTo(dotX(dot), dotY(dot)) else lineTo(dotX(dot), dotY(dot)) }
        }
        // Fading towards its edges, as grease does
        for (width in listOf(42f, 34f, 26f)) {
            drawPath(trail, scene.line(scene.ink.faded(grease / 2.4f), width))
        }
        for (end in listOf(path.first(), path.last())) {
            withTranslation(dotX(end), dotY(end)) { withRotation(if (end == path.first()) -18f else 14f) { print() } }
        }
    }

    /** A fingerprint, with its ridges. */
    private fun Canvas.print() {
        val clear = (grease * 1.9f).coerceAtMost(0.8f)
        for (ridge in 1..4) {
            val wide = ridge * 6.5f
            val high = ridge * 8.5f
            drawArc(-wide, -high, wide, high, 150f, 240f, false, scene.line(scene.ink.faded(clear), 2.5f))
            if (ridge > 1) drawArc(-wide, -high, wide, high, 50f, 70f, false, scene.line(scene.ink.faded(clear), 2.5f))
        }
    }

    internal companion object {
        /** Six dots each, every one next to the one before. */
        val PATTERNS = listOf("012467", "210345", "048763", "630148", "134576", "254367", "852146", "034125", "741036", "678540")
        private const val PATTERN = "pattern"
        private const val MISSES = "misses"
        private const val BAR_Y = 178f
        private const val FAINT = 0.13f
        private const val PLAIN = 0.55f
        private const val PATIENCE = 20f
        private const val REACH = 34f
        private const val APART = 104f

        fun dotX(dot: Int) = -40 + (dot % 3 - 1) * APART

        fun dotY(dot: Int) = 4 + (dot / 3 - 1) * APART
    }
}
