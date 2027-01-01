package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * The bar is full, yet it does not overflow as it does after each win: pull its edge until it covers the screen.
 *
 * HARDCORE: it only gives on the side it is pulled to, and shrinks back at once: up, then down, or the reverse.
 */
class OverflowingBar : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene87, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How far the bar reaches above and below its middle, and when it covers the screen by itself. */
    private var half = 0f
    private var isOverflowing = false

    /** Where the finger is, from the edge it took, and on which side. */
    private var grip: Float? = null
    private var way = 1

    private val thin get() = scene.dp(8)
    override val fuse = 20

    /** In the HARDCORE mode, how far each side reaches, from 0 to 1: above, then below. */
    private val sides = floatArrayOf(0f, 0f)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    /** Where the finger may go: beyond, the screen belongs to Android. */
    private fun limit() = (if (way > 0) scene.edges.bottom else -scene.edges.top) - scene.dp(EDGE_DP)

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (abs(finger.y) < half + scene.dp(GRIP_DP)) {
                grip = finger.y
                // Swollen by any touch: this is the way it gives
                half = max(half, thin * 4)
            }
            MotionEvent.ACTION_MOVE -> grip?.let { pull(finger.y, it) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> grip = null
        }
    }

    private fun pull(y: Float, from: Float) {
        way = if (y >= from) 1 else -1
        if (isHard) {
            pullSide(y, from)
            return
        }
        val start = thin * 4
        val share = (abs(y - from) / (limit() - abs(from).coerceAtMost(start))).coerceAtMost(1f)
        half = max(half.coerceAtMost(start), start + (scene.edges.bottom - scene.dp(EDGE_DP) - start) * share)
        if (share > ENOUGH) {
            isOverflowing = true
            grip = null
        }
    }

    /** One side reaches its edge, and lets go of the finger; with the other one still far enough, it overflows. */
    private fun pullSide(y: Float, from: Float) {
        val side = if (way > 0) 1 else 0
        val share = (abs(y - from) / (limit() - abs(from).coerceAtMost(thin * 4))).coerceAtMost(1f)
        sides[side] = max(sides[side], share)
        if (share < ENOUGH) return
        sides[side] = 1f
        grip = null
        play(Sound.PRESS)
        if (sides[1 - side] > LEFT) isOverflowing = true
    }

    private fun step(seconds: Float) {
        if (isHard && !isOverflowing) {
            for (side in sides.indices) if (grip == null || (way > 0) != (side == 1)) sides[side] = (sides[side] - seconds / SHRINKS).coerceAtLeast(0f)
        }
        if (isOverflowing) {
            half += scene.edges.bottom * seconds * 4
            if (half >= scene.edges.bottom) filled = FULL
        } else if (grip == null) {
            val rest = thin * (1 + max(0f, sin(scene.time * 2.2f)) * 0.9f)
            half = if (half == 0f) rest else half.towards(rest, if (half > thin * 2) 1.6f else 8f, seconds)
        }
    }

    private fun Canvas.paint() {
        val edges = scene.edges
        val grown = ((half - thin * 2) / (edges.bottom - thin * 2)).coerceIn(0f, 1f)
        val side = scene.reach + (edges.right - scene.reach) * grown
        val round = half.coerceAtMost(scene.dp(24)) * (1 - grown)
        // Each of its sides is on its own in the HARDCORE mode
        val top = if (isOverflowing || !isHard) half else thin * 2 + (-edges.top - thin * 2) * sides[0]
        val low = if (isOverflowing || !isHard) half else thin * 2 + (edges.bottom - thin * 2) * sides[1]
        drawRoundRect(-side, max(-top, edges.top), side, low, round, round, scene.solid(scene.fill))
    }

    private companion object {
        const val EDGE_DP = 48
        const val GRIP_DP = 44
        const val ENOUGH = 0.96f

        /** In the HARDCORE mode, how long a side takes to shrink back, and how far it must still be. */
        const val SHRINKS = 2.6f
        const val LEFT = 0.15f
    }
}
