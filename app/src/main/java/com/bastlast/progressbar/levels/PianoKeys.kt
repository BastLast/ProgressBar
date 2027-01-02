package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.PointF
import android.os.Bundle
import android.util.SparseArray
import android.view.MotionEvent
import androidx.core.util.size
import com.bastlast.progressbar.R
import kotlin.math.ceil
import kotlin.math.floor

/**
 * Seven piano keys to light together. They go out too fast to be pressed one by one: slide over them all. Each lights a
 * candle: see [CandlePiano].
 *
 * In the hard version the finger goes there, back and there again, without leaving the keys.
 */
class PianoKeys : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene45, step = ::step, behind = true, draw = { piano.draw(this) }) }

    private val piano by lazy { CandlePiano(scene) }
    override val fuse = 15

    /** In the hard version, how many times they were all lit. */
    private var times = 0

    /** Seconds each key still has to shine. */
    private val shining = FloatArray(KEYS)
    private val fingers = SparseArray<PointF>()

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Several fingers are welcome, and the scene follows only one
        scene.setOnTouchListener { _, event ->
            follow(event)
            true
        }
    }

    private fun follow(event: MotionEvent) {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> event.actionIndex.let {
                val place = PointF(scene.toX(event.getX(it)), scene.toY(event.getY(it)))
                fingers.put(event.getPointerId(it), place)
                light(place, place)
            }
            MotionEvent.ACTION_MOVE -> for (index in 0 until event.pointerCount) {
                val last = fingers[event.getPointerId(index)] ?: continue
                val place = PointF(scene.toX(event.getX(index)), scene.toY(event.getY(index)))
                light(last, place)
                last.set(place)
            }
            MotionEvent.ACTION_POINTER_UP -> fingers.remove(event.getPointerId(event.actionIndex))
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> fingers.clear()
        }
    }

    /** Lights every key between two places: a fast finger is only seen here and there. */
    private fun light(from: PointF, to: PointF) {
        if (listOf(from, to).any { it.y < TOP - 14 || it.y > BOTTOM + 30 }) {
            return
        }
        val first = ceil(minOf(from.x, to.x) / PITCH + KEYS / 2f - 1).toInt()
        val last = floor(maxOf(from.x, to.x) / PITCH + KEYS / 2f).toInt()
        for (key in first.coerceAtLeast(0)..last.coerceAtMost(KEYS - 1)) {
            shining[key] = hard(SHINE_SECONDS, HARD_SHINE_SECONDS)
        }
    }

    private fun step(seconds: Float) {
        // Counted before they fade: a slow phone does not make them shorter
        val lit = shining.count { it > 0 }
        if (isHard) {
            if (filled < FULL) count(lit)
        } else {
            filled = lit * FULL / KEYS
        }
        val lasts = hard(SHINE_SECONDS, HARD_SHINE_SECONDS)
        for (key in 0 until KEYS) {
            // All burn on once it is won
            if (filled < FULL) shining[key] = (shining[key] - seconds).coerceAtLeast(0f)
            piano.flames[key] = shining[key] / lasts
        }
        piano.isPlayed = fingers.size > 0
        piano.step(seconds)
    }

    /** All blown out at once each time, and back to nothing for who lifts the finger. */
    private fun count(lit: Int) {
        if (lit == KEYS) {
            times++
            if (times < HARD_TIMES) shining.fill(0f)
        }
        // After the last key was counted: the finger may leave with it
        if (fingers.size == 0 && times < HARD_TIMES) times = 0
        filled = if (times == HARD_TIMES) FULL else (times * KEYS + lit % KEYS) * FULL / (KEYS * HARD_TIMES)
    }

    private companion object {
        const val KEYS = 7
        const val PITCH = 84f
        const val TOP = 48f
        const val BOTTOM = 166f
        const val SHINE_SECONDS = 0.75f
        const val HARD_SHINE_SECONDS = 0.55f
        const val HARD_TIMES = 3
    }
}
