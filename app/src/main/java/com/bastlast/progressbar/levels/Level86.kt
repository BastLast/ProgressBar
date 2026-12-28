package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.Path
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.os.SystemClock
import android.view.MotionEvent
import androidx.core.graphics.withClip
import androidx.core.graphics.withRotation
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.PI
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** What fills the bar is stuck at the bottom of a bottle: turn the phone upside down, then tap or shake it. */
class Level86 : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    private val scene: Scene by lazy { Scene(this, R.string.scene86, step = ::step, draw = { paint() }, touch = ::touch) }

    private val gravity = FloatArray(3)
    private var readings = 0

    /** How long the phone has been upside down, and since when it no longer is: a tap blurs that for an instant. */
    private var upsideDown = 0f
    private var upright = 0f
    private var lastTap = 0L
    private var taps = 0

    /** What falls to the bar, each on its way from 0 to 1, and what has reached it. */
    private val blobs = mutableListOf<Float>()
    private var landed = 0
    private var dripped = false
    private var drop = 0f

    private var jolt = 0f
    private var nudge = 0f
    private var sauce = 1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    override fun onSensorChanged(event: SensorEvent) {
        val kept = if (readings++ == 0) 0f else SMOOTHING
        val (x, y) = event.onScreen(this)
        val pull = floatArrayOf(x, y, event.values[2])
        val change = sqrt(pull.indices.fold(0f) { sum, i -> sum + (pull[i] - gravity[i]) * (pull[i] - gravity[i]) })
        gravity.indices.forEach { gravity[it] = gravity[it] * kept + pull[it] * (1 - kept) }
        val now = SystemClock.uptimeMillis()
        if (kept > 0 && change > TAP && now - lastTap > APART_MS) {
            lastTap = now
            tap()
        }
    }

    /** The right way up, the sauce only jumps and falls back. */
    private fun tap() {
        jolt = 1f
        if (upsideDown >= SETTLED_SECONDS && taps < TAPS) {
            taps++
            blobs += 0f
        }
    }

    private fun touch(action: Int, finger: PointF) {
        if (action == MotionEvent.ACTION_DOWN && hypot(finger.x, finger.y - MIDDLE) < 100) {
            nudge = 1f
        }
    }

    private fun step(seconds: Float) {
        if (gravity[1] < -UPSIDE_DOWN) {
            upsideDown += seconds
            upright = 0f
        } else {
            upright += seconds
            if (upright > FORGIVEN_SECONDS) upsideDown = 0f
        }
        jolt = (jolt - seconds * 2.5f).coerceAtLeast(0f)
        nudge = (nudge - seconds * 1.5f).coerceAtLeast(0f)
        sauce = sauce.towards(1 - 0.9f * taps / TAPS, 10f, seconds)
        // Turned over and no more, it gives a single drop
        if (upsideDown > DRIP_AFTER_SECONDS) dripped = true
        if (dripped) drop = min(1f, drop + seconds / FALL_SECONDS)
        for (i in blobs.indices) blobs[i] += seconds / FALL_SECONDS
        landed += blobs.count { it >= 1 }
        blobs.removeAll { it >= 1 }
        filled = if (landed == TAPS) FULL else maxOf(if (drop == 1f) DRIP else 0, landed * FULL / TAPS)
    }

    private fun Canvas.paint() {
        if (dripped && drop < 1) blob(drop, 9f)
        blobs.forEach { blob(it, 17f) }
        withTranslation(0f, BASE) {
            withRotation(sin(nudge * 4 * PI.toFloat()) * nudge * 9 + sin(jolt * 6 * PI.toFloat()) * jolt * 4) { bottle() }
        }
    }

    /** Stuck to the inside until the neck, then falling faster and faster. */
    private fun Canvas.blob(way: Float, size: Float) {
        val y = BASE - 40 + (0 - BASE + 40) * way * way
        val long = size * (1 + way * 0.7f)
        drawOval(-size * 0.62f, y - long, size * 0.62f, y + long, scene.solid(scene.fill))
    }

    /** Its origin is the middle of its base, its mouth is towards the bar. */
    private fun Canvas.bottle() {
        val glass = Path().apply {
            moveTo(-15f, -TALL)
            lineTo(-15f, -TALL + 30)
            cubicTo(-17f, -TALL + 58, -46f, -TALL + 56, -46f, -TALL + 88)
            lineTo(-46f, -12f)
            quadTo(-46f, 0f, -34f, 0f)
            lineTo(34f, 0f)
            quadTo(46f, 0f, 46f, -12f)
            lineTo(46f, -TALL + 88)
            cubicTo(46f, -TALL + 56, 17f, -TALL + 58, 15f, -TALL + 30)
            lineTo(15f, -TALL)
        }
        withClip(glass) {
            // It sticks to the bottom, higher along the sides, whichever way the bottle is held
            val top = -58 * sauce - sin(jolt * PI.toFloat()) * 16
            val content = Path().apply {
                moveTo(-50f, 4f)
                lineTo(-50f, top - 8)
                quadTo(-30f, top + 12, -12f, top + 2 + sin(scene.time * 2) * 2)
                quadTo(12f, top - 12 * jolt - 4, 24f, top + 6)
                quadTo(40f, top + 8, 50f, top - 12)
                lineTo(50f, 4f)
                close()
            }
            drawPath(content, scene.solid(scene.fill))
        }
        // A thin blank between the glass and what it holds, which may be of the same colour
        drawPath(glass, scene.line(scene.ground, 13f))
        drawPath(glass, scene.line(scene.ink, 5f))
        // The thread of the cap that is off, and a tomato for a label
        for (y in listOf(9f, 18f)) drawLine(-15f, -TALL + y, 15f, -TALL + y, scene.line(scene.ink, 3f))
        withTranslation(0f, -76f) {
            drawCircle(0f, 0f, 17f, scene.solid(scene.ground))
            drawCircle(0f, 0f, 17f, scene.line(scene.ink, 3.5f))
            for (leaf in listOf(-11f, 0f, 11f)) drawLine(0f, -15f, leaf, -8f + if (leaf == 0f) 4 else 0, scene.line(scene.ink, 3.5f))
        }
    }

    private companion object {
        const val BASE = 196f
        const val TALL = 172f
        const val MIDDLE = 110f
        const val UPSIDE_DOWN = 4f
        const val SMOOTHING = 0.85f

        /** In m/s² away from what the phone felt just before: a finger tapping its back is enough. */
        const val TAP = 3f
        const val APART_MS = 180L
        const val TAPS = 5
        const val SETTLED_SECONDS = 0.5f
        const val FORGIVEN_SECONDS = 0.4f
        const val DRIP_AFTER_SECONDS = 0.6f
        const val FALL_SECONDS = 0.45f
        const val DRIP = 3
    }
}
