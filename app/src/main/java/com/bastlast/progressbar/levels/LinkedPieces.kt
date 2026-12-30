package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.core.graphics.withScale
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.sin

/** The bar is in five pieces, and each one touched turns over with its neighbours. Three touches are enough. */
class LinkedPieces : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene47, step = ::step, draw = { paint() }, touch = ::touch) }

    /** Chosen: half of the ways to start could never be solved. */
    private val on = booleanArrayOf(false, true, true, true, false)
    private val shown = FloatArray(PIECES) { if (on[it]) 1f else 0f }

    /** The last piece touched, and for how long: its neighbours follow it a little later. */
    private var touched = -1
    private var since = 0f

    private val pitch get() = 2 * scene.reach / PIECES

    /** The second clue: the piece to touch now beats. */
    private val isBeating get() = findViewById<View>(R.id.hints).isVisible && !findViewById<View>(R.id.more).isVisible

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        if (action != MotionEvent.ACTION_DOWN || abs(finger.y - MIDDLE) > HALF + 16 || on.all { it }) {
            return
        }
        val piece = floor((finger.x + scene.reach) / pitch).toInt()
        if (piece !in on.indices) {
            return
        }
        play(Sound.PRESS)
        // Those still waiting for the last touch do not wait any more
        touched = piece
        since = 0f
        around(piece).forEach { on[it] = !on[it] }
        filled = (on.count { it } * FULL / PIECES).coerceAtMost(FULL - 1)
    }

    private fun around(piece: Int) = (piece - 1..piece + 1).filter { it in on.indices }

    private fun step(seconds: Float) {
        since += seconds
        for (piece in on.indices) {
            if (piece == touched || since > LATER || abs(piece - touched) > 1) {
                shown[piece] = shown[piece].towards(if (on[piece]) 1f else 0f, 16f, seconds)
            }
        }
        if (shown.all { it > 0.97f }) {
            filled = FULL
        }
    }

    /** The first touch of the shortest way to the end: the order of the touches does not matter. */
    private fun next(): Int? = (1 until (1 shl PIECES)).filter { touches ->
        on.indices.all { piece -> on[piece] != (around(piece).count { touches shr it and 1 == 1 } % 2 == 1) }
    }.minByOrNull(Integer::bitCount)?.let(Integer::numberOfTrailingZeros)

    private fun Canvas.paint() {
        val beating = if (isBeating) next() else null
        for (piece in on.indices) {
            val pushed = if (piece == touched) sin((since * 5).coerceAtMost(1f) * PI.toFloat()) * -0.07f else 0f
            val beat = if (piece == beating) maxOf(0f, sin(scene.time * 7)) else 0f
            withTranslation((piece - PIECES / 2) * pitch, MIDDLE) {
                withScale(1 + pushed + beat * 0.05f, 1 + pushed + beat * 0.12f) { piece(shown[piece], beat) }
            }
        }
    }

    /** Full it is a slab, empty a hollow frame. */
    private fun Canvas.piece(full: Float, beat: Float) {
        val side = pitch / 2 - 5
        drawRoundRect(-side, -HALF, side, HALF, 16f, 16f, scene.solid(scene.track))
        drawRoundRect(-side, -HALF, side, HALF, 16f, 16f, scene.line(scene.shade(0.5f + beat / 2), 3f + beat * 3))
        if (full > 0.02f) {
            val wide = (side - 7) * full
            drawRoundRect(-wide, 7 - HALF, wide, HALF - 7, 10f, 10f, scene.solid(scene.fill))
        }
    }

    private companion object {
        const val PIECES = 5
        const val MIDDLE = 34f
        const val HALF = 34f
        const val LATER = 0.11f
    }
}
