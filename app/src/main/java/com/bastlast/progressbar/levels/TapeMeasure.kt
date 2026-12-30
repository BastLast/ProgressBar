package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.withTranslation
import androidx.core.view.isInvisible
import com.bastlast.progressbar.R
import com.bastlast.progressbar.Sound
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/** The bar is a measuring tape, which winds back as soon as it is let go. Its case has a brake. */
class TapeMeasure : Level() {
    private val scene: Scene by lazy { Scene(this, R.string.scene39, step = ::step, draw = { paint() }, touch = ::touch) }

    /** How much of the tape is out. */
    private var out = 0f
    private var grip: Float? = null
    private var braked = false
    private var pressed = 0f

    /** Where it was let go, to clack the harder, and what is left of the clack. */
    private var winding = 0f
    private var clack = 0f

    private val mouth get() = -scene.reach + CASE
    private val length get() = scene.reach - mouth

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene
        bar.isInvisible = true
    }

    private fun touch(action: Int, finger: PointF) {
        when (action) {
            MotionEvent.ACTION_DOWN -> if (finger.x < mouth - 12 && finger.y < CASE_TOP + 30 && finger.y > CASE_TOP - 65) {
                braked = !braked
                play(Sound.PRESS)
            } else if (abs(finger.x - mouth - out) < REACH && abs(finger.y) < REACH) {
                grip = finger.x - out
            }
            MotionEvent.ACTION_MOVE -> grip?.let { out = (finger.x - it).coerceIn(0f, length) }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                grip = null
                winding = out / length
            }
        }
    }

    private fun step(seconds: Float) {
        pressed = pressed.towards(if (braked) 1f else 0f, 22f, seconds)
        clack = (clack - seconds * 2).coerceAtLeast(0f)
        if (grip == null) {
            if (braked && out > length * LONG_ENOUGH) {
                out = length
                filled = FULL
            } else if (!braked && out > 0) {
                out = (out - REWIND * seconds).coerceAtLeast(0f)
                if (out == 0f && winding > 0.15f) {
                    clack = winding
                    play(Sound.CLICK)
                }
            }
        }
        filled = (out / length * FULL).toInt().coerceAtMost(FULL - 1)
    }

    private fun Canvas.paint() {
        // Its place is marked where every bar ends
        for (dash in -2..2) {
            drawLine(scene.reach, dash * 12f - 2, scene.reach, dash * 12f + 2, scene.line(scene.shade(0.6f), 4f))
        }
        val peeking = if (out == 0f && grip == null) max(0f, sin(scene.time * 2.5f)) * 14 else 0f
        val end = mouth + out + peeking
        drawRect(mouth - 20, -THICKNESS / 2, end, THICKNESS / 2, scene.solid(scene.fill))
        var tick = 1
        while (mouth + tick * TICK < end) {
            // It is printed from the hook, and comes out with it
            val x = end - tick * TICK
            drawLine(x, THICKNESS / 2 - 2, x, if (tick % 5 == 0) -4f else 5f, scene.line(scene.onFill, 2.5f))
            tick++
        }
        drawRoundRect(end - 5, -THICKNESS / 2 - 3, end + 5, THICKNESS / 2 + 13, 4f, 4f, scene.solid(scene.ground))
        drawRoundRect(end - 3, -THICKNESS / 2 - 1, end + 6, THICKNESS / 2 + 11, 3f, 3f, scene.solid(scene.ink))
        withTranslation(-scene.reach - abs(sin(clack * 5 * PI.toFloat())) * clack * 9) { case() }
    }

    private fun Canvas.case() {
        // The button jumps with the clack, for the eye to find it
        val button = CASE_TOP - 22 + 15 * pressed - sin(clack * PI.toFloat()) * 9
        drawRoundRect(24f, button, 72f, CASE_TOP + 8, 9f, 9f, scene.solid(scene.fill))
        for (ridge in 0..2) {
            drawLine(38f + ridge * 10, button + 6, 38f + ridge * 10, button + 11, scene.line(scene.onFill, 3f))
        }
        val body = Path().apply {
            addRoundRect(3f, CASE_TOP, CASE, CASE_BOTTOM, floatArrayOf(34f, 34f, 34f, 34f, 8f, 8f, 26f, 26f), Path.Direction.CW)
        }
        drawPath(body, scene.line(scene.ground, 11f))
        drawPath(body, scene.solid(scene.shade(0.28f)))
        drawPath(body, scene.line(scene.ink, 5f))
        val middle = (CASE_TOP + CASE_BOTTOM) / 2
        drawCircle(50f, middle, 27f, scene.solid(scene.ground))
        // The spring turns with the tape
        for (turn in 0..2) {
            drawArc(33f, middle - 17, 67f, middle + 17, out * 2 + turn * 120, 70f, false, scene.line(scene.fill, 5f))
        }
        drawCircle(50f, middle, 5f, scene.solid(scene.ink))
    }

    private companion object {
        const val CASE = 100f
        const val CASE_TOP = -58f
        const val CASE_BOTTOM = 42f
        const val THICKNESS = 30f
        const val TICK = 18f
        const val REACH = 56f
        const val LONG_ENOUGH = 0.96f

        /** Units per second: nobody is as fast. */
        const val REWIND = 1500f
    }
}
