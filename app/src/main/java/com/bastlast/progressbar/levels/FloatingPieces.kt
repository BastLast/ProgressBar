package com.bastlast.progressbar.levels

import android.graphics.Canvas
import android.graphics.PointF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.os.Bundle
import android.view.MotionEvent
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.withTranslation
import com.bastlast.progressbar.R
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.sqrt
import kotlin.math.tanh
import kotlin.random.Random

/** Pieces float at several depths. From a single angle, never the same, they make a bar: find it, and hold it. */
class FloatingPieces : SensorLevel(Sensor.TYPE_ACCELEROMETER) {
    /** How near each piece is: the nearer, the more it moves. */
    private class Piece(val depth: Float, var pushed: Float = 0f)

    private val scene: Scene by lazy { Scene(this, R.string.scene80, step = ::step, draw = { paint() }, touch = ::touch) }
    private val pieces = DEPTHS.map(::Piece)
    private var finger: PointF? = null

    private val gravity = FloatArray(3)
    private var readings = 0
    private var rotation: Int? = null

    /** In degrees, sideways then forwards: how the phone was held at first, how it is now, and how far to tilt it. */
    private var atFirst = PointF()
    private val angle = PointF()
    private val goal = PointF(Random.nextInt(10, 14) * side(), Random.nextInt(7, 11) * side())

    private var searched = 0f
    private var held = 0f

    /** 1 once the pieces have locked together. */
    private var locked = 0f

    private fun side() = if (Random.nextBoolean()) 1f else -1f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        scene.keepScreenOn = true
    }

    /** Picked up again, the phone is held in another way. */
    override fun onResume() {
        super.onResume()
        readings = 0
    }

    override fun onSensorChanged(event: SensorEvent) {
        // The first readings may come before the screen has turned to landscape
        val turn = window.decorView.display?.rotation
        if (turn != rotation) {
            rotation = turn
            readings = 0
        }
        val (x, y) = event.onScreen(this)
        val kept = if (readings++ == 0) 0f else SMOOTHING
        floatArrayOf(x, y, event.values[2]).forEachIndexed { i, pull -> gravity[i] = gravity[i] * kept + pull * (1 - kept) }
        val (right, up, out) = gravity
        val weight = sqrt(right * right + up * up + out * out).coerceAtLeast(0.01f)
        angle.set(degrees(asin(right / weight)), degrees(atan2(up, out)))
        if (readings == SETTLED) {
            atFirst.set(angle)
        }
    }

    private fun degrees(radians: Float) = Math.toDegrees(radians.toDouble()).toFloat()

    /** How far the eye is from the right place, in degrees. */
    private fun away() = if (readings < SETTLED) PointF(-goal.x, -goal.y) else
        PointF(angle.x - atFirst.x - goal.x, (angle.y - atFirst.y + 540) % 360 - 180 - goal.y)

    private fun touch(action: Int, finger: PointF) {
        this.finger = if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) null else PointF(finger.x, finger.y)
    }

    private fun step(seconds: Float) {
        searched += seconds
        val away = away().let { hypot(it.x, it.y) }
        // A hand that shakes ends up being forgiven more
        val isAligned = away < if (searched > PATIENCE_SECONDS) 6f else 4f
        locked = locked.towards(if (isAligned) 1f else 0f, 9f, seconds)
        held = if (isAligned) held + seconds else 0f
        pieces.forEachIndexed { i, piece ->
            val (x, y) = place(i, piece)
            val isPushed = finger?.let { abs(it.x - x) < WIDTH / 2 + 12 && abs(it.y - y) < 44 } == true
            piece.pushed = piece.pushed.towards(if (isPushed) 1f else 0f, 8f, seconds)
        }
        // Warmer and warmer; the last part is for who holds still
        val warmth = (1 - away / COLD).coerceIn(0f, 1f) * WARM
        filled = if (held >= HOLD_SECONDS) FULL else (warmth + (FULL - 1 - warmth) * (held / HOLD_SECONDS)).toInt().coerceAtMost(FULL - 1)
    }

    /** Where a piece is seen. However far the phone is tilted, it stays on the screen. */
    private fun place(index: Int, piece: Piece): Pair<Float, Float> {
        val away = away()
        val near = piece.depth * PARALLAX * (1 - locked)
        return (index - 2.5f) * WIDTH + WIDEST * tanh(away.x * near / WIDEST) to MIDDLE + HIGHEST * tanh(away.y * near / HIGHEST)
    }

    private fun Canvas.paint() {
        for ((index, piece) in pieces.withIndex().sortedBy { it.value.depth }) {
            val (x, y) = place(index, piece)
            val relief = (1 - locked) * (piece.depth - 0.9f) * 0.7f
            val size = (1 + relief) * (1 - 0.4f * piece.pushed)
            withTranslation(x, y) {
                scale(size, size)
                piece(index, piece)
            }
        }
    }

    /** What is far is dimmer; the ends of the bar are round, its other pieces are cut straight. */
    private fun Canvas.piece(index: Int, piece: Piece) {
        val dimmed = (0.45f + 0.4f * piece.depth) * (1 - locked) + locked
        val round = THICKNESS / 2
        val left = -WIDTH / 2
        val right = WIDTH / 2 + locked
        // A thin blank tells apart the pieces that overlap
        if (locked < 0.9f) drawRect(left - 3, -round - 3, right + 3, round + 3, scene.solid(scene.ground))
        val paint = scene.solid(ColorUtils.blendARGB(scene.ground, scene.fill, dimmed.coerceAtMost(1f)))
        if (index == 0 || index == pieces.lastIndex) {
            drawRoundRect(left, -round, right, round, round, round, paint)
            if (index == 0) drawRect(0f, -round, right, round, paint) else drawRect(left, -round, 0f, round, paint)
        } else {
            drawRect(left, -round, right, round, paint)
        }
    }

    private companion object {
        val DEPTHS = listOf(1.45f, 0.35f, 1.1f, 0.5f, 1.3f, 0.7f)
        const val WIDTH = 84f
        const val THICKNESS = 24f
        const val MIDDLE = 95f
        const val WIDEST = 190f
        const val HIGHEST = 66f

        /** Units the nearest pieces move by, for each degree. */
        const val PARALLAX = 7f
        const val SMOOTHING = 0.85f
        const val SETTLED = 12
        const val COLD = 40
        const val WARM = 75
        const val PATIENCE_SECONDS = 20
        const val HOLD_SECONDS = 1f
    }
}
