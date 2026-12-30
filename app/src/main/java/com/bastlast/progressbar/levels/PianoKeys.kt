package com.bastlast.progressbar.levels

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.util.SparseArray
import android.view.MotionEvent
import androidx.core.util.size
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor

/** Seven piano keys to light together. They go out too fast to be pressed one by one: slide over them all. */
class PianoKeys : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene45, step = ::step, draw = { paint() }) }

    /** Seconds each key still has to shine, and how far it is pressed. */
    private val shining = FloatArray(KEYS)
    private val pressed = FloatArray(KEYS)
    private val fingers = SparseArray<PointF>()
    private var calm = 0f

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
            shining[key] = SHINE_SECONDS
        }
    }

    private fun step(seconds: Float) {
        calm = if (fingers.size > 0) 0f else calm + seconds
        // Counted before they fade: a slow phone does not make them shorter
        filled = shining.count { it > 0 } * FULL / KEYS
        for (key in 0 until KEYS) {
            pressed[key] = pressed[key].towards(if (shining[key] > 0) 1f else 0f, 20f, seconds)
            shining[key] = (shining[key] - seconds).coerceAtLeast(0f)
        }
    }

    private fun Canvas.paint() {
        // From time to time, a wave goes through the keys the way the finger should
        val wave = calm % 3 * 12 - 9
        val lifts = FloatArray(KEYS) { if (calm > 0) (1 - abs(wave - it) / 1.6f).coerceAtLeast(0f) * -12 else 0f }
        for (key in 0 until KEYS) {
            val x = (key - KEYS / 2) * PITCH
            val y = lifts[key] + pressed[key] * 7
            val shape = Path().apply {
                addRoundRect(x - 38, TOP + y, x + 38, BOTTOM + y, floatArrayOf(4f, 4f, 4f, 4f, 14f, 14f, 14f, 14f), Path.Direction.CW)
            }
            drawPath(shape, scene.solid(if (shining[key] > 0) scene.fill else scene.track))
            drawPath(shape, scene.line(if (shining[key] > 0) scene.fill else scene.shade(0.6f), 3f))
        }
        // The black keys are only there to say piano
        for (key in listOf(0, 1, 3, 4, 5)) {
            val x = (key - KEYS / 2 + 0.5f) * PITCH
            val y = (lifts[key] + lifts[key + 1]) / 2
            drawRoundRect(x - 21, TOP - 4 + y, x + 21, TOP + 56 + y, 7f, 7f, scene.solid(scene.ground))
            drawRoundRect(x - 17, TOP - 2 + y, x + 17, TOP + 52 + y, 5f, 5f, scene.solid(scene.shade(0.6f)))
        }
    }

    private companion object {
        const val KEYS = 7
        const val PITCH = 84f
        const val TOP = 48f
        const val BOTTOM = 166f
        const val SHINE_SECONDS = 0.6f
    }
}
