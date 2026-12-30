package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.os.SystemClock
import androidx.core.graphics.withClip
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** The bar wants to sleep: rock the phone from side to side, as slowly as its cradle. Shaking wakes it up. */
class Lullaby : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val sketch by lazy { Sketch(this, R.string.scene46, ::step) { drawLevel(it) } }
    private var seconds = 0f
    private var lastEvent = 0L

    /** How far the phone leans to its side, in degrees, and the end of the swing going on. */
    private var lean: Float? = null
    private var end = 0f
    private var endTime = 0L
    private var lastEnd = 0f
    private var lastEndTime = 0L
    private var toTheRight = true

    private var asleep = 0f
    private var awakeUntil = 0L

    /** How open the eyes are. */
    private var open = HALF_OPEN

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        sketch.keepScreenOn = true
        sketch.show(over = true)
        every(Sketch.FRAME_MS) { sketch.tick() }
    }

    override fun onResume() {
        lean = null
        super.onResume()
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (right, up) = event.onScreen(this)
        val z = event.values[2]
        val now = event.timestamp / 1_000_000
        if (abs(sqrt(right * right + up * up + z * z) - GRAVITY) > SHAKEN) {
            wake()
        }
        val angle = Math.toDegrees(atan2(right, hypot(up, z)).toDouble()).toFloat()
        val before = lean
        if (before == null) {
            lean = angle
            end = angle
            lastEnd = angle
            endTime = now
            lastEndTime = now
        } else {
            val leaning = before + (angle - before) * min(1f, (now - lastEvent) / SMOOTHING_MS)
            lean = leaning
            follow(leaning, now)
        }
        lastEvent = now
    }

    /** A swing is over once the phone has clearly turned back. */
    private fun follow(angle: Float, now: Long) {
        if (if (toTheRight) angle >= end else angle <= end) {
            end = angle
            endTime = now
        } else if (abs(angle - end) > TURNED_BACK) {
            val lasted = endTime - lastEndTime
            if (abs(end - lastEnd) in SMALLEST_SWING..LARGEST_SWING && lasted in SHORTEST_SWING_MS..LONGEST_SWING_MS) {
                asleep += 1f / SWINGS
                filled = (asleep * FULL + 0.5f).toInt()
            }
            lastEnd = end
            lastEndTime = endTime
            toTheRight = !toTheRight
            end = angle
            endTime = now
        }
    }

    private fun wake() {
        val now = SystemClock.uptimeMillis()
        if (now > awakeUntil) {
            asleep = (asleep - 1f / 3).coerceAtLeast(0f)
            if (filled > 0) {
                shake()
            }
            filled = (asleep * FULL).toInt()
        }
        awakeUntil = now + AWAKE_MS
    }

    private fun step(elapsed: Float) {
        seconds += elapsed
        val goal = if (SystemClock.uptimeMillis() < awakeUntil) 1f else HALF_OPEN * (1 - asleep)
        open += (goal - open) * min(1f, elapsed * if (goal > open) 20 else 4)
    }

    private fun Sketch.drawLevel(canvas: Canvas) {
        val swing = sin(seconds * 2 * PI.toFloat() / PERIOD_S)
        val x = width / 2f
        val eyes = number.y + number.height * 0.33f
        for (side in listOf(-1, 1)) {
            drawEye(canvas, x + side * 27 * dp, eyes)
        }
        drawCradle(canvas, x, (bar.bottom + height) / 2f + 52 * dp, swing)
    }

    /** An eye of the number, its lid as low as it is sleepy. */
    private fun Sketch.drawEye(canvas: Canvas, x: Float, y: Float) {
        val radius = 18 * dp
        canvas.drawCircle(x, y, radius + 4 * dp, solid(ground))
        val lid = y + radius * (1 - 2 * open)
        canvas.withClip(x - radius * 2, lid, x + radius * 2, y + radius * 2) {
            canvas.drawCircle(x, y + 3 * dp, 8 * dp, solid(ink))
        }
        canvas.drawCircle(x, y, radius, stroke(ink, 3f))
        val half = sqrt((radius * radius - (lid - y) * (lid - y)).coerceAtLeast(0f))
        if (open < 0.95f) {
            canvas.drawLine(x - half, lid, x + half, lid, stroke(ink, 3f))
        }
        if (open < 0.12f) {
            // Shut, with its lashes
            for (i in -1..1) {
                canvas.drawLine(x + i * 7 * dp, y + radius, x + i * 10 * dp, y + radius + 6 * dp, stroke(ink, 2.5f))
            }
        }
    }

    /** It rocks on its curved foot, at the pace the bar falls asleep to. */
    private fun Sketch.drawCradle(canvas: Canvas, x: Float, floor: Float, swing: Float) {
        val curve = 150 * dp
        val angle = swing * 11
        canvas.withTranslation(Math.toRadians(angle.toDouble()).toFloat() * curve, 0f) {
            canvas.rotate(angle, x, floor - curve)
            canvas.drawArc(x - curve, floor - 2 * curve, x + curve, floor, 64f, 52f, false, stroke(ink, 4f))
            for (side in listOf(-1, 1)) {
                canvas.drawLine(x + side * 34 * dp, floor - 34 * dp, x + side * 42 * dp, floor - 7 * dp, stroke(ink, 4f))
            }
            val hood = Path().apply {
                moveTo(x - 60 * dp, floor - 66 * dp)
                cubicTo(x - 66 * dp, floor - 112 * dp, x - 18 * dp, floor - 116 * dp, x - 8 * dp, floor - 66 * dp)
                close()
            }
            canvas.drawPath(hood, solid(ground))
            canvas.drawPath(hood, stroke(ink, 4f))
            val basket = Path().apply {
                moveTo(x - 62 * dp, floor - 66 * dp)
                lineTo(x + 62 * dp, floor - 66 * dp)
                cubicTo(x + 58 * dp, floor - 18 * dp, x + 34 * dp, floor - 18 * dp, x, floor - 18 * dp)
                cubicTo(x - 34 * dp, floor - 18 * dp, x - 58 * dp, floor - 18 * dp, x - 62 * dp, floor - 66 * dp)
                close()
            }
            canvas.drawPath(basket, solid(fill))
            canvas.drawLine(x - 40 * dp, floor - 52 * dp, x + 40 * dp, floor - 52 * dp, stroke(ground, 3f))
        }
    }

    private companion object {
        const val GRAVITY = 9.81f
        const val SHAKEN = 6f
        const val SMOOTHING_MS = 90f

        /** From one side to the other: at least five degrees each way. */
        const val SMALLEST_SWING = 10f
        const val LARGEST_SWING = 90f
        const val SHORTEST_SWING_MS = 500L
        const val LONGEST_SWING_MS = 2_600L
        const val TURNED_BACK = 3f
        const val SWINGS = 6
        const val PERIOD_S = 2.8f
        const val HALF_OPEN = 0.5f
        const val AWAKE_MS = 1_300L
    }
}
