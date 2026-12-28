package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * A tube of toothpaste, to squeeze from its very bottom up to the cap in one stroke: what is left behind the
 * finger never comes out, and all goes back in when the finger leaves.
 */
class Level95 : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene95, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Where the finger landed and how far it went, from 0, the bottom, to 1, the cap. */
    private var from: Float? = null
    private var at = 0f
    private var out = 0f

    /** How swollen each slice of the tube is. */
    private val slices = FloatArray(SLICES) { 1f }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
    }

    private fun touch(action: Int, finger: PointF) {
        val place = (finger.x - LEFT) / LENGTH
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.y - Y) < 88 && place in -0.12f..1.05f) {
                at = place.coerceIn(0f, 1f)
                from = if (at < BOTTOM) 0f else at
            }
            MotionEvent.ACTION_MOVE -> if (from != null) at = max(at, place.coerceIn(0f, 1f))
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (from != null && out > 0.05f) shake()
                from = null
            }
        }
    }

    private fun step(seconds: Float) {
        val start = from
        out = if (start != null) out.towards(at - start, 26f, seconds) else (out - seconds * 1.8f).coerceAtLeast(0f)
        // Now and then the bottom swells: that is where to press
        val nudges = start == null && scene.time % 4 > 3.4f
        for (slice in slices.indices) {
            val place = (slice + 0.5f) / SLICES
            val goal = when {
                start == null -> if (nudges && place < 0.2f) 1.35f else 1f
                place < start -> if (at > start) 1.3f else 1.1f
                place < at -> 0.14f
                else -> 1f
            }
            slices[slice] = slices[slice].towards(goal, 16f, seconds)
        }
        filled = if (start == 0f && out >= SQUEEZED) FULL else (out * FULL).toInt().coerceAtMost(FULL - 1)
    }

    /** Thin where it is welded, round at the cap. */
    private fun thickness(slice: Int): Float {
        val place = (slice + 0.5f) / SLICES
        return slices[slice] * (15 + 39 * min(1f, place * 2.6f) * if (place > 0.95f) 0.78f else 1f)
    }

    private fun tube(size: Float, inset: Float) = Path().apply {
        moveTo(LEFT, Y - 13 * size)
        for (slice in 0 until SLICES) lineTo(sliceX(slice), Y - thickness(slice) * size + inset)
        lineTo(LEFT + LENGTH - inset, Y - 22 * size)
        lineTo(LEFT + LENGTH - inset, Y + 22 * size)
        for (slice in SLICES - 1 downTo 0) lineTo(sliceX(slice), Y + thickness(slice) * size - inset)
        lineTo(LEFT, Y + 13 * size)
        close()
    }

    private fun sliceX(slice: Int) = LEFT + (slice + 0.5f) / SLICES * LENGTH

    private fun Canvas.paint() {
        val end = LEFT + LENGTH
        if (out > 0.02f) {
            val paste = Path().apply {
                moveTo(end + 26, Y)
                for (wave in 0..24) lineTo(end + 30 + wave / 24f * out * (scene.reach - end - 40), Y + sin(wave * 0.7f) * 7 * min(1f, wave / 6f))
            }
            drawPath(paste, scene.line(scene.ground, 40f))
            drawPath(paste, scene.line(scene.fill, 32f))
        }
        val skin = tube(1f, 0f)
        drawPath(skin, scene.solid(scene.shade(0.2f)))
        drawPath(skin, scene.line(scene.ink, 4f))
        drawPath(tube(0.72f, 0f), scene.solid(scene.fill))
        // The weld at the bottom, with its folds, and the neck
        drawRoundRect(LEFT - 18, Y - 40, LEFT + 2, Y + 40, 4f, 4f, scene.solid(scene.ink))
        for (fold in -3..3) {
            drawLine(LEFT - 12, Y + fold * 10, LEFT - 4, Y + fold * 10, scene.line(scene.ground, 2.5f))
        }
        drawRoundRect(end - 2, Y - 25, end + 26, Y + 25, 4f, 4f, scene.solid(scene.ink))
        for (groove in 0..2) {
            drawLine(end + 5 + groove * 7, Y - 17, end + 5 + groove * 7, Y + 17, scene.line(scene.ground, 2.5f))
        }
    }

    private companion object {
        const val Y = 118f
        const val LEFT = -292f
        const val LENGTH = 430f
        const val SLICES = 24

        /** This much of the tube counts as its bottom: it is not wider than a thumb. */
        const val BOTTOM = 0.12f
        const val SQUEEZED = 0.96f
    }
}
