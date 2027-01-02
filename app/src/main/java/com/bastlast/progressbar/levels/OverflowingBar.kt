package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import com.bastlast.progressbar.Sounds
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.pow
import kotlin.math.sin

/**
 * The bar is full, yet it does not overflow as it does after each win: pull its edge until it covers the screen. It is the
 * closed mouth of a huge sleepy face, which yawns as it is pulled.
 *
 * HARDCORE: it only gives on the side it is pulled to, and shrinks back at once: up, then down, or the reverse. These are
 * two jaws, which close again.
 */
class OverflowingBar : Level() {
    private val face: Scene by lazy { Scene(this, R.string.scene87, behind = true, draw = { paintFace() }) }

    /** The mouth goes over the number. */
    private val scene: Scene by lazy { Scene(this, R.string.scene87, step = ::step, draw = { paint() }, touch = ::touch).apply { importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO } }
    private val crayon by lazy { Crayon(face) }
    private val over by lazy { Crayon(scene) }

    /** What is left of the look of its eye and of the burst of its bubble, and when the next one may come. */
    private var peek = 0f
    private var burst = 0f
    private var bubbleAt = 0f

    /** How far the bar reaches above and below its middle, and when it covers the screen by itself. */
    private var half = 0f
    private var isOverflowing = false

    /** Where the finger is, from the edge it took, and on which side. */
    private var grip: Float? = null
    private var way = 1
    private var startX = 0f
    private var isAskew = false

    /** How far it was open when it was taken: it goes on from there. */
    private var opened = 0f

    private val thin get() = scene.dp(8)
    override val fuse = 20

    /** In the HARDCORE mode, how far each side reaches, from 0 to 1: above, then below. */
    private val sides = floatArrayOf(0f, 0f)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        face
        scene
        bar.isInvisible = true
    }

    override fun onPause() {
        super.onPause()
        Sounds.stop(Sound.TROMBONE)
    }

    /** Where the finger may go: beyond, the screen belongs to Android. */
    private fun limit() = (if (way > 0) scene.edges.bottom else -scene.edges.top) - scene.dp(EDGE_DP)

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> {
                peek = 1f
                if (scene.time > bubbleAt) play(Sound.CLICK)
                pop()
                if (abs(finger.y) < half + scene.dp(GRIP_DP)) {
                    grip = finger.y
                    startX = finger.x
                    isAskew = false
                    opened = if (isHard) 0f else grown
                    // Swollen by any touch: this is the way it gives
                    half = max(half, thin * 4)
                }
            }
            MotionEvent.ACTION_MOVE -> grip?.let {
                // It is long enough already: pulled that way, it does not give
                if (!isAskew && abs(finger.x - startX) > 60 && abs(finger.y - it) < 24) {
                    isAskew = true
                    shake()
                }
                pull(finger.y, it)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                // So far open, it goes on by itself
                if (!isHard && grip != null && action == MotionEvent.ACTION_UP && grown > GOES_ON) isOverflowing = true
                grip = null
            }
        }
    }

    private fun pop() {
        if (scene.time > bubbleAt) burst = 1f
        bubbleAt = scene.time + 3
    }

    private fun pull(y: Float, from: Float) {
        way = if (y >= from) 1 else -1
        if (isHard) {
            pullSide(y, from)
            return
        }
        val start = thin * 4
        val share = (abs(y - from) / (limit() - abs(from).coerceAtMost(start))).coerceAtMost(1f)
        half = max(start, start + (scene.edges.bottom - scene.dp(EDGE_DP) - start) * (opened + (1 - opened) * share))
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
        if (sides[1 - side] > LEFT) {
            isOverflowing = true
            isSettled = true
        }
    }

    /** How far it is open at most, from 0 to 1. */
    private val grown get() = ((half - thin * 2) / (scene.edges.bottom - thin * 2)).coerceIn(0f, 1f)
    private val isTwoSided get() = isHard
    private val up get() = if (isTwoSided) sides[0] else grown
    private val low get() = if (isTwoSided) sides[1] else grown

    private fun step(seconds: Float) {
        peek = max(0f, peek - seconds * 0.5f)
        burst = max(0f, burst - seconds * 3)
        val wide = max(up, low)
        // A hand on it only swells it
        val isYawning = wide > YAWNS
        if (isYawning) pop()
        Sounds.loop(this, Sound.TROMBONE, if (isYawning && filled < FULL) (wide * 1.5f).coerceAtMost(1f) else 0f, 2f.pow((-12 + 5 * wide) / 12))
        if (isHard && !isOverflowing) {
            for (side in sides.indices) if (grip == null || (way > 0) != (side == 1)) sides[side] = (sides[side] - seconds / SHRINKS).coerceAtLeast(0f)
        }
        if (isOverflowing && isHard) {
            // The jaws open from where they are
            for (side in sides.indices) sides[side] = (sides[side] + seconds * 4).coerceAtMost(1f)
            if (sides.all { it == 1f }) filled = FULL
        } else if (isOverflowing) {
            half += scene.edges.bottom * seconds * 4
            if (half >= scene.edges.bottom) filled = FULL
        } else if (grip == null) {
            val rest = thin * (1 + max(0f, sin(scene.time * 2.2f)) * 0.9f)
            half = if (half == 0f) rest else half.towards(rest, if (half > thin * 2) 1.6f else 8f, seconds)
        }
    }

    private fun Canvas.paintFace() = crayon.run {
        canvas = this@paintFace
        val edges = scene.edges
        sleepyFace(edges.right + 4, edges.top, edges.bottom, up, low, peek, ((max(up, low) - 0.1f) * 2.5f).coerceIn(0f, 1f))
    }

    private fun Canvas.paint() = over.run {
        canvas = this@paint
        val edges = scene.edges
        val side = scene.reach + if (isTwoSided) 0f else (edges.right - scene.reach) * grown
        // Each of its sides is on its own in the HARDCORE mode
        val top = if (isTwoSided) half + (-edges.top - half) * sides[0] else half
        val end = if (isTwoSided) half + (edges.bottom - half) * sides[1] else half
        lips(side, max(-top, edges.top), end, isHard)
        mouth(side, max(-top, edges.top), end, isHard)
        // It grows with the mouth, as it breathes
        if (burst > 0 || scene.time > bubbleAt) snoreBubble(32f, -33f, max(0f, sin(scene.time * 2.2f)), burst)
    }

    private companion object {
        const val EDGE_DP = 48
        const val GRIP_DP = 44
        const val ENOUGH = 0.96f

        /** From where it goes on by itself once let go. */
        const val GOES_ON = 0.72f

        /** How far it opens before it yawns. */
        const val YAWNS = 0.1f

        /** In the HARDCORE mode, how long a side takes to shrink back, and how far it must still be. */
        const val SHRINKS = 2.6f
        const val LEFT = 0.15f
    }
}
